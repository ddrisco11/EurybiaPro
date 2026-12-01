# EurybiaPro app card

- **Author:** David Driscoll
- **Version:** 1.0.0 research preview
- **Purpose:** local marine still-image annotation, model fine-tuning, and compatible-checkpoint evaluation.
- **Audience:** marine biologists, field research teams, computer-vision researchers, and students.
- **Platform:** native SwiftUI app for macOS 14+, with an optional local Python ML environment.
- **Inputs:** JPG/PNG/TIFF imagery; human-reviewed bounding boxes and class labels; supported `.pt` detection checkpoints.
- **Outputs:** portable project folders, YOLO datasets, trained checkpoints, provenance manifests, measured JSON evaluation reports.
- **Code license:** AGPL-3.0-or-later. Weights and imagery retain their source licenses.
- **Validation:** real synthetic pipeline check and native compilation; no established real-world marine accuracy.
- **Key limitations:** detection only; exact label-map compatibility for comparisons; local compute; no multi-user sync, segmentation editing, or video workflow in 1.0.

## Artwork

`assets/eurybiapro-app-card.png` was created using the built-in OpenAI ImageGen tool. PoSSUM and TROUT card images from David’s public repositories were supplied as style/layout references. The selected generated image was copied into this repository; it is also used in the app’s Overview screen.

Prompt brief: a landscape 2:1 cream editorial application card with subtle grid, navy rules and typography, a friendly flat illustrated teal/slate shark with navy outlines, a pale circular backdrop and small coral accent. Exact headline: “EurybiaPro”. Supporting text: “Annotate ocean imagery. Build better marine models.” Workflow: “ANNOTATE · FINE-TUNE · COMPARE”. Credit: “DAVID DRISCOLL” and “ddrisco11 / EurybiaPro”. No fabricated performance claims.

The image is project artwork; it is not a scientific anatomical figure or an example of model output.
