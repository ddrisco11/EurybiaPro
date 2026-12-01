"""Local, JSON-file based ML worker. No network listener; no simulated results."""
from __future__ import annotations

import hashlib
import json
from pathlib import Path
import re
import shutil
import sys
import time
import urllib.request
import uuid

HERE = Path(__file__).resolve().parent


def atomic_json(path, value):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(".tmp")
    tmp.write_text(json.dumps(value, indent=2, allow_nan=False))
    tmp.replace(path)


def digest(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def catalog():
    return json.loads((HERE / "catalog.json").read_text())


def installed(home):
    records = []
    for path in sorted((home / "models").glob("*/model.json")):
        item = json.loads(path.read_text())
        if Path(item["path"]).is_file():
            records.append(item)
    return records


def install_model(home, model_id, progress=lambda _: None):
    item = next((m for m in catalog() if m["id"] == model_id), None)
    if item is None:
        raise ValueError("Choose a model from the bundled catalog.")
    folder = home / "models" / model_id
    folder.mkdir(parents=True, exist_ok=True)
    target = folder / item["filename"]
    part = target.with_suffix(".part")
    try:
        request = urllib.request.Request(item["url"], headers={"User-Agent": "EurybiaPro/1.0"})
        with urllib.request.urlopen(request, timeout=60) as response, part.open("wb") as out:
            expected = int(response.headers.get("Content-Length", 0))
            received = 0
            for block in iter(lambda: response.read(1024 * 1024), b""):
                out.write(block)
                received += len(block)
                progress({"message": f"Downloaded {received / 1e6:.1f} MB", "fraction": received / expected if expected else 0})
        if expected and received != expected:
            raise ValueError("Incomplete download; try again.")
        if item.get("bytes") and received != item["bytes"]:
            raise ValueError("The download size differs from the catalog.")
        checksum = digest(part)
        if item.get("sha256") and checksum != item["sha256"]:
            raise ValueError("Checkpoint checksum does not match its source.")
        part.replace(target)
        record = {**item, "path": str(target), "sha256": checksum, "downloadedAt": time.time()}
        atomic_json(folder / "model.json", record)
        return record
    finally:
        part.unlink(missing_ok=True)


def import_model(home, request):
    source = Path(request["path"]).expanduser().resolve(strict=True)
    if source.suffix != ".pt":
        raise ValueError("1.0 supports Ultralytics-compatible .pt detection checkpoints.")
    model_id = "local-" + uuid.uuid4().hex[:12]
    folder = home / "models" / model_id
    folder.mkdir(parents=True)
    target = folder / source.name
    shutil.copy2(source, target)
    record = {"id": model_id, "name": request.get("name") or source.stem, "family": "Local", "domain": "User supplied", "license": "User supplied — check source", "source": "Local import", "path": str(target), "sha256": digest(target), "bytes": target.stat().st_size, "description": "User-provided detection checkpoint. Only import weights from a trusted source."}
    atomic_json(folder / "model.json", record)
    return record


def checkpoint(home, model_id):
    record = next((m for m in installed(home) if m["id"] == model_id), None)
    if record is None:
        raise ValueError("Download or import this model first.")
    return record


def load_yolo(path):
    try:
        from ultralytics import YOLO
    except ImportError as error:
        raise RuntimeError("ML environment is missing. Run scripts/setup-ml.sh and select its Python executable in Settings.") from error
    model = YOLO(str(path), task="detect")
    if model.task != "detect":
        raise ValueError("1.0 supports bounding-box detection checkpoints only.")
    return model


def project_data(project_path):
    path = Path(project_path).resolve(strict=True)
    return path, json.loads(path.read_text())


def reviewed_dataset(project_path, destination, required=("train", "val")):
    project_path, project = project_data(project_path)
    images = [i for i in project["images"] if i.get("reviewed")]
    if not images:
        raise ValueError("Review and confirm images before exporting a dataset.")
    classes = project["labels"]
    if not classes or len(set(classes)) != len(classes):
        raise ValueError("The project needs unique, non-empty class labels.")
    if any(not x.strip() for x in classes):
        raise ValueError("Class labels cannot be blank.")
    for split in required:
        if not any(i["split"] == split for i in images):
            raise ValueError(f"At least one reviewed {split} image is required. Assign splits in Annotate.")
    seen = {}
    fingerprint = []
    prepared = []
    for image in images:
        if image["split"] not in ("train", "val", "test"):
            raise ValueError("Unknown dataset split.")
        relative = Path(image["filePath"])
        source = (project_path.parent / relative).resolve(strict=True)
        if relative.is_absolute() or not source.is_relative_to(project_path.parent) or not re.fullmatch(r"[A-Za-z0-9_-]+", image["id"]):
            raise ValueError("Project image paths and IDs must stay inside the project folder.")
        checksum = digest(source)
        if checksum in seen:
            raise ValueError("Duplicate image content detected. Remove duplicate frames before training or evaluation to avoid leakage.")
        seen[checksum] = image["split"]
        rows = []
        for box in image["annotations"]:
            x, y, w, h = [float(box[k]) for k in ("x", "y", "width", "height")]
            if not all(__import__("math").isfinite(v) for v in (x, y, w, h)) or min(x, y) < 0 or min(w, h) <= 0 or x + w > 1.00001 or y + h > 1.00001:
                raise ValueError("An annotation falls outside its image.")
            if box["label"] not in classes:
                raise ValueError("An annotation uses a label outside the project taxonomy.")
            rows.append(f"{classes.index(box['label'])} {x+w/2:.8f} {y+h/2:.8f} {w:.8f} {h:.8f}")
        fingerprint.append({"sha256": checksum, "split": image["split"], "labels": rows})
        prepared.append((image, source, rows))
    destination = Path(destination)
    destination.mkdir(parents=True, exist_ok=False)
    for image, source, rows in prepared:
        split = image["split"]
        image_dir = destination / "images" / split
        label_dir = destination / "labels" / split
        image_dir.mkdir(parents=True, exist_ok=True)
        label_dir.mkdir(parents=True, exist_ok=True)
        stem = image["id"]
        shutil.copy2(source, image_dir / (stem + source.suffix.lower()))
        (label_dir / (stem + ".txt")).write_text("\n".join(rows))
    # JSON is a valid YAML subset and avoids YAML quoting/injection problems.
    data = {"path": str(destination.resolve()), "train": "images/train", "val": "images/val", "test": "images/test", "names": classes}
    (destination / "data.yaml").write_text(json.dumps(data, indent=2))
    fingerprint.sort(key=lambda row: (row["sha256"], row["split"]))
    dataset_hash = hashlib.sha256(json.dumps({"classes": classes, "images": fingerprint}, sort_keys=True).encode()).hexdigest()
    manifest = {"fingerprint": dataset_hash, "classes": classes, "images": fingerprint, "counts": {s: sum(i["split"] == s for i in images) for s in ("train", "val", "test")}}
    atomic_json(destination / "manifest.json", manifest)
    return destination / "data.yaml", manifest


def predict(home, request):
    record = checkpoint(home, request["modelId"])
    model = load_yolo(record["path"])
    results = model.predict(source=request["imagePath"], conf=float(request.get("confidence", .25)), device=request.get("device", "cpu"), verbose=False)
    boxes = []
    for result in results:
        if result.boxes is None:
            continue
        for box in result.boxes:
            cx, cy, w, h = box.xywhn[0].tolist()
            boxes.append({"id": str(uuid.uuid4()), "label": result.names[int(box.cls.item())], "x": max(0, cx-w/2), "y": max(0, cy-h/2), "width": min(w, 1-max(0, cx-w/2)), "height": min(h, 1-max(0, cy-h/2)), "confidence": float(box.conf.item()), "origin": record["id"]})
    return {"annotations": boxes, "modelId": record["id"], "modelSha256": record["sha256"]}


def train(home, request, progress):
    epochs = int(request.get("epochs", 25))
    batch = int(request.get("batch", 4))
    size = int(request.get("imageSize", 640))
    if not 1 <= epochs <= 500 or not 1 <= batch <= 64 or size not in (320, 640, 960, 1280):
        raise ValueError("Invalid training settings.")
    run_id = "train-" + uuid.uuid4().hex[:12]
    folder = home / "runs" / run_id
    folder.mkdir(parents=True)
    data, manifest = reviewed_dataset(request["projectPath"], folder / "dataset")
    record = checkpoint(home, request["modelId"])
    model = load_yolo(record["path"])
    def epoch_done(trainer):
        progress({"message": f"Epoch {trainer.epoch + 1} of {epochs}", "fraction": (trainer.epoch + 1) / epochs})
    model.add_callback("on_fit_epoch_end", epoch_done)
    model.train(data=str(data), epochs=epochs, imgsz=size, batch=batch, device=request.get("device", "cpu"), workers=0, seed=42, deterministic=True, project=str(folder), name="weights", exist_ok=True, plots=False)
    best = Path(model.trainer.best)
    if not best.is_file():
        raise ValueError("Training completed without a usable best checkpoint.")
    trained = import_model(home, {"path": str(best), "name": request.get("name", "Marine fine-tune")})
    trained.update({"family": "Fine-tuned", "domain": "Project classes", "license": record["license"], "parentModel": record["id"], "parentSha256": record["sha256"], "datasetFingerprint": manifest["fingerprint"], "trainingClasses": manifest["classes"], "datasetImageHashes": [x["sha256"] for x in manifest["images"] if x["split"] in ("train", "val")]})
    atomic_json(Path(trained["path"]).parent / "model.json", trained)
    run = {"id": run_id, "kind": "train", "model": trained, "dataset": manifest, "environment": environment_versions(), "settings": {"epochs": epochs, "batch": batch, "imageSize": size, "seed": 42, "device": request.get("device", "cpu")}, "createdAt": time.time()}
    atomic_json(folder / "run.json", run)
    return run


def compare(home, request, progress):
    ids = list(dict.fromkeys(request["modelIds"]))
    if not 2 <= len(ids) <= 6:
        raise ValueError("Choose between two and six installed models.")
    run_id = "compare-" + uuid.uuid4().hex[:12]
    folder = home / "runs" / run_id
    folder.mkdir(parents=True)
    data, manifest = reviewed_dataset(request["projectPath"], folder / "dataset", required=("test",))
    records = [checkpoint(home, mid) for mid in ids]
    test_hashes = {x["sha256"] for x in manifest["images"] if x["split"] == "test"}
    for record in records:
        if test_hashes.intersection(record.get("datasetImageHashes", [])):
            raise ValueError(f"Test leakage: {record['name']} was trained or tuned using an image now in the test set.")
    rows = []
    for index, record in enumerate(records):
        progress({"message": f"Evaluating {record['name']} ({index+1}/{len(records)})", "fraction": index/len(records)})
        model = load_yolo(record["path"])
        names = [model.names[k] for k in sorted(model.names)] if isinstance(model.names, dict) else list(model.names)
        if names != manifest["classes"]:
            raise ValueError(f"{record['name']} has a different label map. Fine-tune on this project first; comparisons require identical class names and order.")
        metrics = model.val(data=str(data), split="test", imgsz=int(request.get("imageSize", 640)), batch=1, device=request.get("device", "cpu"), conf=.001, iou=.7, workers=0, seed=42, plots=False, project=str(folder), name=record["id"], verbose=False)
        rows.append({"modelId": record["id"], "name": record["name"], "sha256": record["sha256"], "map50": float(metrics.box.map50), "map5095": float(metrics.box.map), "precision": float(metrics.box.mp), "recall": float(metrics.box.mr), "inferenceMs": float(metrics.speed["inference"]), "perClassAP5095": [float(v) for v in metrics.box.maps]})
    run = {"id": run_id, "kind": "compare", "dataset": manifest, "rows": rows, "environment": environment_versions(), "settings": {"imageSize": int(request.get("imageSize", 640)), "device": request.get("device", "cpu"), "confidence": .001, "nmsIoU": .7, "batch": 1, "seed": 42}, "createdAt": time.time(), "note": "Inference timing excludes image loading and is hardware dependent. Known training overlap is checked for models fine-tuned in this app; external checkpoint training provenance is not known. Classes without test examples do not establish per-class quality."}
    atomic_json(folder / "run.json", run)
    return run


def environment_versions():
    import importlib.metadata
    import platform
    return {"python": platform.python_version(), "platform": platform.platform(), **{name: importlib.metadata.version(name) for name in ("ultralytics", "torch", "torchvision")}}


def execute(request, progress=lambda _: None):
    home = Path(request["home"]).expanduser().resolve()
    home.mkdir(parents=True, exist_ok=True)
    action = request["action"]
    if action == "status":
        import importlib.util
        return {"models": installed(home), "mlReady": importlib.util.find_spec("ultralytics") is not None, "python": sys.executable}
    if action == "download":
        return install_model(home, request["modelId"], progress)
    if action == "import":
        return import_model(home, request)
    if action == "predict":
        return predict(home, request)
    if action == "train":
        return train(home, request, progress)
    if action == "compare":
        return compare(home, request, progress)
    if action == "export":
        data, manifest = reviewed_dataset(request["projectPath"], request["destination"], required=())
        return {"dataPath": str(data), "manifest": manifest}
    raise ValueError("Unknown worker action.")


def main():
    request_path, response_path, progress_path = map(Path, sys.argv[1:4])
    def progress(value):
        atomic_json(progress_path, value)
    try:
        # Libraries can print freely; stdout/stderr go to the app's per-job log.
        result = execute(json.loads(request_path.read_text()), progress)
        atomic_json(response_path, {"ok": True, "result": result})
    except Exception as error:
        import traceback
        traceback.print_exc()
        atomic_json(response_path, {"ok": False, "error": str(error)})
        sys.exit(1)


if __name__ == "__main__":
    main()
