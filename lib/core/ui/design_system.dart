// Canonical UI surface for feature pages.
// Features import this barrel for shared async state views instead of
// re-implementing loading/empty/error widgets per screen. Design tokens live
// in `core/theme`; feature-specific widgets stay private to their feature.
export '../ui/app_states.dart';
