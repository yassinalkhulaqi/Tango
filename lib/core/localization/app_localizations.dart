import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import './app_locale.dart';
import './string_keys.dart';
import './catalogues/catalogue.dart';

/// Typed access to localized strings for one locale.
///
/// Every getter maps to a [StringKeys] constant and resolves through the
/// catalogue with an English fallback. Missing keys are reported by tests via
/// [completenessOf], so aocale can never ship with a raw key on screen.
class AppLocalizations {
  final AppLocale locale;
  final Map<String, String> _strings;

  AppLocalizations(this.locale) : _strings = catalogueFor(locale);

  static AppLocalizations of(BuildContext context) {
    final localizations = Localizations.of<AppLocalizations>(
      context,
      AppLocalizations,
    );
    if (localizations != null) return localizations;
    return AppLocalizations(AppLocale.en);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const List<LocalizationsDelegate<dynamic>> delegates = [
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  String _t(String key) => _strings[key] ?? englishStrings[key] ?? key;

  String get appName => _t(StringKeys.appName);
  String get appTagline => _t(StringKeys.appTagline);
  String get welcome => _t(StringKeys.welcome);
  String get welcomeBack => _t(StringKeys.welcomeBack);
  String get startLearning => _t(StringKeys.startLearning);
  String get nextJourney => _t(StringKeys.nextJourney);
  String get skip => _t(StringKeys.skip);
  String get continueLabel => _t(StringKeys.continueLabel);
  String get retry => _t(StringKeys.retry);
  String get cancel => _t(StringKeys.cancel);
  String get confirm => _t(StringKeys.confirm);
  String get save => _t(StringKeys.save);
  String get delete => _t(StringKeys.delete);
  String get back => _t(StringKeys.back);
  String get close => _t(StringKeys.close);
  String get search => _t(StringKeys.search);
  String get loading => _t(StringKeys.loading);
  String get unavailable => _t(StringKeys.unavailable);
  String get errorTitle => _t(StringKeys.errorTitle);
  String get errorMessage => _t(StringKeys.errorMessage);
  String get emptyTitle => _t(StringKeys.emptyTitle);
  String get emptyMessage => _t(StringKeys.emptyMessage);
  String get badResponse => _t(StringKeys.badResponse);
  String get networkTimeout => _t(StringKeys.networkTimeout);
  String get networkUnreachable => _t(StringKeys.networkUnreachable);
  String get sessionExpired => _t(StringKeys.sessionExpired);
  String get invalidCredentials => _t(StringKeys.invalidCredentials);
  String get emailInUse => _t(StringKeys.emailInUse);
  String get validationError => _t(StringKeys.validationError);
  String get fieldRequired => _t(StringKeys.fieldRequired);
  String get invalidEmail => _t(StringKeys.invalidEmail);
  String get passwordTooShort => _t(StringKeys.passwordTooShort);
  String get displayNameTooShort => _t(StringKeys.displayNameTooShort);
  String get language => _t(StringKeys.language);
  String get theme => _t(StringKeys.theme);
  String get darkMode => _t(StringKeys.darkMode);
  String get lightMode => _t(StringKeys.lightMode);
  String get notifications => _t(StringKeys.notifications);
  String get settings => _t(StringKeys.settings);
  String get profile => _t(StringKeys.profile);
  String get signOut => _t(StringKeys.signOut);
  String get home => _t(StringKeys.home);
  String get courses => _t(StringKeys.courses);
  String get coursesSubtitle => _t(StringKeys.coursesSubtitle);
  String get code => _t(StringKeys.code);
  String get league => _t(StringKeys.league);
  String get lessons => _t(StringKeys.lessons);
  String get quizzes => _t(StringKeys.quizzes);
  String get challenges => _t(StringKeys.challenges);
  String get badges => _t(StringKeys.badges);
  String get streak => _t(StringKeys.streak);
  String get dayStreak => _t(StringKeys.dayStreak);
  String get totalXp => _t(StringKeys.totalXp);
  String get level => _t(StringKeys.level);
  String get rank => _t(StringKeys.rank);
  String get yourProgress => _t(StringKeys.yourProgress);
  String get continueLearning => _t(StringKeys.continueLearning);
  String get dailyQuests => _t(StringKeys.dailyQuests);
  String get dailyChallenge => _t(StringKeys.dailyChallenge);
  String get explore => _t(StringKeys.explore);
  String get seeAll => _t(StringKeys.seeAll);
  String get myCourses => _t(StringKeys.myCourses);
  String get locked => _t(StringKeys.locked);
  String get completed => _t(StringKeys.completed);
  String get inProgress => _t(StringKeys.inProgress);
  String get all => _t(StringKeys.all);
  String get emailAddress => _t(StringKeys.emailAddress);
  String get password => _t(StringKeys.password);
  String get confirmPassword => _t(StringKeys.confirmPassword);
  String get forgotPassword => _t(StringKeys.forgotPassword);
  String get login => _t(StringKeys.login);
  String get register => _t(StringKeys.register);
  String get createAccount => _t(StringKeys.createAccount);
  String get rememberMe => _t(StringKeys.rememberMe);
  String get orContinueWith => _t(StringKeys.orContinueWith);
  String get continueWithGoogle => _t(StringKeys.continueWithGoogle);
  String get noAccount => _t(StringKeys.noAccount);
  String get haveAccount => _t(StringKeys.haveAccount);
  String get verificationCode => _t(StringKeys.verificationCode);
  String get digitsAccepted => _t(StringKeys.digitsAccepted);
  String get changePassword => _t(StringKeys.changePassword);
  String get privacyPolicy => _t(StringKeys.privacyPolicy);
  String get privacyPolicySubtitle => _t(StringKeys.privacyPolicySubtitle);
  String get termsOfService => _t(StringKeys.termsOfService);
  String get termsOfServiceSubtitle => _t(StringKeys.termsOfServiceSubtitle);
  String get currentPassword => _t(StringKeys.currentPassword);
  String get newPassword => _t(StringKeys.newPassword);
  String get sessions => _t(StringKeys.sessions);
  String get stepUp => _t(StringKeys.stepUp);
  String get scanCode => _t(StringKeys.scanCode);
  String get enterCode => _t(StringKeys.enterCode);
  String get saveRecoveryCodes => _t(StringKeys.saveRecoveryCodes);
  String get lessonComplete => _t(StringKeys.lessonComplete);
  String get markComplete => _t(StringKeys.markComplete);
  String get nextSection => _t(StringKeys.nextSection);
  String get previousSection => _t(StringKeys.previousSection);
  String get codeExample => _t(StringKeys.codeExample);
  String get runCode => _t(StringKeys.runCode);
  String get output => _t(StringKeys.output);
  String get quizComplete => _t(StringKeys.quizComplete);
  String get score => _t(StringKeys.score);
  String get xpEarned => _t(StringKeys.xpEarned);
  String get reviewMistakes => _t(StringKeys.reviewMistakes);
  String get correct => _t(StringKeys.correct);
  String get incorrect => _t(StringKeys.incorrect);
  String get question => _t(StringKeys.question);
  String get leaderboard => _t(StringKeys.leaderboard);
  String get weekly => _t(StringKeys.weekly);
  String get allTime => _t(StringKeys.allTime);
  String get friends => _t(StringKeys.friends);
  String get achievementsTitle => _t(StringKeys.achievementsTitle);
  String get unlocked => _t(StringKeys.unlocked);
  String get lockedBadge => _t(StringKeys.lockedBadge);
  String get playground => _t(StringKeys.playground);
  String get languageSettings => _t(StringKeys.languageSettings);
  String get selectLanguage => _t(StringKeys.selectLanguage);
  String get rtlLanguages => _t(StringKeys.rtlLanguages);
  String get ltrLanguages => _t(StringKeys.ltrLanguages);
  String get pageNotFound => _t(StringKeys.pageNotFound);
  String get backHome => _t(StringKeys.backHome);
  String get continueJourney => _t(StringKeys.continueJourney);
  String get fullName => _t(StringKeys.fullName);
  String get createYourAccount => _t(StringKeys.createYourAccount);
  String get startDeveloperJourney => _t(StringKeys.startDeveloperJourney);
  String get acceptTerms => _t(StringKeys.acceptTerms);
  String get accountCreated => _t(StringKeys.accountCreated);
  String get resetPassword => _t(StringKeys.resetPassword);
  String get resetInstructions => _t(StringKeys.resetInstructions);
  String get sendResetLink => _t(StringKeys.sendResetLink);
  String get recoverySent => _t(StringKeys.recoverySent);
  String get yourPath => _t(StringKeys.yourPath);
  String get yourStats => _t(StringKeys.yourStats);
  String get dayStreakCount => _t(StringKeys.dayStreakCount);
  String get goldLeague => _t(StringKeys.goldLeague);
  String get challenge => _t(StringKeys.challenge);
  String get preparingQuiz => _t(StringKeys.preparingQuiz);
  String get noQuestions => _t(StringKeys.noQuestions);
  String get quizSoon => _t(StringKeys.quizSoon);
  String get loadingRanks => _t(StringKeys.loadingRanks);
  String get noRanks => _t(StringKeys.noRanks);
  String get completeLessonForRank => _t(StringKeys.completeLessonForRank);
  String get checkNewBadges => _t(StringKeys.checkNewBadges);
  String get loadingBadges => _t(StringKeys.loadingBadges);
  String get noBadges => _t(StringKeys.noBadges);
  String get keepLearningBadge => _t(StringKeys.keepLearningBadge);
  String get ofUnlocked => _t(StringKeys.ofUnlocked);
  String get community => _t(StringKeys.community);
  String get activity => _t(StringKeys.activity);
  String get noActivity => _t(StringKeys.noActivity);
  String get shareFirstAchievement => _t(StringKeys.shareFirstAchievement);
  String get noFriends => _t(StringKeys.noFriends);
  String get inviteFriend => _t(StringKeys.inviteFriend);
  String get levelXp => _t(StringKeys.levelXp);
  String get allCaughtUp => _t(StringKeys.allCaughtUp);
  String get notificationsEmptyMessage =>
      _t(StringKeys.notificationsEmptyMessage);
  String get markRead => _t(StringKeys.markRead);
  String get getStreakReminders => _t(StringKeys.getStreakReminders);
  String get codeBroDarkOnly => _t(StringKeys.codeBroDarkOnly);
  String get helpSupport => _t(StringKeys.helpSupport);
  String get contactTeam => _t(StringKeys.contactTeam);
  String get xpOf => _t(StringKeys.xpOf);
  String get nextLevelXp => _t(StringKeys.nextLevelXp);
  String get seniorDeveloper => _t(StringKeys.seniorDeveloper);
  String get architect => _t(StringKeys.architect);
  String get rankNumber => _t(StringKeys.rankNumber);
  String get like => _t(StringKeys.like);
  String get unlike => _t(StringKeys.unlike);
  String get quizTitle => _t(StringKeys.quizTitle);
  String get finishQuiz => _t(StringKeys.finishQuiz);
  String get quizSubmitting => _t(StringKeys.quizSubmitting);
  String get quizSubmitFailed => _t(StringKeys.quizSubmitFailed);
  String get quizCorrectAnswer => _t(StringKeys.quizCorrectAnswer);
  String get quizYourAnswer => _t(StringKeys.quizYourAnswer);
  String get quizExplanation => _t(StringKeys.quizExplanation);
  String get quizNotAnswered => _t(StringKeys.quizNotAnswered);
  String get next => _t(StringKeys.next);
  String get backToCourses => _t(StringKeys.backToCourses);
  String get running => _t(StringKeys.running);
  String get run => _t(StringKeys.run);
  String get fixBugPrompt => _t(StringKeys.fixBugPrompt);
  String get submitSolution => _t(StringKeys.submitSolution);
  String get sectionsCompleted => _t(StringKeys.sectionsCompleted);
  String get xpReward => _t(StringKeys.xpReward);
  String get timeSpent => _t(StringKeys.timeSpent);
  String get reviewLesson => _t(StringKeys.reviewLesson);
  String get completeLesson => _t(StringKeys.completeLesson);
  String get codeComparison => _t(StringKeys.codeComparison);
  String get closeComparison => _t(StringKeys.closeComparison);
  String get searchCourses => _t(StringKeys.searchCourses);
  String get loadingCourses => _t(StringKeys.loadingCourses);
  String get noCourses => _t(StringKeys.noCourses);
  String get noCoursesMessage => _t(StringKeys.noCoursesMessage);
  String get clearSearch => _t(StringKeys.clearSearch);
  String get copyCode => _t(StringKeys.copyCode);
  String get codeCopied => _t(StringKeys.codeCopied);
  String get original => _t(StringKeys.original);
  String get modified => _t(StringKeys.modified);
  String get added => _t(StringKeys.added);
  String get removed => _t(StringKeys.removed);
  String get changed => _t(StringKeys.changed);
  String get learnByBuilding => _t(StringKeys.learnByBuilding);
  String get levelUpSkills => _t(StringKeys.levelUpSkills);
  String get writeFiveLines => _t(StringKeys.writeFiveLines);
  String get resetCode => _t(StringKeys.resetCode);
  String get bookmarkCourse => _t(StringKeys.bookmarkCourse);
  String get questsDone => _t(StringKeys.questsDone);
  String get streakMaintained => _t(StringKeys.streakMaintained);
  String get welcomeDescription => _t(StringKeys.welcomeDescription);
  String get learnByBuildingDescription =>
      _t(StringKeys.learnByBuildingDescription);
  String get levelUpSkillsDescription =>
      _t(StringKeys.levelUpSkillsDescription);
  String get changesSummary => _t(StringKeys.changesSummary);
  String get securityCenter => _t(StringKeys.securityCenter);
  String get securitySubtitle => _t(StringKeys.securitySubtitle);
  String get twoFactorAuth => _t(StringKeys.twoFactorAuth);
  String get twoFactorEnabled => _t(StringKeys.twoFactorEnabled);
  String get twoFactorDisabled => _t(StringKeys.twoFactorDisabled);
  String get enableTwoFactor => _t(StringKeys.enableTwoFactor);
  String get disableTwoFactor => _t(StringKeys.disableTwoFactor);
  String get previewMode => _t(StringKeys.previewMode);
  String get executionUnavailable => _t(StringKeys.executionUnavailable);
  String get securityLoading => _t(StringKeys.securityLoading);
  String get securityUnavailable => _t(StringKeys.securityUnavailable);
  String get securityTip => _t(StringKeys.securityTip);
  String get securityTipMessage => _t(StringKeys.securityTipMessage);
  String get verificationInstructions =>
      _t(StringKeys.verificationInstructions);
  String get enterSixDigits => _t(StringKeys.enterSixDigits);
  String get otpInputLabel => _t(StringKeys.otpInputLabel);
  String get invalidVerificationCode => _t(StringKeys.invalidVerificationCode);
  String get tooManyAttempts => _t(StringKeys.tooManyAttempts);
  String get useRecoveryCode => _t(StringKeys.useRecoveryCode);
  String get recoveryCodeHint => _t(StringKeys.recoveryCodeHint);
  String get verificationSuccess => _t(StringKeys.verificationSuccess);
  String get scanCodeInstructions => _t(StringKeys.scanCodeInstructions);
  String get setupKeyLabel => _t(StringKeys.setupKeyLabel);
  String get copySetupKey => _t(StringKeys.copySetupKey);
  String get manualEntryHint => _t(StringKeys.manualEntryHint);
  String get recoveryCodesTitle => _t(StringKeys.recoveryCodesTitle);
  String get recoveryCodesInstructions =>
      _t(StringKeys.recoveryCodesInstructions);
  String get recoveryCodesWarning => _t(StringKeys.recoveryCodesWarning);
  String get recoveryCodesSaved => _t(StringKeys.recoveryCodesSaved);
  String get recoveryCodesRegenerate => _t(StringKeys.recoveryCodesRegenerate);
  String get copyRecoveryCodes => _t(StringKeys.copyRecoveryCodes);
  String get codesCopied => _t(StringKeys.codesCopied);
  String get showRecoveryCodes => _t(StringKeys.showRecoveryCodes);
  String get hideRecoveryCodes => _t(StringKeys.hideRecoveryCodes);
  String get trustedDevices => _t(StringKeys.trustedDevices);
  String get trustedDevicesSubtitle => _t(StringKeys.trustedDevicesSubtitle);
  String get currentDevice => _t(StringKeys.currentDevice);
  String get lastActive => _t(StringKeys.lastActive);
  String get revokeDevice => _t(StringKeys.revokeDevice);
  String get revokeAllDevices => _t(StringKeys.revokeAllDevices);
  String get revokeDeviceConfirm => _t(StringKeys.revokeDeviceConfirm);
  String get revokeAllConfirm => _t(StringKeys.revokeAllConfirm);
  String get deviceRevoked => _t(StringKeys.deviceRevoked);
  String get allDevicesRevoked => _t(StringKeys.allDevicesRevoked);
  String get newLoginTitle => _t(StringKeys.newLoginTitle);
  String get newLoginMessage => _t(StringKeys.newLoginMessage);
  String get reviewSessions => _t(StringKeys.reviewSessions);
  String get stepUpTitle => _t(StringKeys.stepUpTitle);
  String get stepUpMessage => _t(StringKeys.stepUpMessage);
  String get stepUpWithCode => _t(StringKeys.stepUpWithCode);
  String get stepUpWithPassword => _t(StringKeys.stepUpWithPassword);
  String get mfaRequiredMessage => _t(StringKeys.mfaRequiredMessage);
  String get changePasswordSubtitle => _t(StringKeys.changePasswordSubtitle);
  String get exportData => _t(StringKeys.exportData);
  String get exportDataSubtitle => _t(StringKeys.exportDataSubtitle);
  String get deleteAccount => _t(StringKeys.deleteAccount);
  String get deleteAccountSubtitle => _t(StringKeys.deleteAccountSubtitle);
  String get dataExported => _t(StringKeys.dataExported);
  String get accountDeleted => _t(StringKeys.accountDeleted);
  String get confirmNewPassword => _t(StringKeys.confirmNewPassword);
  String get passwordsMismatch => _t(StringKeys.passwordsMismatch);
  String get passwordUpdated => _t(StringKeys.passwordUpdated);
  String get verifyEmailTitle => _t(StringKeys.verifyEmailTitle);
  String get verifyEmailBanner => _t(StringKeys.verifyEmailBanner);
  String get verifyEmailDescription => _t(StringKeys.verifyEmailDescription);
  String get verifyEmailCodeLabel => _t(StringKeys.verifyEmailCodeLabel);
  String get verifyEmailSubmit => _t(StringKeys.verifyEmailSubmit);
  String get verifyEmailResend => _t(StringKeys.verifyEmailResend);
  String get verifyEmailSentMessage => _t(StringKeys.verifyEmailSentMessage);
  String get emailVerifiedMessage => _t(StringKeys.emailVerifiedMessage);
  String get emailNotVerified => _t(StringKeys.emailNotVerified);
  String get block => _t(StringKeys.block);
  String get unblock => _t(StringKeys.unblock);
  String get blockUser => _t(StringKeys.blockUser);
  String get report => _t(StringKeys.report);
  String get reportPost => _t(StringKeys.reportPost);
  String get reportSubmitted => _t(StringKeys.reportSubmitted);
  String get userBlocked => _t(StringKeys.userBlocked);
  String get userUnblocked => _t(StringKeys.userUnblocked);
  String get searchEverything => _t(StringKeys.searchEverything);
  String get searchStartTyping => _t(StringKeys.searchStartTyping);
  String get searchRecent => _t(StringKeys.searchRecent);
  String get searchClearHistory => _t(StringKeys.searchClearHistory);
  String get searchPeople => _t(StringKeys.searchPeople);
  String get searchNoResults => _t(StringKeys.searchNoResults);
  String get searchNoResultsMessage => _t(StringKeys.searchNoResultsMessage);
  String get reviewTitle => _t(StringKeys.reviewTitle);
  String get reviewEmpty => _t(StringKeys.reviewEmpty);
  String get reviewEmptyMessage => _t(StringKeys.reviewEmptyMessage);
  String get reviewProgress => _t(StringKeys.reviewProgress);
  String get reviewNext => _t(StringKeys.reviewNext);
  String get reviewFinish => _t(StringKeys.reviewFinish);
  String get reviewCorrect => _t(StringKeys.reviewCorrect);
  String get reviewIncorrect => _t(StringKeys.reviewIncorrect);
  String get reviewComplete => _t(StringKeys.reviewComplete);
  String get reviewScore => _t(StringKeys.reviewScore);
  String get reviewRestart => _t(StringKeys.reviewRestart);
  String get notificationPreferences => _t(StringKeys.notificationPreferences);
  String get notificationPreferencesSubtitle =>
      _t(StringKeys.notificationPreferencesSubtitle);
  String get inAppChannel => _t(StringKeys.inAppChannel);
  String get pushChannel => _t(StringKeys.pushChannel);
  String get quietHours => _t(StringKeys.quietHours);
  String get quietHoursSubtitle => _t(StringKeys.quietHoursSubtitle);
  String get quietHoursStart => _t(StringKeys.quietHoursStart);
  String get quietHoursEnd => _t(StringKeys.quietHoursEnd);
  String get timezoneLabel => _t(StringKeys.timezoneLabel);
  String get preferencesSaved => _t(StringKeys.preferencesSaved);
  String get preferencesSaveFailed => _t(StringKeys.preferencesSaveFailed);
  String get notificationTypes => _t(StringKeys.notificationTypes);
  String get comments => _t(StringKeys.comments);
  String get adminConsole => _t(StringKeys.adminConsole);
  String get adminConsoleSubtitle => _t(StringKeys.adminConsoleSubtitle);
  String get reports => _t(StringKeys.reports);
  String get users => _t(StringKeys.users);
  String get auditLog => _t(StringKeys.auditLog);
  String get suspend => _t(StringKeys.suspend);
  String get reinstate => _t(StringKeys.reinstate);
  String get suspendReason => _t(StringKeys.suspendReason);
  String get suspendDuration => _t(StringKeys.suspendDuration);
  String get resolve => _t(StringKeys.resolve);
  String get dismiss => _t(StringKeys.dismiss);
  String get noReports => _t(StringKeys.noReports);
  String get noUsers => _t(StringKeys.noUsers);
  String get noAuditEntries => _t(StringKeys.noAuditEntries);
  String get suspensionApplied => _t(StringKeys.suspensionApplied);
  String get suspensionLifted => _t(StringKeys.suspensionLifted);
  String get reportHandled => _t(StringKeys.reportHandled);
  String get suspendedAccounts => _t(StringKeys.suspendedAccounts);
  String get changeAvatar => _t(StringKeys.changeAvatar);
  String get avatarUpdated => _t(StringKeys.avatarUpdated);
  String get avatarUploadFailed => _t(StringKeys.avatarUploadFailed);
  String get crashReporting => _t(StringKeys.crashReporting);
  String get crashReportingSubtitle => _t(StringKeys.crashReportingSubtitle);

  /// The current language written in its own script, for settings summaries.
  String get languageNativeName => switch (locale.code) {
    'ar' => 'العربية',
    'fr' => 'Français',
    'es' => 'Español',
    'tr' => 'Türkçe',
    'ur' => 'اردو',
    _ => 'English',
  };

  /// Format a message with positional placeholders by index.
  String format(String key, List<Object?> values) {
    var text = _t(key);
    for (var i = 0; i < values.length; i++) {
      text = text.replaceAll('{$i}', values[i].toString());
    }
    return text;
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      AppLocaleHelper.codes.contains(locale.languageCode.toLowerCase());

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(AppLocale.fromCode(locale.languageCode));

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
