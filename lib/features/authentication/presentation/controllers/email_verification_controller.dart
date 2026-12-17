import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../data/email_verification_repository.dart';

enum EmailVerificationPhase {
  idle,
  loading,
  requesting,
  verifying,
  verified,
  failure,
}

class EmailVerificationState {
  const EmailVerificationState({
    this.phase = EmailVerificationPhase.idle,
    this.verified,
    this.email,
    this.devToken,
    this.errorCode,
  });

  final EmailVerificationPhase phase;
  final bool? verified;
  final String? email;
  final String? devToken;
  final String? errorCode;

  bool get isBusy =>
      phase == EmailVerificationPhase.loading ||
      phase == EmailVerificationPhase.requesting ||
      phase == EmailVerificationPhase.verifying;

  bool get needsVerification => verified == false;

  EmailVerificationState copyWith({
    EmailVerificationPhase? phase,
    bool? verified,
    String? email,
    String? devToken,
    String? errorCode,
    bool clearError = false,
    bool clearDevToken = false,
  }) {
    return EmailVerificationState(
      phase: phase ?? this.phase,
      verified: verified ?? this.verified,
      email: email ?? this.email,
      devToken: clearDevToken ? null : devToken ?? this.devToken,
      errorCode: clearError ? null : errorCode ?? this.errorCode,
    );
  }
}

class EmailVerificationController
    extends StateNotifier<EmailVerificationState> {
  EmailVerificationController(this._repository)
    : super(const EmailVerificationState());

  final EmailVerificationRepository _repository;

  Future<void> load({bool force = false}) async {
    if (!force &&
        (state.verified != null ||
            state.phase == EmailVerificationPhase.loading)) {
      return;
    }
    state = state.copyWith(
      phase: EmailVerificationPhase.loading,
      clearError: true,
    );
    try {
      final status = await _repository.status();
      if (!mounted) return;
      state = state.copyWith(
        phase: status.verified
            ? EmailVerificationPhase.verified
            : EmailVerificationPhase.idle,
        verified: status.verified,
        email: status.email,
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      state = state.copyWith(
        phase: EmailVerificationPhase.failure,
        errorCode: error.code,
      );
    }
  }

  Future<bool> request() async {
    state = state.copyWith(
      phase: EmailVerificationPhase.requesting,
      clearError: true,
    );
    try {
      final result = await _repository.request();
      if (!mounted) return result.alreadyVerified;
      state = state.copyWith(
        phase: result.alreadyVerified
            ? EmailVerificationPhase.verified
            : EmailVerificationPhase.idle,
        verified: result.alreadyVerified ? true : state.verified,
        devToken: result.devToken,
      );
      return true;
    } on ApiException catch (error) {
      if (!mounted) return false;
      state = state.copyWith(
        phase: EmailVerificationPhase.failure,
        errorCode: error.code,
      );
      return false;
    }
  }

  Future<bool> verify(String token) async {
    final trimmed = token.trim();
    if (trimmed.isEmpty) {
      state = state.copyWith(
        phase: EmailVerificationPhase.failure,
        errorCode: 'invalid_verification_token',
      );
      return false;
    }
    state = state.copyWith(
      phase: EmailVerificationPhase.verifying,
      clearError: true,
    );
    try {
      await _repository.verify(trimmed);
      if (!mounted) return true;
      state = state.copyWith(
        phase: EmailVerificationPhase.verified,
        verified: true,
        clearDevToken: true,
      );
      return true;
    } on ApiException catch (error) {
      if (!mounted) return false;
      state = state.copyWith(
        phase: EmailVerificationPhase.failure,
        errorCode: error.code,
      );
      return false;
    }
  }
}

final emailVerificationControllerProvider =
    StateNotifierProvider<EmailVerificationController, EmailVerificationState>(
      (ref) => EmailVerificationController(
        ref.watch(emailVerificationRepositoryProvider),
      ),
    );
