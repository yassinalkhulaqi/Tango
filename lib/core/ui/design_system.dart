// Canonical UI surface for feature pages.
//
// Import this single barrel for shared buttons, fields, cards and async state
// views instead of re-implementing them per screen. Design tokens live in
// `core/theme`; widgets that depend on a feature's domain model stay private to
// that feature.
export '../a11y/accessible_widgets.dart';
export '../localization/mirrored_widgets.dart';
export '../theme/app_focus.dart';
export '../theme/app_motion.dart';
export '../ui/app_states.dart';
export '../ui/responsive.dart';
export '../ui/security_tokens.dart';
export '../../features/ui_components/widgets/ui_components.dart';
