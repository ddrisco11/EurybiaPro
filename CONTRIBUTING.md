# Contributing

Issues and pull requests are welcome. Include macOS, Python, Ultralytics, and PyTorch versions, a minimal reproduction, and a redacted job log when reporting a failure. Do not upload private survey imagery or third-party checkpoints without permission.

For code changes, run `python3.12 -m unittest discover -s tests -v` and `./scripts/build-app.sh`. ML changes should also pass the opt-in synthetic smoke test. Never replace failed ML jobs with fabricated detections or metrics.

For a model catalog contribution, include an official source, license, detection architecture, version-pinned download URL, size, source checksum where available, intended domain, limitations, and a compatibility check with the supported runtime. Do not describe a general COCO model as a marine species detector.

See the 1.1 roadmap before adding new model tasks or major workflows. Contributions are provided under the repository’s AGPL-3.0-or-later license; third-party assets retain their own licenses.
