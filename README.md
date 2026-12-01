<p align="center"><img src="assets/eurybiapro-app-card.png" alt="EurybiaPro app card: an illustrated teal shark, with the words Annotate ocean imagery. Build better marine models." width="100%" /></p>

# EurybiaPro

**A local macOS research workbench for marine image annotation, model adaptation, and reproducible evaluation.**

EurybiaPro brings the research loop into one native app: annotate survey images, install a detection checkpoint, fine-tune it on reviewed data, and compare models on the same held-out frames. Your images and ML jobs stay on your Mac.

**Status:** 1.0.0 research preview. Native app compilation, dataset checks, and a real synthetic ML pipeline have been verified. Marine accuracy has not been established. This is an independent project inspired by [FathomNet](https://www.fathomnet.org/) and [BIIGLE](https://biigle.de/), not an affiliated product.

## What is in 1.0

| Workspace | What you can do |
| --- | --- |
| Annotation studio | Import JPG/PNG/TIFF images; draw normalized bounding boxes; select, relabel, and delete them; manage project classes; accept or discard model suggestions; confirm reviewed images, including empty frames. |
| Model library | Search 28 downloadable detection checkpoints across FathomNet, YOLO11, YOLOv10, YOLOv9, YOLOv8, and YOLOv5u. See source, license, size, and installation state; import trusted Ultralytics-compatible `.pt` weights. |
| Fine-tune | Choose a parent checkpoint, run name, epochs, batch size, image size, and compute device. Train on reviewed Train/Validation frames. Completed checkpoints appear in the library. |
| Compare | Evaluate 2–6 installed checkpoints with identical class maps on the same reviewed Test frames. Compare mAP50–95, mAP50, precision, recall, and inference time. Export a JSON report with per-class AP, settings, dataset hashes, model hashes, and package versions. |
| Local projects | Save copied images, annotations, taxonomy, review states, and explicit dataset splits in a portable project folder. Export reviewed annotations as a YOLO dataset. |

The two marine checkpoints are **MBARI 315k YOLOv8** and **Megalodon 2024 YOLO11**, published by FathomNet. Megalodon is a single-class marine animal detector, not a shark/species classifier. General-purpose COCO models are clearly labeled; they are starting points for adaptation, not marine species models.

## Get running

Requires macOS 14+, Apple command-line developer tools or Xcode, and Python 3.12 for the optional ML environment. Apple Silicon is the locally verified architecture. No API key or cloud account is needed.

```bash
git clone https://github.com/ddrisco11/EurybiaPro.git
cd EurybiaPro
./scripts/build-app.sh
open dist/EurybiaPro.app
```

The annotation studio works without installing ML dependencies. To enable prediction, training, and evaluation:

```bash
# Install Python 3.12 first if needed. Set PYTHON to its executable if necessary.
PYTHON=python3.12 ./scripts/setup-ml.sh
```

This creates an isolated environment at `~/Library/Application Support/EurybiaPro/ml`. Reopen the app, or paste the Python path printed by the script into **Settings → Python executable → Save and check environment**. CPU is the compatible default; select MPS for Apple Silicon acceleration. Start with batch size 1–4 if memory is limited. CUDA is provided for advanced remote/developer environments, but macOS CPU and MPS are the intended 1.0 choices.

The app is ad-hoc signed for local use, not notarized by Apple. A public notarized installer, universal binary, and App Store packaging are future distribution work. Build from source if your Mac blocks a downloaded research-preview bundle.

## Your first research loop

1. **New project:** choose a new folder ending in `.eurybia`; import still images.
2. **Annotate:** choose a class, drag boxes over objects, use Select to inspect/edit labels, and confirm each reviewed frame. Confirm empty images too. An edit marks the frame unreviewed again.
3. **Split:** assign images to Training, Validation, or Test. Keep related frames from one dive/sequence in the same split. The app checks exact duplicates; it cannot detect every near-duplicate or ecological dependency.
4. **Install:** download a model or import trusted detection weights. Downloads show their source and license. A failed download is not marked installed.
5. **Suggest:** run a model on a selected image, inspect coral suggestion boxes, then accept or discard them. Accepted suggestions remain unreviewed until you confirm them.
6. **Fine-tune:** use reviewed training and validation frames. The app saves the parent hash, frozen dataset, settings, and best checkpoint. The test split is not used to select weights.
7. **Compare:** select at least two compatible checkpoints and run against the held-out test frames. Export the report for your lab notebook.

Comparisons require **exactly matching class names and class order** between each checkpoint and the project. This intentionally prevents misleading comparisons of incompatible taxonomies. Fine-tune multiple starting checkpoints on the same project to create comparable models. Automatic label-map alignment is deferred to 1.1.

## Data, provenance, and limits

Projects store `project.json` plus copied source imagery. Annotation coordinates use a top-left origin and normalized `[0, 1]` dimensions. Models and job artifacts live in `~/Library/Application Support/EurybiaPro/`:

```text
models/<id>/      checkpoint + model.json (source, license, SHA-256)
runs/<id>/        frozen dataset + run.json + training/evaluation artifacts
jobs/<id>/        request.json, response.json, progress.json, worker.log
ml/               optional isolated Python environment
```

Dataset exports include only reviewed images, preserve explicit split assignments, and hash image bytes, ordered classes, and labels. Duplicate image content is rejected. Evaluation also rejects known overlap with images used to train or select an in-app fine-tune. Pretraining overlap in externally supplied checkpoints is unknown. A small test set, omitted species, domain shift, or inaccurate human annotations can still invalidate conclusions.

Model predictions are suggestions, never ground truth. There are no simulated detections, invented benchmarks, or automatic species facts. Depth estimation, enhancement, and biological Q&A from the old prototype are intentionally outside the 1.0 scope. Weight files may execute code when deserialized; import only trusted checkpoints.

## Development and validation

```bash
# Fast invariant tests; no ML dependencies or network required.
python3.12 -m unittest discover -s tests -v

# Optional real ML smoke test: downloads YOLO11n and trains two tiny runs.
# Use a new, absolute scratch directory. Synthetic images are not a benchmark.
"$HOME/Library/Application Support/EurybiaPro/ml/bin/python3" \
  tests/smoke_ml.py /absolute/path/to/new/smoke-output
```

[Architecture](docs/ARCHITECTURE.md) · [Review and UI rebuild plan](docs/REVIEW-AND-PLAN.md) · [1.1 roadmap](docs/ROADMAP.md) · [Validation](docs/VALIDATION.md) · [App card](docs/APP-CARD.md) · [Contributing](CONTRIBUTING.md)

## Open source and credits

Created by **David Driscoll**. EurybiaPro code is licensed under **AGPL-3.0-or-later**. Downloaded models and source images retain their own licenses. FathomNet marine model cards declare CC-BY-4.0; the Ultralytics catalog lists AGPL-3.0 and links to the upstream release. Check upstream terms for your use case. No third-party weights or research imagery are redistributed in this repository.

Thanks to [FathomNet / MBARI](https://huggingface.co/FathomNet), [Ultralytics](https://github.com/ultralytics/ultralytics), and [BIIGLE](https://github.com/biigle/biigle) for their open tools and inspiration. The shark app-card artwork was generated with OpenAI ImageGen to match the visual family of David’s PoSSUM and TROUT project cards.
