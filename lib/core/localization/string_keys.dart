/// Translation key constants shared by every locale catalogue.
///
/// Keeping keys in one place means a typo fails at compile time instead of
/// showing a raw key on screen. Every user-facing string must have an entry in
/// each locale map; [translationCompleteness] is the guard used in tests.
abstract final class StringKeys {
  static const String appName = 'appName';
  static const String appTagline = 'appTagline';
  static const String welcome = 'welcome';
  static const String welcomeBack = 'welcomeBack';
  static const String startLearning = 'startLearning';
  static const String nextJourney = 'nextJourney';
  static const String skip = 'skip';
  static const String continueLabel = 'continueLabel';
  static const String retry = 'retry';
  static const String cancel = 'cancel';
  static const String confirm = 'confirm';
  static const String save = 'save';
  static const String delete = 'delete';
  static const String back = 'back';
  static const String close = 'close';
  static const String search = 'search';
  static const String loading = 'loading';
  static const String unavailable = 'unavailable';
  static const String errorTitle = 'errorTitle';
  static const String errorMessage = 'errorMessage';
  static const String badResponse = 'badResponse';
  static const String networkTimeout = 'networkTimeout';
  static const String networkUnreachable = 'networkUnreachable';
  static const String sessionExpired = 'sessionExpired';
  static const String invalidCredentials = 'invalidCredentials';
  static const String emailInUse = 'emailInUse';
  static const String validationError = 'validationError';
  static const String fieldRequired = 'fieldRequired';
  static const String invalidEmail = 'invalidEmail';
  static const String passwordTooShort = 'passwordTooShort';
  static const String displayNameTooShort = 'displayNameTooShort';
  static const String emptyTitle = 'emptyTitle';
  static const String emptyMessage = 'emptyMessage';
  static const String language = 'language';
  static const String theme = 'theme';
  static const String darkMode = 'darkMode';
  static const String lightMode = 'lightMode';
  static const String notifications = 'notifications';
  static const String settings = 'settings';
  static const String profile = 'profile';
  static const String signOut = 'signOut';
  static const String home = 'home';
  static const String courses = 'courses';
  static const String coursesSubtitle = 'coursesSubtitle';
  static const String code = 'code';
  static const String league = 'league';
  static const String lessons = 'lessons';
  static const String quizzes = 'quizzes';
  static const String challenges = 'challenges';
  static const String badges = 'badges';
  static const String streak = 'streak';
  static const String dayStreak = 'dayStreak';
  static const String totalXp = 'totalXp';
  static const String level = 'level';
  static const String rank = 'rank';
  static const String yourProgress = 'yourProgress';
  static const String continueLearning = 'continueLearning';
  static const String dailyQuests = 'dailyQuests';
  static const String dailyChallenge = 'dailyChallenge';
  static const String explore = 'explore';
  static const String seeAll = 'seeAll';
  static const String myCourses = 'myCourses';
  static const String locked = 'locked';
  static const String completed = 'completed';
  static const String inProgress = 'inProgress';
  static const String all = 'all';
  static const String emailAddress = 'emailAddress';
  static const String password = 'password';
  static const String confirmPassword = 'confirmPassword';
  static const String forgotPassword = 'forgotPassword';
  static const String login = 'login';
  static const String register = 'register';
  static const String createAccount = 'createAccount';
  static const String rememberMe = 'rememberMe';
  static const String orContinueWith = 'orContinueWith';
  static const String continueWithGoogle = 'continueWithGoogle';
  static const String noAccount = 'noAccount';
  static const String haveAccount = 'haveAccount';
  static const String verificationCode = 'verificationCode';
  static const String digitsAccepted = 'digitsAccepted';
  static const String changePassword = 'changePassword';
  static const String privacyPolicy = 'privacyPolicy';
  static const String privacyPolicySubtitle = 'privacyPolicySubtitle';
  static const String termsOfService = 'termsOfService';
  static const String termsOfServiceSubtitle = 'termsOfServiceSubtitle';
  static const String currentPassword = 'currentPassword';
  static const String newPassword = 'newPassword';
  static const String sessions = 'sessions';
  static const String stepUp = 'stepUp';
  static const String scanCode = 'scanCode';
  static const String enterCode = 'enterCode';
  static const String saveRecoveryCodes = 'saveRecoveryCodes';
  static const String lessonComplete = 'lessonComplete';
  static const String markComplete = 'markComplete';
  static const String nextSection = 'nextSection';
  static const String previousSection = 'previousSection';
  static const String codeExample = 'codeExample';
  static const String runCode = 'runCode';
  static const String output = 'output';
  static const String quizComplete = 'quizComplete';
  static const String score = 'score';
  static const String xpEarned = 'xpEarned';
  static const String reviewMistakes = 'reviewMistakes';
  static const String correct = 'correct';
  static const String incorrect = 'incorrect';
  static const String question = 'question';
  static const String leaderboard = 'leaderboard';
  static const String weekly = 'weekly';
  static const String allTime = 'allTime';
  static const String friends = 'friends';
  static const String achievementsTitle = 'achievementsTitle';
  static const String unlocked = 'unlocked';
  static const String lockedBadge = 'lockedBadge';
  static const String playground = 'playground';
  static const String languageSettings = 'languageSettings';
  static const String selectLanguage = 'selectLanguage';
  static const String rtlLanguages = 'rtlLanguages';
  static const String ltrLanguages = 'ltrLanguages';
  static const String pageNotFound = 'pageNotFound';
  static const String backHome = 'backHome';
  static const String continueJourney = 'continueJourney';
  static const String fullName = 'fullName';
  static const String createYourAccount = 'createYourAccount';
  static const String startDeveloperJourney = 'startDeveloperJourney';
  static const String acceptTerms = 'acceptTerms';
  static const String accountCreated = 'accountCreated';
  static const String resetPassword = 'resetPassword';
  static const String resetInstructions = 'resetInstructions';
  static const String sendResetLink = 'sendResetLink';
  static const String recoverySent = 'recoverySent';
  static const String yourPath = 'yourPath';
  static const String yourStats = 'yourStats';
  static const String dayStreakCount = 'dayStreakCount';
  static const String goldLeague = 'goldLeague';
  static const String challenge = 'challenge';
  static const String preparingQuiz = 'preparingQuiz';
  static const String noQuestions = 'noQuestions';
  static const String quizSoon = 'quizSoon';
  static const String loadingRanks = 'loadingRanks';
  static const String noRanks = 'noRanks';
  static const String completeLessonForRank = 'completeLessonForRank';
  static const String checkNewBadges = 'checkNewBadges';
  static const String loadingBadges = 'loadingBadges';
  static const String noBadges = 'noBadges';
  static const String keepLearningBadge = 'keepLearningBadge';
  static const String ofUnlocked = 'ofUnlocked';
  static const String community = 'community';
  static const String activity = 'activity';
  static const String noActivity = 'noActivity';
  static const String shareFirstAchievement = 'shareFirstAchievement';
  static const String noFriends = 'noFriends';
  static const String inviteFriend = 'inviteFriend';
  static const String levelXp = 'levelXp';
  static const String allCaughtUp = 'allCaughtUp';
  static const String notificationsEmptyMessage = 'notificationsEmptyMessage';
  static const String markRead = 'markRead';
  static const String getStreakReminders = 'getStreakReminders';
  static const String codeBroDarkOnly = 'codeBroDarkOnly';
  static const String helpSupport = 'helpSupport';
  static const String contactTeam = 'contactTeam';
  static const String xpOf = 'xpOf';
  static const String nextLevelXp = 'nextLevelXp';
  static const String seniorDeveloper = 'seniorDeveloper';
  static const String architect = 'architect';
  static const String rankNumber = 'rankNumber';
  static const String like = 'like';
  static const String unlike = 'unlike';
  static const String quizTitle = 'quizTitle';
  static const String finishQuiz = 'finishQuiz';
  static const String quizSubmitting = 'quizSubmitting';
  static const String quizSubmitFailed = 'quizSubmitFailed';
  static const String quizCorrectAnswer = 'quizCorrectAnswer';
  static const String quizYourAnswer = 'quizYourAnswer';
  static const String quizExplanation = 'quizExplanation';
  static const String quizNotAnswered = 'quizNotAnswered';
  static const String next = 'next';
  static const String backToCourses = 'backToCourses';
  static const String running = 'running';
  static const String run = 'run';
  static const String fixBugPrompt = 'fixBugPrompt';
  static const String submitSolution = 'submitSolution';
  static const String sectionsCompleted = 'sectionsCompleted';
  static const String xpReward = 'xpReward';
  static const String timeSpent = 'timeSpent';
  static const String reviewLesson = 'reviewLesson';
  static const String completeLesson = 'completeLesson';
  static const String codeComparison = 'codeComparison';
  static const String closeComparison = 'closeComparison';
  static const String searchCourses = 'searchCourses';
  static const String loadingCourses = 'loadingCourses';
  static const String noCourses = 'noCourses';
  static const String noCoursesMessage = 'noCoursesMessage';
  static const String clearSearch = 'clearSearch';
  static const String copyCode = 'copyCode';
  static const String codeCopied = 'codeCopied';
  static const String original = 'original';
  static const String modified = 'modified';
  static const String added = 'added';
  static const String removed = 'removed';
  static const String changed = 'changed';
  static const String learnByBuilding = 'learnByBuilding';
  static const String levelUpSkills = 'levelUpSkills';
  static const String writeFiveLines = 'writeFiveLines';
  static const String resetCode = 'resetCode';
  static const String bookmarkCourse = 'bookmarkCourse';
  static const String questsDone = 'questsDone';
  static const String streakMaintained = 'streakMaintained';
  static const String welcomeDescription = 'welcomeDescription';
  static const String learnByBuildingDescription = 'learnByBuildingDescription';
  static const String levelUpSkillsDescription = 'levelUpSkillsDescription';
  static const String changesSummary = 'changesSummary';

  static const String securityCenter = 'securityCenter';
  static const String securitySubtitle = 'securitySubtitle';
  static const String twoFactorAuth = 'twoFactorAuth';
  static const String twoFactorEnabled = 'twoFactorEnabled';
  static const String twoFactorDisabled = 'twoFactorDisabled';
  static const String enableTwoFactor = 'enableTwoFactor';
  static const String disableTwoFactor = 'disableTwoFactor';
  static const String previewMode = 'previewMode';
  static const String executionUnavailable = 'executionUnavailable';
  static const String securityLoading = 'securityLoading';
  static const String securityUnavailable = 'securityUnavailable';
  static const String securityTip = 'securityTip';
  static const String securityTipMessage = 'securityTipMessage';
  static const String verificationInstructions = 'verificationInstructions';
  static const String enterSixDigits = 'enterSixDigits';
  static const String otpInputLabel = 'otpInputLabel';
  static const String invalidVerificationCode = 'invalidVerificationCode';
  static const String tooManyAttempts = 'tooManyAttempts';
  static const String useRecoveryCode = 'useRecoveryCode';
  static const String recoveryCodeHint = 'recoveryCodeHint';
  static const String verificationSuccess = 'verificationSuccess';
  static const String scanCodeInstructions = 'scanCodeInstructions';
  static const String setupKeyLabel = 'setupKeyLabel';
  static const String copySetupKey = 'copySetupKey';
  static const String manualEntryHint = 'manualEntryHint';
  static const String recoveryCodesTitle = 'recoveryCodesTitle';
  static const String recoveryCodesInstructions = 'recoveryCodesInstructions';
  static const String recoveryCodesWarning = 'recoveryCodesWarning';
  static const String recoveryCodesSaved = 'recoveryCodesSaved';
  static const String recoveryCodesRegenerate = 'recoveryCodesRegenerate';
  static const String copyRecoveryCodes = 'copyRecoveryCodes';
  static const String codesCopied = 'codesCopied';
  static const String showRecoveryCodes = 'showRecoveryCodes';
  static const String hideRecoveryCodes = 'hideRecoveryCodes';
  static const String trustedDevices = 'trustedDevices';
  static const String trustedDevicesSubtitle = 'trustedDevicesSubtitle';
  static const String currentDevice = 'currentDevice';
  static const String lastActive = 'lastActive';
  static const String revokeDevice = 'revokeDevice';
  static const String revokeAllDevices = 'revokeAllDevices';
  static const String revokeDeviceConfirm = 'revokeDeviceConfirm';
  static const String revokeAllConfirm = 'revokeAllConfirm';
  static const String deviceRevoked = 'deviceRevoked';
  static const String allDevicesRevoked = 'allDevicesRevoked';
  static const String newLoginTitle = 'newLoginTitle';
  static const String newLoginMessage = 'newLoginMessage';
  static const String reviewSessions = 'reviewSessions';
  static const String stepUpTitle = 'stepUpTitle';
  static const String stepUpMessage = 'stepUpMessage';
  static const String stepUpWithCode = 'stepUpWithCode';
  static const String stepUpWithPassword = 'stepUpWithPassword';
  static const String mfaRequiredMessage = 'mfaRequiredMessage';
  static const String changePasswordSubtitle = 'changePasswordSubtitle';
  static const String exportData = 'exportData';
  static const String exportDataSubtitle = 'exportDataSubtitle';
  static const String deleteAccount = 'deleteAccount';
  static const String deleteAccountSubtitle = 'deleteAccountSubtitle';
  static const String dataExported = 'dataExported';
  static const String accountDeleted = 'accountDeleted';
  static const String confirmNewPassword = 'confirmNewPassword';
  static const String passwordsMismatch = 'passwordsMismatch';
  static const String passwordUpdated = 'passwordUpdated';
  static const String verifyEmailTitle = 'verifyEmailTitle';
  static const String verifyEmailBanner = 'verifyEmailBanner';
  static const String verifyEmailDescription = 'verifyEmailDescription';
  static const String verifyEmailCodeLabel = 'verifyEmailCodeLabel';
  static const String verifyEmailSubmit = 'verifyEmailSubmit';
  static const String verifyEmailResend = 'verifyEmailResend';
  static const String verifyEmailSentMessage = 'verifyEmailSentMessage';
  static const String emailVerifiedMessage = 'emailVerifiedMessage';
  static const String emailNotVerified = 'emailNotVerified';
  static const String block = 'block';
  static const String unblock = 'unblock';
  static const String blockUser = 'blockUser';
  static const String report = 'report';
  static const String reportPost = 'reportPost';
  static const String reportSubmitted = 'reportSubmitted';
  static const String userBlocked = 'userBlocked';
  static const String userUnblocked = 'userUnblocked';
  static const String searchEverything = 'searchEverything';
  static const String searchStartTyping = 'searchStartTyping';
  static const String searchRecent = 'searchRecent';
  static const String searchClearHistory = 'searchClearHistory';
  static const String searchPeople = 'searchPeople';
  static const String searchNoResults = 'searchNoResults';
  static const String searchNoResultsMessage = 'searchNoResultsMessage';
  static const String reviewTitle = 'reviewTitle';
  static const String reviewEmpty = 'reviewEmpty';
  static const String reviewEmptyMessage = 'reviewEmptyMessage';
  static const String reviewProgress = 'reviewProgress';
  static const String reviewNext = 'reviewNext';
  static const String reviewFinish = 'reviewFinish';
  static const String reviewCorrect = 'reviewCorrect';
  static const String reviewIncorrect = 'reviewIncorrect';
  static const String reviewComplete = 'reviewComplete';
  static const String reviewScore = 'reviewScore';
  static const String reviewRestart = 'reviewRestart';
  static const String notificationPreferences = 'notificationPreferences';
  static const String notificationPreferencesSubtitle =
      'notificationPreferencesSubtitle';
  static const String inAppChannel = 'inAppChannel';
  static const String pushChannel = 'pushChannel';
  static const String quietHours = 'quietHours';
  static const String quietHoursSubtitle = 'quietHoursSubtitle';
  static const String quietHoursStart = 'quietHoursStart';
  static const String quietHoursEnd = 'quietHoursEnd';
  static const String timezoneLabel = 'timezoneLabel';
  static const String preferencesSaved = 'preferencesSaved';
  static const String preferencesSaveFailed = 'preferencesSaveFailed';
  static const String notificationTypes = 'notificationTypes';
  static const String comments = 'comments';
  static const String adminConsole = 'adminConsole';
  static const String adminConsoleSubtitle = 'adminConsoleSubtitle';
  static const String reports = 'reports';
  static const String users = 'users';
  static const String auditLog = 'auditLog';
  static const String suspend = 'suspend';
  static const String reinstate = 'reinstate';
  static const String suspendReason = 'suspendReason';
  static const String suspendDuration = 'suspendDuration';
  static const String resolve = 'resolve';
  static const String dismiss = 'dismiss';
  static const String noReports = 'noReports';
  static const String noUsers = 'noUsers';
  static const String noAuditEntries = 'noAuditEntries';
  static const String suspensionApplied = 'suspensionApplied';
  static const String suspensionLifted = 'suspensionLifted';
  static const String reportHandled = 'reportHandled';
  static const String suspendedAccounts = 'suspendedAccounts';
  static const String changeAvatar = 'changeAvatar';
  static const String avatarUpdated = 'avatarUpdated';
  static const String avatarUploadFailed = 'avatarUploadFailed';
  static const String crashReporting = 'crashReporting';
  static const String crashReportingSubtitle = 'crashReportingSubtitle';

  static const List<String> allKeys = [
    appName,
    appTagline,
    welcome,
    welcomeBack,
    startLearning,
    nextJourney,
    skip,
    continueLabel,
    retry,
    cancel,
    confirm,
    save,
    delete,
    back,
    close,
    search,
    loading,
    unavailable,
    errorTitle,
    errorMessage,
    badResponse,
    networkTimeout,
    networkUnreachable,
    sessionExpired,
    invalidCredentials,
    emailInUse,
    validationError,
    fieldRequired,
    invalidEmail,
    passwordTooShort,
    displayNameTooShort,
    emptyTitle,
    emptyMessage,
    language,
    theme,
    darkMode,
    lightMode,
    notifications,
    settings,
    profile,
    signOut,
    home,
    courses,
    coursesSubtitle,
    code,
    league,
    lessons,
    quizzes,
    challenges,
    badges,
    streak,
    dayStreak,
    totalXp,
    level,
    rank,
    yourProgress,
    continueLearning,
    dailyQuests,
    dailyChallenge,
    explore,
    seeAll,
    myCourses,
    locked,
    completed,
    inProgress,
    all,
    emailAddress,
    password,
    confirmPassword,
    forgotPassword,
    login,
    register,
    createAccount,
    rememberMe,
    orContinueWith,
    continueWithGoogle,
    noAccount,
    haveAccount,
    verificationCode,
    digitsAccepted,
    changePassword,
    privacyPolicy,
    privacyPolicySubtitle,
    termsOfService,
    termsOfServiceSubtitle,
    currentPassword,
    newPassword,
    sessions,
    stepUp,
    scanCode,
    enterCode,
    saveRecoveryCodes,
    lessonComplete,
    markComplete,
    nextSection,
    previousSection,
    codeExample,
    runCode,
    output,
    quizComplete,
    score,
    xpEarned,
    reviewMistakes,
    correct,
    incorrect,
    question,
    leaderboard,
    weekly,
    allTime,
    friends,
    achievementsTitle,
    unlocked,
    lockedBadge,
    playground,
    languageSettings,
    selectLanguage,
    rtlLanguages,
    ltrLanguages,
    pageNotFound,
    backHome,
    continueJourney,
    fullName,
    createYourAccount,
    startDeveloperJourney,
    acceptTerms,
    accountCreated,
    resetPassword,
    resetInstructions,
    sendResetLink,
    recoverySent,
    yourPath,
    yourStats,
    dayStreakCount,
    goldLeague,
    challenge,
    preparingQuiz,
    noQuestions,
    quizSoon,
    loadingRanks,
    noRanks,
    completeLessonForRank,
    checkNewBadges,
    loadingBadges,
    noBadges,
    keepLearningBadge,
    ofUnlocked,
    community,
    activity,
    noActivity,
    shareFirstAchievement,
    noFriends,
    inviteFriend,
    levelXp,
    allCaughtUp,
    notificationsEmptyMessage,
    markRead,
    getStreakReminders,
    codeBroDarkOnly,
    helpSupport,
    contactTeam,
    xpOf,
    nextLevelXp,
    seniorDeveloper,
    architect,
    rankNumber,
    like,
    unlike,
    quizTitle,
    finishQuiz,
    quizSubmitting,
    quizSubmitFailed,
    quizCorrectAnswer,
    quizYourAnswer,
    quizExplanation,
    quizNotAnswered,
    next,
    backToCourses,
    running,
    run,
    fixBugPrompt,
    submitSolution,
    sectionsCompleted,
    xpReward,
    timeSpent,
    reviewLesson,
    completeLesson,
    codeComparison,
    closeComparison,
    searchCourses,
    loadingCourses,
    noCourses,
    noCoursesMessage,
    clearSearch,
    copyCode,
    codeCopied,
    original,
    modified,
    added,
    removed,
    changed,
    learnByBuilding,
    levelUpSkills,
    writeFiveLines,
    resetCode,
    bookmarkCourse,
    questsDone,
    streakMaintained,
    welcomeDescription,
    learnByBuildingDescription,
    levelUpSkillsDescription,
    changesSummary,
    securityCenter,
    securitySubtitle,
    twoFactorAuth,
    twoFactorEnabled,
    twoFactorDisabled,
    enableTwoFactor,
    disableTwoFactor,
    previewMode,
    executionUnavailable,
    securityLoading,
    securityUnavailable,
    securityTip,
    securityTipMessage,
    verificationInstructions,
    enterSixDigits,
    otpInputLabel,
    invalidVerificationCode,
    tooManyAttempts,
    useRecoveryCode,
    recoveryCodeHint,
    verificationSuccess,
    scanCodeInstructions,
    setupKeyLabel,
    copySetupKey,
    manualEntryHint,
    recoveryCodesTitle,
    recoveryCodesInstructions,
    recoveryCodesWarning,
    recoveryCodesSaved,
    recoveryCodesRegenerate,
    copyRecoveryCodes,
    codesCopied,
    showRecoveryCodes,
    hideRecoveryCodes,
    trustedDevices,
    trustedDevicesSubtitle,
    currentDevice,
    lastActive,
    revokeDevice,
    revokeAllDevices,
    revokeDeviceConfirm,
    revokeAllConfirm,
    deviceRevoked,
    allDevicesRevoked,
    newLoginTitle,
    newLoginMessage,
    reviewSessions,
    stepUpTitle,
    stepUpMessage,
    stepUpWithCode,
    stepUpWithPassword,
    mfaRequiredMessage,
    changePasswordSubtitle,
    exportData,
    exportDataSubtitle,
    deleteAccount,
    deleteAccountSubtitle,
    dataExported,
    accountDeleted,
    confirmNewPassword,
    passwordsMismatch,
    passwordUpdated,
    verifyEmailTitle,
    verifyEmailBanner,
    verifyEmailDescription,
    verifyEmailCodeLabel,
    verifyEmailSubmit,
    verifyEmailResend,
    verifyEmailSentMessage,
    emailVerifiedMessage,
    emailNotVerified,
    block,
    unblock,
    blockUser,
    report,
    reportPost,
    reportSubmitted,
    userBlocked,
    userUnblocked,
    searchEverything,
    searchStartTyping,
    searchRecent,
    searchClearHistory,
    searchPeople,
    searchNoResults,
    searchNoResultsMessage,
    reviewTitle,
    reviewEmpty,
    reviewEmptyMessage,
    reviewProgress,
    reviewNext,
    reviewFinish,
    reviewCorrect,
    reviewIncorrect,
    reviewComplete,
    reviewScore,
    reviewRestart,
    notificationPreferences,
    notificationPreferencesSubtitle,
    inAppChannel,
    pushChannel,
    quietHours,
    quietHoursSubtitle,
    quietHoursStart,
    quietHoursEnd,
    timezoneLabel,
    preferencesSaved,
    preferencesSaveFailed,
    notificationTypes,
    comments,
    adminConsole,
    adminConsoleSubtitle,
    reports,
    users,
    auditLog,
    suspend,
    reinstate,
    suspendReason,
    suspendDuration,
    resolve,
    dismiss,
    noReports,
    noUsers,
    noAuditEntries,
    suspensionApplied,
    suspensionLifted,
    reportHandled,
    suspendedAccounts,
    changeAvatar,
    avatarUpdated,
    avatarUploadFailed,
    crashReporting,
    crashReportingSubtitle,
  ];
}

/// Completeness report for a translation catalogue.
class TranslationCompleteness {
  final String locale;
  final int translated;
  final int total;
  final List<String> missing;

  const TranslationCompleteness({
    required this.locale,
    required this.translated,
    required this.total,
    required this.missing,
  });

  double get ratio => total == 0 ? 0 : translated / total;
  bool get isComplete => missing.isEmpty;
}
