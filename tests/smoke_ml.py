"""Opt-in real ML smoke test. Synthetic images verify plumbing, not accuracy.

Usage: .venv/bin/python tests/smoke_ml.py /absolute/scratch/directory
Downloads YOLO11n, performs prediction, trains two one-epoch models, compares.
"""
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "backend"))
import worker


def main():
    from PIL import Image, ImageDraw
    root = Path(sys.argv[1]).resolve()
    root.mkdir(parents=True, exist_ok=True)
    home = root / "data"
    home.mkdir(exist_ok=True)
    project_path = root / "project.json"
    images = []
    for i, split in enumerate(["train"] * 4 + ["val"] * 2 + ["test"] * 2):
        path = root / f"synthetic-{i}.png"
        image = Image.new("RGB", (160, 160), (12+i*3, 40+i*5, 63+i*2))
        draw = ImageDraw.Draw(image)
        x, y = 25+i*2, 40+i
        draw.ellipse((x, y, x+65, y+35), fill=(100+i*10, 210-i*7, 180))
        draw.polygon([(x+60,y+17),(x+83,y),(x+83,y+34)], fill=(70, 150, 140))
        draw.ellipse((x+12,y+10,x+16,y+14), fill="black")
        image.save(path)
        images.append({"id": str(i), "name": path.name, "filePath": path.name, "split": split, "reviewed": True, "annotations": [{"label": "synthetic-fish", "x": x/160, "y": y/160, "width": 83/160, "height": 35/160}]})
    project_path.write_text(json.dumps({"schemaVersion": 1, "name": "SYNTHETIC PIPELINE TEST — not a benchmark", "labels": ["synthetic-fish"], "images": images}))
    model = worker.install_model(home, "yolo11n", lambda x: print(x, flush=True))
    prediction = worker.predict(home, {"modelId": model["id"], "imagePath": str(root / "synthetic-0.png"), "device": "cpu"})
    trained = []
    for index in range(2):
        run = worker.train(home, {"modelId": "yolo11n", "projectPath": str(project_path), "epochs": 1, "batch": 2, "imageSize": 320, "device": "cpu", "name": f"Synthetic smoke {index+1}"}, lambda x: print(x, flush=True))
        trained.append(run["model"]["id"])
    result = worker.compare(home, {"modelIds": trained, "projectPath": str(project_path), "imageSize": 320, "device": "cpu"}, lambda x: print(x, flush=True))
    summary = {"purpose": "Pipeline verification on synthetic imagery; no marine accuracy claim", "downloadedModel": model["id"], "predictionCount": len(prediction["annotations"]), "trainedModels": trained, "comparison": result}
    worker.atomic_json(root / "smoke-result.json", summary)
    print("SMOKE PASS", root / "smoke-result.json", flush=True)


if __name__ == "__main__":
    main()
