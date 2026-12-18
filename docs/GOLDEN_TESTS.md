# Golden tests

Four golden images cover the canonical design-system surface:
`PremiumButton`, `GlassCard`, `AppEmptyView` and an RTL-mirrored row
(`rtl_layout`). They live in
`test/golden/design_system_golden_test.dart` with baselines in
`test/golden/goldens/`.

## Why they are deterministic

- The test pumps a fixed 400×320 surface and a fixed 360×280 child box.
- `MediaQueryData(disableAnimations: true)` freezes animation-driven widgets.
- Widgets are rendered inside a plain `MaterialApp` with no network fonts or
  locale providers; the Flutter test engine's bundled font is used, so no
  downloaded `google_fonts` assets can drift between runs.

## Run

```bash
flutter test test/golden/design_system_golden_test.dart
```

## Refresh baselines

Only when a visual change is intentional, and only on the pinned baseline
platform (the pinned Flutter stable line, see `DECISIONS.md` D-003, on the
CI image that produced the committed PNGs):

```bash
flutter test --update-goldens test/golden/design_system_golden_test.dart
git diff -- test/golden/goldens
```

Review the image diff before committing. A golden failure on a different
platform or Flutter version usually means a renderer/font baseline mismatch,
not a product regression — regenerate on the pinned baseline rather than
changing production code to match a foreign renderer.
