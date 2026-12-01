# 1.1 roadmap

The agreed 1.0 scope is a native local macOS still-image bounding-box workbench. The following ideas need more requirements or exceed that scope.

| Candidate | Direction to clarify before implementation |
| --- | --- |
| Video annotation and tracking | Which codecs, frame sampling rules, tracking format, and temporal ground truth? |
| Segmentation and SAM assistance | Which mask format, editing tools, and instance taxonomy? |
| More model ecosystems | Adapter contracts for classifiers, open-vocabulary detectors, ensembles, older YOLOv5, SAM, and depth models. |
| Live model discovery | Search Hugging Face/FathomNet in-app with compatibility checks, license review, revision pinning, and cache management. |
| Taxonomy alignment | Explicit label mapping, WoRMS identifiers, synonym handling, and hierarchical labels. |
| Better annotation editing | Box resize/move handles, undo history, keyboard shortcuts, label bulk edits, and review queues. |
| Dataset interoperability | COCO/BIIGLE import/export, existing YOLO dataset import, grouped dive-level splits, and near-duplicate detection. |
| Deeper evaluation | Confidence/IoU curves, confusion matrices in the UI, uncertainty intervals, per-region breakdowns, and blinded side-by-side review. |
| Jobs and performance | Persistent inference worker, batch prediction, job resume, auto-save recovery, cache cleanup, safe app shutdown during jobs. |
| Cloud and collaboration | Which compute providers, costs, privacy rules, project permissions, and synchronization model? |
| Legacy experimental features | Determine whether depth, enhancement, or biological Q&A have a validated role in the research workflow. |
| Public distribution | Notarized universal macOS installer, bundled environment bootstrap, auto-update policy, signing identity, and release automation. |

Before a scientifically supported 1.0 stable release: use an appropriately licensed marine dataset, agree on taxonomy and dive-level splits with a domain expert, test the supported marine checkpoints, measure CPU/MPS performance, complete accessibility/manual interaction testing, and document failures and domain limits. The current 1.0.0 publication is explicitly a research preview.
