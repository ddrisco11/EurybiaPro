# EurybiaPro 1.0: review and rebuild plan

## Starting point

Reviewed December 1, 2026, from EurybiaMini4.0: its README, SwiftUI/MVVM structure, AIProcessingService, PythonBridge, Python worker, and main view-model flow. This was a source review, not a successful runtime test of the legacy app.

The prototype established the right domain: local marine imagery, YOLO detections, depth estimation, enhancement, and exploratory questions. SwiftUI and a Python ML backend are a useful macOS foundation.

The main issues were architectural and scientific, beyond visual styling:

- The Swift bridge points to a developer-specific Desktop location that differs from the supplied app directory. Model weights point into an unrelated Downloads project. These paths are not portable.
- Python initializes multiple heavyweight models for each new bridge invocation. There is no independent model registry or per-task dependency boundary.
- Native services can fall back to random detection boxes, gradient depth maps, and generic biological answers. Such output should not appear in a scientific annotation workflow.
- The bridge waits for processes before draining pipes, which can hang with sufficiently large library output.
- There is no complete saved project/review loop, download manager, fine-tuning recipe, or reproducible held-out comparison.
- Animated translucent presentation competes with precise imagery inspection, while the broad feature set obscures the primary research workflow.

## Product direction agreed for 1.0

Keep the app native to macOS and keep compute local. Focus on still-image bounding-box detection. Rebuild around **Annotate → Model Library → Fine-tune → Compare**. Defer unclear or larger features to 1.1 rather than inventing domain-specific requirements.

## UI rebuild

| Area | Design decision | Result |
| --- | --- | --- |
| Navigation | Persistent navy sidebar, explicit research workflow | Overview, Annotate, Model Library, Fine-tune, Compare, Settings |
| Visual language | Teal actions, neutral surfaces, coral model suggestions, strong text hierarchy | Content and annotation boundaries remain easy to inspect |
| Annotation | Thumbnail rail, aspect-correct central canvas, label/review inspector | Source imagery stays central; confirmation remains explicit |
| Model library | Searchable cards with domain, family, license, size, source, install state | General models cannot be mistaken for marine expertise |
| Fine-tune | Guided recipe beside dataset readiness | Training prerequisites and split counts are visible before starting |
| Compare | Evaluation contract followed by measured result table | Compatibility and provenance are visible alongside metrics |
| Progress/errors | One local worker operation at a time, progress, cancel, logs | The UI remains responsive and failures are visible |
| Portfolio identity | Shark app card matching the PoSSUM/TROUT editorial style | Cohesive public project presentation |

## Implementation sequence

1. Establish portable project storage and a JSON worker protocol.
2. Rebuild native navigation, visual system, and annotation studio.
3. Add a source-pinned 28-checkpoint catalog and trusted local imports.
4. Connect reviewed annotations to dataset export and local YOLO training.
5. Add compatible-checkpoint comparison on a shared test split.
6. Verify dataset invariants, native compilation, real ML plumbing, and UI screens.
7. Publish source, open-source license, app card, roadmap, and honest validation scope.

The source now implements this 1.0 plan. Distribution hardening, expanded integration tests, and scientific evaluation on a representative licensed marine dataset remain follow-up work.

## Inspiration and source research

- [FathomNet](https://www.fathomnet.org/) connects marine data and AI; its [model zoo](https://github.com/fathomnet/models) now points to [Hugging Face](https://huggingface.co/FathomNet). The app uses upstream weights rather than inventing marine model entries.
- [BIIGLE](https://biigle.de/) emphasizes image/video annotation and human review. EurybiaPro borrows the emphasis on a deliberate review loop, not its source code or branding.
- [Ultralytics training](https://docs.ultralytics.com/modes/train/) and [validation](https://docs.ultralytics.com/modes/val/) APIs provide the bounded 1.0 ML backend.
