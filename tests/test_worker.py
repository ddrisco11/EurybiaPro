import hashlib
import io
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch, Mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "backend"))
import worker


class DatasetTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)
        self.project_path = self.root / "project.json"
        images = []
        for index, split in enumerate(("train", "val", "test")):
            name = f"{index}.png"
            (self.root / name).write_bytes(f"unique image {index}".encode())
            images.append({"id": str(index), "filePath": name, "name": name, "split": split, "reviewed": True, "annotations": [{"label": "fish", "x": .1, "y": .2, "width": .4, "height": .3}]})
        self.project = {"labels": ["fish"], "images": images}
        self.save()

    def tearDown(self):
        self.temp.cleanup()

    def save(self):
        self.project_path.write_text(json.dumps(self.project))

    def export(self, name="dataset", required=("train", "val")):
        self.save()
        return worker.reviewed_dataset(self.project_path, self.root / name, required)

    def test_coordinates_and_manifest(self):
        data, manifest = self.export()
        self.assertEqual(manifest["counts"], {"train": 1, "val": 1, "test": 1})
        self.assertEqual((data.parent / "labels/train/0.txt").read_text(), "0 0.30000000 0.35000000 0.40000000 0.30000000")
        self.assertEqual(json.loads(data.read_text())["names"], ["fish"])

    def test_unreviewed_frames_never_enter_training(self):
        self.project["images"][0]["reviewed"] = False
        with self.assertRaisesRegex(ValueError, "train image"):
            self.export()

    def test_reviewed_negatives_export_empty_labels(self):
        self.project["images"][0]["annotations"] = []
        data, _ = self.export()
        self.assertEqual((data.parent / "labels/train/0.txt").read_text(), "")

    def test_content_duplicates_rejected_across_splits(self):
        (self.root / "1.png").write_bytes((self.root / "0.png").read_bytes())
        with self.assertRaisesRegex(ValueError, "Duplicate image"):
            self.export()

    def test_invalid_and_unknown_boxes_rejected(self):
        box = self.project["images"][0]["annotations"][0]
        box["width"] = 2
        with self.assertRaisesRegex(ValueError, "outside"):
            self.export()
        box["width"] = .2
        box["label"] = "not-a-class"
        with self.assertRaisesRegex(ValueError, "outside the project taxonomy"):
            self.export()

    def test_fingerprint_stable_to_order_and_sensitive_to_labels(self):
        _, first = self.export("one")
        self.project["images"].reverse()
        _, second = self.export("two")
        self.assertEqual(first["fingerprint"], second["fingerprint"])
        self.project["images"][0]["annotations"][0]["x"] = .2
        _, third = self.export("three")
        self.assertNotEqual(first["fingerprint"], third["fingerprint"])

    def test_evaluation_requires_test_frames(self):
        self.project["images"][2]["reviewed"] = False
        with self.assertRaisesRegex(ValueError, "test image"):
            self.export(required=("test",))

    def test_project_cannot_escape_export_paths(self):
        self.project["images"][0]["id"] = "../../outside"
        with self.assertRaisesRegex(ValueError, "inside the project"):
            self.export()

    def test_known_training_overlap_rejected_before_model_load(self):
        home = self.root / "home"
        for mid in ("a", "b"):
            folder = home / "models" / mid
            folder.mkdir(parents=True)
            weights = folder / "weights.pt"
            weights.write_bytes(b"test fixture")
            worker.atomic_json(folder / "model.json", {"id": mid, "name": mid, "path": str(weights), "sha256": worker.digest(weights), "datasetImageHashes": [worker.digest(self.root / "2.png")]})
        with patch.object(worker, "load_yolo") as load:
            with self.assertRaisesRegex(ValueError, "Test leakage"):
                worker.compare(home, {"modelIds": ["a", "b"], "projectPath": str(self.project_path)}, lambda _: None)
            load.assert_not_called()

    def test_catalog_has_real_sources_and_unique_ids(self):
        models = worker.catalog()
        self.assertEqual(len(models), 28)
        self.assertEqual(len({m["id"] for m in models}), len(models))
        marine = [m for m in models if m["domain"] == "Marine-trained"]
        self.assertEqual(len(marine), 2)
        for model in marine:
            self.assertEqual(len(model["sha256"]), 64)
            self.assertIn(model["revision"], model["url"])
        for model in models:
            self.assertTrue(model["url"].startswith("https://"))
            self.assertGreater(model["bytes"], 1000)

    def test_mismatched_class_maps_never_reach_validation(self):
        home = self.root / "different-classes"
        for mid in ("a", "b"):
            folder = home / "models" / mid
            folder.mkdir(parents=True)
            weights = folder / "weights.pt"
            weights.write_bytes(b"test fixture")
            worker.atomic_json(folder / "model.json", {"id": mid, "name": mid, "path": str(weights), "sha256": worker.digest(weights)})
        model = Mock()
        model.names = {0: "unrelated-taxonomy"}
        with patch.object(worker, "load_yolo", return_value=model):
            with self.assertRaisesRegex(ValueError, "different label map"):
                worker.compare(home, {"modelIds": ["a", "b"], "projectPath": str(self.project_path)}, lambda _: None)
        model.val.assert_not_called()

    def test_bad_download_cannot_be_marked_installed(self):
        checkpoint = {"id": "fixture", "filename": "fixture.pt", "url": "https://example.invalid/fixture.pt", "bytes": 4, "sha256": "0" * 64}
        response = io.BytesIO(b"1234")
        response.headers = {"Content-Length": "4"}
        home = self.root / "bad-download"
        with patch.object(worker, "catalog", return_value=[checkpoint]), patch.object(worker.urllib.request, "urlopen", return_value=response):
            with self.assertRaisesRegex(ValueError, "checksum"):
                worker.install_model(home, "fixture")
        self.assertEqual(worker.installed(home), [])
        self.assertFalse((home / "models/fixture/fixture.part").exists())


if __name__ == "__main__":
    unittest.main()
