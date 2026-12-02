import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/ui/security_tokens.dart';

class OtpInputController extends ChangeNotifier {
  OtpInputController({this.length = 6})
    : _digits = List<String>.filled(length, '');

  final int length;
  final List<String> _digits;

  String get value => _digits.join();
  bool get isComplete => value.length == length;

  String digitAt(int index) =>
      index >= 0 && index < length ? _digits[index] : '';

  void setDigit(int index, String raw) {
    if (index < 0 || index >= length) return;
    final digits = SecurityDigits.normalize(raw);
    if (digits.isEmpty) {
      if (_digits[index].isEmpty) return;
      _digits[index] = '';
      notifyListeners();
      return;
    }
    if (digits.length == 1) {
      if (_digits[index] == digits) return;
      _digits[index] = digits;
      notifyListeners();
      return;
    }
    fillFrom(index, digits);
  }

  void fillFrom(int index, String raw) {
    if (index < 0 || index >= length) return;
    final digits = SecurityDigits.normalize(raw);
    var changed = false;
    for (var i = 0; i < digits.length && index + i < length; i++) {
      if (_digits[index + i] == digits[i]) continue;
      _digits[index + i] = digits[i];
      changed = true;
    }
    if (changed) notifyListeners();
  }

  void fill(String raw) {
    final digits = SecurityDigits.normalize(raw);
    var changed = false;
    for (var i = 0; i < length; i++) {
      final digit = i < digits.length ? digits[i] : '';
      if (_digits[i] == digit) continue;
      _digits[i] = digit;
      changed = true;
    }
    if (changed) notifyListeners();
  }

  void clear() => fill('');
}

class OtpInput extends StatefulWidget {
  const OtpInput({
    super.key,
    required this.onCompleted,
    this.controller,
    this.length = 6,
    this.enabled = true,
    this.errorText,
    this.autofocus = false,
    this.onChanged,
  });

  final ValueChanged<String> onCompleted;
  final OtpInputController? controller;
  final int length;
  final bool enabled;
  final String? errorText;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  @override
  State<OtpInput> createState() => _OtpInputState();
}

class _OtpInputState extends State<OtpInput> {
  late final OtpInputController _controller;
  late final List<TextEditingController> _fields;
  late final List<FocusNode> _nodes;
  late final bool _ownsController;
  String _reported = '';

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ?? OtpInputController(length: widget.length);
    _controller.addListener(_syncFields);
    _fields = List<TextEditingController>.generate(
      widget.length,
      (_) => TextEditingController(),
    );
    _nodes = List<FocusNode>.generate(widget.length, (_) => FocusNode());
    for (final node in _nodes) {
      node.addListener(_onFocusChanged);
    }
    if (widget.autofocus && widget.enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _nodes.first.requestFocus();
      });
    }
    _syncFields();
  }

  @override
  void didUpdateWidget(covariant OtpInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_syncFields);
      if (oldWidget.controller == null) _controller.dispose();
      final next =
          widget.controller ?? OtpInputController(length: widget.length);
      next.addListener(_syncFields);
      _controller = next;
      _syncFields();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_syncFields);
    if (_ownsController) _controller.dispose();
    for (final field in _fields) {
      field.dispose();
    }
    for (final node in _nodes) {
      node.removeListener(_onFocusChanged);
      node.dispose();
    }
    super.dispose();
  }

  void _onFocusChanged() => setState(() {});

  void _syncFields() {
    final value = _controller.value;
    for (var i = 0; i < widget.length; i++) {
      final digit = _controller.digitAt(i);
      if (_fields[i].text != digit) _fields[i].text = digit;
    }
    if (value.length == widget.length) {
      if (value == _reported) return;
      _reported = value;
      widget.onChanged?.call(value);
      widget.onCompleted(value);
      return;
    }
    if (_reported.isNotEmpty) {
      _reported = '';
      widget.onChanged?.call(value);
    }
  }

  void _handleChanged(int index, String text) {
    final digits = SecurityDigits.normalize(text);
    if (digits.length > 1) {
      _controller.fillFrom(index, digits);
    } else if (digits.length == 1) {
      _controller.setDigit(index, digits);
    } else if (_controller.digitAt(index).isNotEmpty) {
      _controller.setDigit(index, '');
    }
    _syncFields();
    if (digits.length == 1 && index < widget.length - 1) {
      _nodes[index + 1].requestFocus();
    }
  }

  void _handleBackspace(int index) {
    if (index == 0 || _controller.digitAt(index).isNotEmpty) return;
    final previous = index - 1;
    _controller.setDigit(previous, '');
    _syncFields();
    _nodes[previous].requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: List<Widget>.generate(
            widget.length,
            (index) => Padding(
              padding: EdgeInsets.only(
                right: index == widget.length - 1
                    ? 0
                    : SecurityTokens.otpFieldGap,
              ),
              child: _field(context, index, l10n.otpInputLabel),
            ),
          ),
        ),
        if (widget.errorText != null) ...[
          const SizedBox(height: 10),
          Semantics(
            liveRegion: true,
            child: Text(
              widget.errorText!,
              style: AppTextStyles.labelMedium.copyWith(
                color: SecurityTokens.danger,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _field(BuildContext context, int index, String label) {
    final focused = _nodes[index].hasFocus;
    final filled = _controller.digitAt(index).isNotEmpty;
    final borderColor = widget.errorText != null
        ? SecurityTokens.danger
        : focused
        ? SecurityTokens.info
        : filled
        ? AppColors.primaryBlue.withValues(alpha: 0.55)
        : AppColors.cardBorder;
    final border = OutlineInputBorder(
      borderRadius: AppRadius.circular(SecurityTokens.otpRadius),
      borderSide: BorderSide(color: borderColor, width: focused ? 2 : 1),
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.backspace): () =>
            _handleBackspace(index),
      },
      child: Semantics(
        label: '$label ${index + 1}',
        value: _controller.digitAt(index),
        textField: true,
        enabled: widget.enabled,
        child: SizedBox(
          width: SecurityTokens.otpFieldWidth,
          height: SecurityTokens.otpFieldHeight,
          child: TextField(
            controller: _fields[index],
            focusNode: _nodes[index],
            enabled: widget.enabled,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLines: 1,
            autocorrect: false,
            enableSuggestions: false,
            enableInteractiveSelection: false,
            inputFormatters: [
              FilteringTextInputFormatter.allow(
                RegExp(r'[0-9\u0660-\u0669\u06F0-\u06F9]'),
              ),
            ],
            style: AppTextStyles.titleLarge.copyWith(
              fontSize: 22,
              color: AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.surface,
              counterText: '',
              hintText: '•',
              hintStyle: AppTextStyles.bodyLarge.copyWith(
                color: AppColors.textMuted.withValues(alpha: 0.4),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: border,
              enabledBorder: border,
              focusedBorder: border,
              disabledBorder: border,
            ),
            onChanged: (value) => _handleChanged(index, value),
          ),
        ),
      ),
    );
  }
}
