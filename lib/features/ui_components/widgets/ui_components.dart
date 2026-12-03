// Single canonical entry point for shared, feature-agnostic UI widgets.
//
// Feature pages should import this barrel (or `core/ui/design_system.dart`)
// instead of re-implementing buttons, fields, cards and async state views.
// Feature-specific widgets that depend on domain models stay inside their
// owning feature folder.
export 'animated_tab_bar.dart';
export 'motion.dart';
export 'otp_input.dart';
export 'premium_button.dart';
export 'recovery_code_card.dart';
export 'security_banner.dart';
export 'step_up_dialog.dart';
export 'trusted_device_tile.dart';
export 'ui_component_library.dart';
