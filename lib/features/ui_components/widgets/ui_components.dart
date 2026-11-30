// Single canonical entry point for shared, feature-agnostic UI widgets.
//
// Feature pages should import this barrel (or `core/ui/design_system.dart`)
// instead of re-implementing buttons, fields, cards and async state views.
// Feature-specific widgets that depend on domain models stay inside their
// owning feature folder.
export 'motion.dart';
export 'premium_button.dart';
export 'ui_component_library.dart';
