import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/ui/security_tokens.dart';
import '../../data/mfa_repository.dart';

enum MfaFlow { enrollment, challenge, stepUp }

enum MfaPhase { idle, busy, success, failure }

class MfaState {
  const MfaState({
    this.flow = MfaFlow.challenge,
    this.phase = MfaPhase.idle,
    this.errorCode,
    this.attempts = 0,
    this.enabled = false,
    this.enrollment,
  });

  final MfaFlow flow;
  final MfaPhase phase;
  final String? errorCode;
  final int attempts;
  final bool enabled;
  final MfaEnrollment? enrollment;

  bool get isBusy => phase == MfaPhase.busy;
  bool get isSuccess => phase == MfaPhase.success;
  bool get isLocked => attempts >= MfaController.maxAttempts;

  MfaState copyWith({
    MfaFlow? flow,
    MfaPhase? phase,
    String? errorCode,
    int? attempts,
    bool? enabled,
    MfaEnrollment? enrollment,
    bool clearEnrollment = false,
    bool clearError = false,
  }) {
    return MfaState(
      flow: flow ?? this.flow,
      phase: phase ?? this.phase,
      errorCode: clearError ? null : errorCode ?? this.errorCode,
      attempts: attempts ?? this.attempts,
      enabled: enabled ?? this.enabled,
      enrollment: clearEnrollment ? null : enrollment ?? this.enrollment,
    );
  }
}

String securityErrorMessage(AppLocalizations l10n, String? code) {
  return switch (code) {
    'mfa_invalid' || 'invalid_format' => l10n.invalidVerificationCode,
    'too_many_attempts' || 'mfa_locked' => l10n.tooManyAttempts,
    'password_required' => l10n.password,
    'mfa_backend_unavailable' => l10n.securityUnavailable,
    null => l10n.errorMessage,
    _ => l10n.errorMessage,
  };
}

class MfaController extends StateNotifier<MfaState> {
  MfaController(this._gateway) : super(const MfaState());

  static const int maxAttempts = 5;

  final MfaGateway _gateway;

  Future<void> refresh() async {
    final enabled = await _gateway.isEnabled();
    if (!state.isBusy) {
      state = state.copyWith(enabled: enabled);
    }
  }

  Future<MfaEnrollment?> beginEnrollment() async {
    state = state.copyWith(
      flow: MfaFlow.enrollment,
      phase: MfaPhase.busy,
      clearError: true,
    );
    try {
      final enrollment = await _gateway.beginEnrollment();
      if (!mounted) return enrollment;
      state = state.copyWith(phase: MfaPhase.idle, enrollment: enrollment);
      return enrollment;
    } on ApiException catch (error) {
      if (mounted) {
        state = state.copyWith(phase: MfaPhase.failure, errorCode: error.code);
      }
      return null;
    }
  }

  Future<bool> submitCode(
    String raw, {
    MfaFlow flow = MfaFlow.challenge,
  }) async {
    final code = SecurityDigits.normalize(raw);
    if (code.length != 6) {
      state = state.copyWith(
        flow: flow,
        phase: MfaPhase.failure,
        errorCode: 'invalid_format',
        attempts: state.attempts + 1,
      );
      return false;
    }
    return _run(flow, () async {
      switch (flow) {
        case MfaFlow.enrollment:
          final codes = await _gateway.confirmEnrollment(code);
          final enrollment = state.enrollment;
          if (mounted && enrollment != null) {
            state = state.copyWith(
              enrollment: enrollment.copyWith(recoveryCodes: codes),
            );
          }
        case MfaFlow.challenge:
          await _gateway.verifyChallenge(code);
        case MfaFlow.stepUp:
          await _gateway.verifyStepUpCode(code);
      }
    }, enabled: flow == MfaFlow.enrollment);
  }

  Future<bool> submitRecoveryCode(String raw) async {
    final code = SecurityDigits.normalize(raw);
    if (code.isEmpty) {
      state = state.copyWith(
        phase: MfaPhase.failure,
        errorCode: 'invalid_format',
        attempts: state.attempts + 1,
      );
      return false;
    }
    return _run(MfaFlow.challenge, () => _gateway.verifyRecoveryCode(code));
  }

  Future<bool> stepUpWithPassword(String password) async {
    if (password.isEmpty) {
      state = state.copyWith(
        flow: MfaFlow.stepUp,
        phase: MfaPhase.failure,
        errorCode: 'password_required',
        attempts: state.attempts + 1,
      );
      return false;
    }
    return _run(MfaFlow.stepUp, () => _gateway.stepUpWithPassword(password));
  }

  Future<List<String>> regenerateCodes(String code) async {
    final codes = await _gateway.regenerateRecoveryCodes(code);
    if (mounted) {
      state = state.copyWith(
        enrollment: MfaEnrollment(
          secret: state.enrollment?.secret ?? '',
          otpauthUri: state.enrollment?.otpauthUri ?? '',
          recoveryCodes: codes,
        ),
      );
    }
    return codes;
  }

  Future<void> disable(String code) async {
    await _gateway.disable(code);
    if (mounted) {
      state = state.copyWith(
        enabled: false,
        phase: MfaPhase.idle,
        clearEnrollment: true,
        clearError: true,
      );
    }
  }

  void reset() {
    state = state.copyWith(phase: MfaPhase.idle, clearError: true);
  }

  void resetAttempts() {
    if (state.attempts != 0) state = state.copyWith(attempts: 0);
  }

  Future<bool> _run(
    MfaFlow flow,
    Future<void> Function() action, {
    bool enabled = false,
  }) async {
    if (state.isLocked) {
      state = state.copyWith(
        flow: flow,
        phase: MfaPhase.failure,
        errorCode: 'too_many_attempts',
      );
      return false;
    }
    state = state.copyWith(flow: flow, phase: MfaPhase.busy, clearError: true);
    try {
      await action();
      if (!mounted) return false;
      state = state.copyWith(
        phase: MfaPhase.success,
        enabled: enabled || state.enabled,
        attempts: 0,
        clearError: true,
      );
      return true;
    } on ApiException catch (error) {
      if (!mounted) return false;
      state = state.copyWith(
        phase: MfaPhase.failure,
        errorCode: error.code,
        attempts: state.attempts + 1,
      );
      return false;
    }
  }
}

final mfaControllerProvider = StateNotifierProvider<MfaController, MfaState>((
  ref,
) {
  return MfaController(ref.watch(mfaGatewayProvider));
});
