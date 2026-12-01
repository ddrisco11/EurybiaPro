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

## Final built-in ImageGen prompt

```text
Use case: ads-marketing. Create a polished landscape 2:1 open-source application card matching the two reference cards. Reference images are style/layout references only. Cream paper background with extremely subtle thin square grid, dark navy horizontal rule near top and bottom, generous whitespace, typography aligned left, charming clean flat illustrated shark on the right with bold navy outlines, pale teal and slate-blue body, cream belly, small coral cheek, friendly scientifically recognizable shark with dorsal fin and gill slits, soft pale circular backdrop behind shark. Exact text top left: 'EURYBIAPRO / APP CARD'. Top right: 'MARINE COMPUTER VISION'. Large left headline: 'EurybiaPro'. Under headline in two lines: 'Annotate ocean imagery.' and 'Build better marine models.' Small teal and coral bars below. Small line below bars: 'ANNOTATE · FINE-TUNE · COMPARE'. Bottom left: 'DAVID DRISCOLL'. Bottom right: 'ddrisco11 / EurybiaPro'. Match reference editorial hierarchy and high quality illustration. No fake metric claims, no UI screenshots, no other animals. Output high resolution 1600x800 landscape.
```
