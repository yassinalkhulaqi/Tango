import 'package:flutter/material.dart';
import '../../../core/a11y/motion_preferences.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_gradients.dart';
import '../../../core/theme/app_shadows.dart';
import 'motion.dart';

/// Visual weight of a [PremiumButton].
enum PremiumButtonVariant {
  /// Brand gradient with a glow - the main action on a screen.
  primary,

  /// Solid raised surface - secondary actions.
  secondary,

  /// Transparent with an outline - tertiary actions.
  outline,

  /// Text-only - low-emphasis actions.
  ghost,

  /// Destructive actions (delete, reset, disconnect).
  danger,
}

/// Canonical gradient button with loading and disabled states.
///
/// Keeps the original API: callers can still pass a custom [gradient] and
/// [textColor]; [variant] only decides the chrome around them.
class PremiumButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isDisabled;
  final LinearGradient gradient;
  final Color textColor;
  final double height;
  final EdgeInsetsGeometry padding;
  final IconData? icon;
  final bool iconTrailing;
  final double fontSize;
  final FontWeight fontWeight;
  final PremiumButtonVariant variant;
  final bool expand;
  final String? semanticLabel;

  const PremiumButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.isDisabled = false,
    this.gradient = AppGradients.primary,
    this.textColor = Colors.white,
    this.height = 52,
    this.padding = const EdgeInsets.symmetric(horizontal: 24),
    this.icon,
    this.iconTrailing = false,
    this.fontSize = 16,
    this.fontWeight = FontWeight.w700,
    this.variant = PremiumButtonVariant.primary,
    this.expand = false,
    this.semanticLabel,
  });

  static const LinearGradient _dangerGradient = LinearGradient(
    colors: [AppColors.danger, Color(0xFFDC2626)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isDisabled && !isLoading;
    final radius = AppRadius.circular(AppRadius.lg);

    final LinearGradient? fillGradient = switch (variant) {
      PremiumButtonVariant.primary => gradient,
      PremiumButtonVariant.danger => _dangerGradient,
      _ => null,
    };

    final Color? fillColor = switch (variant) {
      PremiumButtonVariant.secondary => AppColors.surfaceLight,
      PremiumButtonVariant.outline ||
      PremiumButtonVariant.ghost => Colors.transparent,
      _ => null,
    };

    final Border? border = switch (variant) {
      PremiumButtonVariant.secondary => Border.all(
        color: AppColors.cardBorder,
      ),
      PremiumButtonVariant.outline => Border.all(
        color: AppColors.cardBorder,
        width: 1.5,
      ),
      _ => null,
    };

    final List<BoxShadow> shadows = switch (variant) {
      PremiumButtonVariant.primary => [
        AppShadows.glow(AppColors.primaryBlue),
      ],
      PremiumButtonVariant.danger => [AppShadows.glow(AppColors.danger)],
      _ => AppShadows.none,
    };

    final effectiveTextColor = enabled ? textColor : AppColors.textMuted;

    final button = AnimatedContainer(
      duration: AppMotion.press,
      curve: AppMotion.standard,
      height: height,
      decoration: BoxDecoration(
        gradient: enabled ? fillGradient : null,
        color: enabled ? fillColor : AppColors.disabledFill,
        border: enabled ? border : null,
        borderRadius: radius,
        boxShadow: enabled ? shadows : AppShadows.none,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: radius,
          onTap: enabled ? onPressed : null,
          hoverColor: AppColors.alpha(AppColors.textPrimary, 0.06),
          focusColor: AppColors.alpha(AppColors.primaryBlue, 0.12),
          splashColor: AppColors.alpha(AppColors.textPrimary, 0.10),
          child: Padding(
            padding: padding,
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isLoading)
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(effectiveTextColor),
                    ),
                  )
                else if (icon != null && !iconTrailing) ...[
                  Icon(icon, color: effectiveTextColor, size: 20),
                  AppSpacing.gapSm,
                ],
                Flexible(
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.labelLarge.copyWith(
                      color: effectiveTextColor,
                      fontSize: fontSize,
                      fontWeight: fontWeight,
                    ),
                  ),
                ),
                if (icon != null && iconTrailing) ...[
                  AppSpacing.gapSm,
                  Icon(icon, color: effectiveTextColor, size: 20),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel ?? text,
      child: expand ? SizedBox(width: double.infinity, child: button) : button,
    );
  }
}

/// Shared chrome for the canonical form fields: label, bordered frame and
/// inline error text.
class _FieldFrame extends StatelessWidget {
  const _FieldFrame({required this.label, required this.child, this.errorText});

  final String label;
  final Widget child;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.labelMedium.copyWith(
            color: hasError ? AppColors.danger : AppColors.textMuted,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
        AppSpacing.verticalSm,
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.field,
            border: Border.all(
              color: hasError ? AppColors.danger : AppColors.cardBorder,
              width: 1.5,
            ),
          ),
          child: child,
        ),
        if (hasError) ...[
          AppSpacing.verticalXs,
          Text(
            errorText!,
            style: AppTextStyles.bodySmall.withColor(AppColors.danger),
          ),
        ],
      ],
    );
  }
}

/// Shared [InputDecoration] for the auth fields so both stay pixel-identical.
InputDecoration _fieldDecoration({
  String? hint,
  IconData? prefixIcon,
  Widget? suffixIcon,
}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: AppTextStyles.bodyMedium.withColor(
      AppColors.alpha(AppColors.textMuted, 0.5),
    ),
    prefixIcon: prefixIcon != null
        ? Icon(prefixIcon, color: AppColors.textMuted, size: 20)
        : null,
    suffixIcon: suffixIcon,
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: InputBorder.none,
    errorBorder: InputBorder.none,
    focusedErrorBorder: InputBorder.none,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
  );
}

/// Canonical text field for authentication forms.
///
/// The visual treatment is the production-proven one; the optional validator,
/// change callback, error text and obscuring support make it reusable across
/// login, registration and password reset without per-feature copies.
class AuthTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String label;
  final String? hint;
  final IconData? prefixIcon;
  final TextInputType? keyboardType;
  final bool obscureText;
  final VoidCallback? onToggle;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final TextCapitalization textCapitalization;
  final int maxLines;
  final bool enabled;
  final String? errorText;
  final FocusNode? focusNode;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  const AuthTextField({
    super.key,
    this.controller,
    required this.label,
    this.hint,
    this.prefixIcon,
    this.keyboardType,
    this.obscureText = false,
    this.onToggle,
    this.validator,
    this.onChanged,
    this.textCapitalization = TextCapitalization.none,
    this.maxLines = 1,
    this.enabled = true,
    this.errorText,
    this.focusNode,
    this.textInputAction,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return _FieldFrame(
      label: label,
      errorText: errorText,
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: keyboardType,
        enabled: enabled,
        obscureText: obscureText,
        validator: validator,
        onChanged: onChanged,
        onFieldSubmitted: onSubmitted,
        textInputAction: textInputAction,
        textCapitalization: textCapitalization,
        maxLines: maxLines,
        style: AppTextStyles.bodyLarge.copyWith(
          color: AppColors.textPrimary,
          fontSize: 15,
        ),
        decoration: _fieldDecoration(
          hint: hint,
          prefixIcon: prefixIcon,
          suffixIcon: onToggle != null
              ? GestureDetector(
                  onTap: onToggle,
                  child: Icon(
                    obscureText
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    color: AppColors.textMuted,
                    size: 20,
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

/// Canonical password field with an animated visibility toggle.
class PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final bool obscureText;
  final VoidCallback onToggle;
  final String? Function(String?)? validator;
  final String? errorText;
  final bool enabled;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;

  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    required this.obscureText,
    required this.onToggle,
    this.validator,
    this.errorText,
    this.enabled = true,
    this.textInputAction,
    this.onSubmitted,
  });

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _rotateAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: AppMotion.fast,
    );
    _rotateAnim = Tween<double>(begin: 0, end: 0.5).animate(
      CurvedAnimation(parent: _animController, curve: AppMotion.easeInOut),
    );
    if (!widget.obscureText) _animController.forward();
  }

  @override
  void didUpdateWidget(PasswordField old) {
    super.didUpdateWidget(old);
    if (old.obscureText != widget.obscureText) {
      widget.obscureText ? _animController.reverse() : _animController.forward();
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Widget _visibilityIcon() {
    return Icon(
      widget.obscureText
          ? Icons.visibility_off_rounded
          : Icons.visibility_rounded,
      color: AppColors.textMuted,
      size: 20,
    );
  }

  @override
  Widget build(BuildContext context) {
    return _FieldFrame(
      label: widget.label,
      errorText: widget.errorText,
      child: TextFormField(
        controller: widget.controller,
        enabled: widget.enabled,
        obscureText: widget.obscureText,
        validator: widget.validator,
        onFieldSubmitted: widget.onSubmitted,
        textInputAction: widget.textInputAction,
        style: AppTextStyles.bodyLarge.copyWith(
          color: AppColors.textPrimary,
          fontSize: 15,
        ),
        decoration: _fieldDecoration(
          hint: widget.hint,
          prefixIcon: Icons.lock_outline_rounded,
          suffixIcon: GestureDetector(
            onTap: widget.onToggle,
            child: AppMotionPreferences.reduced(context)
                ? _visibilityIcon()
                : RotationTransition(
                    turns: _rotateAnim,
                    child: _visibilityIcon(),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Canonical primary action button with the shared press-scale interaction.
class AuthButton extends StatelessWidget {
  const AuthButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
  });

  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final disabled = isLoading || onPressed == null;

    return Semantics(
      button: true,
      enabled: !disabled,
      label: text,
      child: PressScale(
        scale: 0.97,
        onTap: disabled ? null : onPressed,
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            gradient: disabled ? null : AppColors.primaryGradient,
            color: disabled ? AppColors.disabledFill : null,
            borderRadius: AppRadius.circular(AppRadius.xl),
            boxShadow: disabled
                ? AppShadows.none
                : [
                    BoxShadow(
                      color: AppColors.alpha(AppColors.primaryBlue, 0.35),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
          ),
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    text,
                    style: AppTextStyles.labelLarge.copyWith(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Canonical secondary/social action button.
class SocialButton extends StatelessWidget {
  final String text;
  final IconData icon;
  final VoidCallback? onPressed;

  const SocialButton({
    super.key,
    required this.text,
    required this.icon,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final radius = AppRadius.circular(AppRadius.lg);
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.alpha(AppColors.surface, 0.6),
          borderRadius: radius,
          border: Border.all(color: AppColors.cardBorder, width: 1.5),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            borderRadius: radius,
            hoverColor: AppColors.alpha(AppColors.textPrimary, 0.06),
            focusColor: AppColors.alpha(AppColors.primaryBlue, 0.12),
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: AppColors.textSecondary, size: 22),
                  AppSpacing.horizontalMd,
                  Text(
                    text,
                    style: AppTextStyles.labelLarge.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Canonical authentication screen header (brand mark + title + subtitle).
class AuthHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const AuthHeader({super.key, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.terminal_rounded,
              color: AppColors.primaryBlue,
              size: 28,
            ),
            AppSpacing.horizontalSm,
            Text(
              'Tango',
              style: AppTextStyles.titleLarge.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: -1,
                fontSize: 26,
              ),
            ),
          ],
        ),
        AppSpacing.verticalXxxl,
        Text(
          title,
          style: AppTextStyles.displayMedium.copyWith(fontSize: 26),
          textAlign: TextAlign.center,
        ),
        AppSpacing.verticalMd,
        Padding(
          padding: AppSpacing.symmetric(horizontal: AppSpacing.xxl),
          child: Text(
            subtitle,
            style: AppTextStyles.bodyLarge.copyWith(
              color: AppColors.textSecondary,
              fontSize: 15,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
