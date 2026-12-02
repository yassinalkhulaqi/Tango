import 'package:flutter_test/flutter_test.dart';
import 'package:tango/core/localization/app_locale.dart';
import 'package:tango/core/localization/app_localizations.dart';
import 'package:tango/core/localization/catalogues/catalogue.dart';
import 'package:tango/core/localization/string_keys.dart';

const List<String> securityKeys = <String>[
  StringKeys.securityCenter,
  StringKeys.securitySubtitle,
  StringKeys.twoFactorAuth,
  StringKeys.twoFactorEnabled,
  StringKeys.twoFactorDisabled,
  StringKeys.enableTwoFactor,
  StringKeys.disableTwoFactor,
  StringKeys.previewMode,
  StringKeys.securityLoading,
  StringKeys.securityUnavailable,
  StringKeys.securityTip,
  StringKeys.securityTipMessage,
  StringKeys.verificationInstructions,
  StringKeys.enterSixDigits,
  StringKeys.otpInputLabel,
  StringKeys.invalidVerificationCode,
  StringKeys.tooManyAttempts,
  StringKeys.useRecoveryCode,
  StringKeys.recoveryCodeHint,
  StringKeys.verificationSuccess,
  StringKeys.scanCodeInstructions,
  StringKeys.setupKeyLabel,
  StringKeys.copySetupKey,
  StringKeys.manualEntryHint,
  StringKeys.recoveryCodesTitle,
  StringKeys.recoveryCodesInstructions,
  StringKeys.recoveryCodesWarning,
  StringKeys.recoveryCodesSaved,
  StringKeys.recoveryCodesRegenerate,
  StringKeys.copyRecoveryCodes,
  StringKeys.codesCopied,
  StringKeys.showRecoveryCodes,
  StringKeys.hideRecoveryCodes,
  StringKeys.trustedDevices,
  StringKeys.trustedDevicesSubtitle,
  StringKeys.currentDevice,
  StringKeys.lastActive,
  StringKeys.revokeDevice,
  StringKeys.revokeAllDevices,
  StringKeys.revokeDeviceConfirm,
  StringKeys.revokeAllConfirm,
  StringKeys.deviceRevoked,
  StringKeys.allDevicesRevoked,
  StringKeys.newLoginTitle,
  StringKeys.newLoginMessage,
  StringKeys.reviewSessions,
  StringKeys.stepUpTitle,
  StringKeys.stepUpMessage,
  StringKeys.stepUpWithCode,
  StringKeys.stepUpWithPassword,
  StringKeys.mfaRequiredMessage,
  StringKeys.changePasswordSubtitle,
  StringKeys.confirmNewPassword,
  StringKeys.passwordsMismatch,
  StringKeys.passwordUpdated,
];

void main() {
  test('every security key is registered in StringKeys.allKeys', () {
    expect(securityKeys, isNotEmpty);
    for (final key in securityKeys) {
      expect(StringKeys.allKeys, contains(key), reason: key);
    }
  });

  for (final code in AppLocaleHelper.codes) {
    test('$code translates every security key', () {
      final catalogue = translationCatalogues[code]!;
      for (final key in securityKeys) {
        final value = catalogue[key];
        expect(value, isNotNull, reason: '$code/$key');
        expect(value, isNotEmpty, reason: '$code/$key');
        expect(value, isNot(key), reason: '$code/$key resolved to its key');
      }
    });

    test('$code typed getters resolve security strings', () {
      final l10n = AppLocalizations(AppLocale.fromCode(code));
      expect(l10n.securityCenter, isNotEmpty);
      expect(l10n.verificationInstructions, isNotEmpty);
      expect(l10n.recoveryCodesTitle, isNotEmpty);
      expect(l10n.trustedDevices, isNotEmpty);
      expect(l10n.stepUpMessage, isNotEmpty);
      expect(l10n.securityCenter, isNot(StringKeys.securityCenter));
    });
  }

  test('all catalogues remain complete against the expanded key set', () {
    for (final entry in translationCatalogues.entries) {
      final report = completenessOf(entry.key, entry.value);
      expect(report.missing, isEmpty, reason: entry.key);
      expect(report.isComplete, isTrue, reason: entry.key);
    }
  });
}
