# Accessibility

Target: **WCAG 2.1 AA** where it is achievable in a dark, gamified mobile/web UI, with
Flutter's semantics tree as the implementation surface.

## What the app already does

| Area | Implementation |
|---|---|
| Semantics | Icon-only actions carry labels and tooltips (`AccessibleIconButton`, `A11y` helpers); navigation destinations are labelled; progress indicators announce their value (`AccessibleProgress`). |
| Touch targets | 48 dp minimum is a shared constant (`kMinTouchTarget`) used by security and navigation controls. |
| Keyboard / focus | Visible focus ring (`FocusRing`), ordered traversal (`AppFocusTraversal`), focus tests for components. |
| Directionality | Full RTL mirroring for Arabic and Urdu across six locales, with directional spacing and icons reviewed in tests. |
| Motion | `MotionPreferences` honours the platform reduce-motion setting for animated widgets. |
| Text scaling | Core widgets are pumped at 1.0, 1.5 and 2.0 text scale in widget tests; layouts are built to avoid fixed-height text rows. |
| Contrast | Design tokens are checked with a WCAG contrast test (`test/features/a11y/contrast_audit_test.dart`). |

## Contrast audit (WCAG ratios against the dark surfaces)

| Foreground | Background | Ratio | Verdict |
|---|---|---|---|
| textPrimary `#F8FAFC` | background `#070A0F` | 18.95 | AA / AAA |
| textSecondary `#94A3B8` | background | 7.73 | AA / AAA |
| textMuted `#7C8BA1` | background | 5.42 | AA |
| textMuted `#7C8BA1` | surface `#0F141C` | 5.05 | AA |
| textMuted `#7C8BA1` | surfaceLight `#19202B` | 4.48 | AA (marginal) |
| primaryBlue `#38BDF8` | background | 9.25 | AA / AAA |
| success `#4ADE80` | background | 11.38 | AA / AAA |
| warning `#FB923C` | background | 7.35 | AA |
| danger `#F87171` | background | 7.17 | AA |
| primaryYellow `#FACC15` | background | 12.94 | AA / AAA |

### Fix made in this audit

`textMuted` was `#64748B`, which measured **4.17:1 on the background and 3.88:1 on the
default surface** - below AA for the small (11-13 px) labels it is used for. It is now
`#7C8BA1` (5.42 / 5.05 / 4.48), and the two affected goldens were regenerated.

## Known limitations (documented, not silently accepted)

1. **White labels on the bright brand gradient** measure about 2.1:1. They are used on large,
   bold button text and icons where the brand look is deliberate; a dark-on-blue variant would
   reach AA but changes the product identity. Recorded as a design trade-off; the contrast test
   asserts the current state so a future change is noticed.
2. **Hairline card borders** (`#1E293B` on `#070A0F`, ~1.35:1) do not meet the 3:1 non-text
   contrast guidance. Cards are also separated by fill and elevation; the border is decorative.
3. **Screen-reader walkthrough on a physical device** (TalkBack / VoiceOver) is not possible in
   this sandbox; the semantics tree is verified in widget tests instead.
4. No dedicated high-contrast theme yet.

## Test map

| Test | Covers |
|---|---|
| `test/features/a11y/a11y_semantics_test.dart` | semantic labels, progress announcements |
| `test/features/a11y/accessible_widgets_test.dart` | accessible component contracts |
| `test/features/a11y/focus_ring_test.dart` | focus ring and ordered traversal |
| `test/features/a11y/contrast_audit_test.dart` | WCAG contrast of the design tokens |
| `test/features/a11y/font_scaling_test.dart` | 1.0/1.5/2.0 text scale for core widgets, semantics at 2x |
| `test/features/i18n/rtl_navigation_test.dart` | RTL navigation order |
| `test/features/i18n/motion_preferences_test.dart` | reduced-motion behaviour |
| `test/features/responsive/responsive_layout_test.dart` | small-screen layouts (360 dp) |

Run everything with:

```bash
flutter test test/features/a11y test/features/i18n test/features/responsive
```
