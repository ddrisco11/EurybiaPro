# Validation record

Date: December 1, 2026. Hardware: Apple M2. Native compiler: Apple Swift 5.10 using standalone command-line tools and the macOS 14.4 SDK. Native minimum deployment target: macOS 14.

## Verified

- Release Swift package compilation and ad-hoc-signed `.app` packaging succeeded.
- The app launched successfully. Native accessibility state and screenshots confirmed Overview, Model Library, and Settings, including both marine entries and correct source/license/size presentation.
- Twelve standard-library tests pass: normalized YOLO export, reviewed-only training, reviewed negative frames, duplicate content detection, invalid boxes/classes, stable/content-sensitive dataset fingerprints, required test frames, known test leakage rejection before model loading, safe project paths/IDs, catalog integrity, incompatible taxonomy rejection, and failed-checksum installation rejection.
- A real CPU smoke test downloaded YOLO11n, ran prediction, trained two one-epoch detection checkpoints on eight synthetic images split into 4 Train / 2 Validation / 2 Test, and evaluated both checkpoints on the shared Test split.
- Completed training records, copied checkpoints, SHA-256 metadata, dataset manifests, and a two-row measured comparison report were created successfully.
- Both FathomNet marine checkpoints were downloaded, their pinned SHA-256 checksums verified, and real CPU prediction executed on a synthetic test image. This verifies runtime compatibility, not marine accuracy.

The synthetic test verifies execution and data flow. Its metrics are deliberately not advertised as model quality or a marine benchmark. The smoke script is included so others can reproduce the pipeline check in a new scratch directory.

## Limits of this validation

- Native screen capture stopped with a ScreenCaptureKit audio/video stream error during interaction testing. Full import/draw/reopen/cancel/export testing through the native UI was not completed. The underlying dataset/ML paths were tested independently.
- Marine checkpoint accuracy was not tested on real underwater imagery in this pass.
- MPS acceleration, Intel Mac builds, long training jobs, cancellation under GPU load, and notarized distribution were not verified.
- No licensed real marine evaluation dataset was supplied. Domain generalization and scientific fitness remain unestablished.

## Environment

Real ML smoke test: Python 3.12.11, Ultralytics 8.4.224, PyTorch 2.15.0, torchvision 0.29.2, CPU. `backend/requirements-tested.txt` records the complete local ML dependency set. The default installer uses a supported Ultralytics 8.x range; use the tested file when reproducing this exact environment on a compatible host.

CPU timing is affected by warm-up, thread scheduling, package versions, and image size. The report records the relevant settings but should not be interpreted as a general hardware benchmark.

## CI template

`docs/ci-example.yml` contains the dataset-check and native-build workflow. It is supplied as an inert template because the publishing credential lacks GitHub’s `workflow` scope. CI was not installed or executed; the checks above were run locally. To enable it later, copy it to `.github/workflows/checks.yml` using a credential authorized for workflows.
