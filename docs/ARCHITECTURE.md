# Architecture

The SwiftUI app owns presentation, project editing, import dialogs, normalized annotations, local settings, and job coordination. The standard-library Python worker owns downloading, checkpoint metadata, YOLO dataset generation, ML execution, and reports. ML packages are optional until inference, training, or comparison is requested.

```text
SwiftUI workbench
  Workspace (@MainActor)
    portable project.json + copied imagery
    operation request.json
      Python Process (off the UI thread)
        worker.py → lazy Ultralytics/PyTorch
        progress.json + worker.log
        response.json
    installed model registry + completed run records
```

There is no HTTP server, webview, cloud service, embedded account, or API key. Downloads use HTTPS; other workflows read local files. ML libraries may retrieve their own small runtime assets. Application code never uploads project imagery.

## Jobs

One operation runs at a time. The subprocess uses explicit argument arrays and JSON requests rather than interpolated shell commands. Logs go directly to a file, so library output cannot fill a pipe and deadlock the app. The native timer reads a bounded log tail and the latest progress snapshot. Responses and progress files are atomically replaced.

Cancel terminates the worker. Partial run artifacts may remain, but only a successfully completed `run.json` appears as a completed run. Resuming interrupted training, a durable queue, and cleanup controls are deferred. The app should remain open during a job; quitting terminates the interactive job workflow and does not promise background continuation.

Each operation initializes only the requested model. Reusing one model across separate prediction requests is a future performance improvement. Training and evaluation run in separate process invocations, so one failed ML job does not take down the UI.

## Catalog and integrity

`backend/catalog.json` is the reviewable source of truth. The two FathomNet entries pin a Hugging Face commit and LFS SHA-256. The 26 Ultralytics detection entries pin release `v8.3.0` and published byte sizes; that release supplies no asset digest. Downloads verify available integrity metadata, write through a temporary file, record the resulting SHA-256, and only then create an installed record. Local imports are copied and hashed.

New supported models can be contributed as catalog entries with id, name, family, domain, source, license, filename, URL, byte size, optional source SHA-256/revision, and description. 1.0 supports Ultralytics-compatible detection `.pt` checkpoints. Linking to the wider FathomNet collection is intentional: classifiers, ensembles, and older YOLOv5 repositories are not presented as interchangeable supported detection weights.

## Dataset and evaluation invariants

Only reviewed frames are exported. Explicit Train/Validation/Test assignments are preserved. Project-relative paths and safe image identifiers prevent export path traversal. Boxes must be finite, inside image bounds, and use a project class. Content duplicates are rejected. A manifest hashes image content, ordered class names, split assignments, and normalized labels.

Training uses Train and Validation only; checkpoints retain hashes of both sets because validation selects the best epoch. Comparison checks that every checkpoint has the exact project class map and that its known training/validation hashes do not overlap Test. Both train and comparison records include environment versions.

Comparison uses Ultralytics validation on Test, a fixed confidence threshold of 0.001, NMS IoU 0.7, batch 1, the same selected image size/device, and seed 42. It reports measured mAP, precision, recall, per-class AP, and inference timing. It does not certify external pretraining independence, correct ground truth, or statistical significance.
