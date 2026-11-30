import '../../../../core/localization/app_localizations.dart';

class OnboardingContent {
  final String title;
  final String description;
  final int pageIndex;

  const OnboardingContent({
    required this.title,
    required this.description,
    required this.pageIndex,
  });

  static List<OnboardingContent> pages(AppLocalizations l10n) => [
    OnboardingContent(
      title: l10n.welcome,
      description: l10n.welcomeDescription,
      pageIndex: 0,
    ),
    OnboardingContent(
      title: l10n.learnByBuilding,
      description: l10n.learnByBuildingDescription,
      pageIndex: 1,
    ),
    OnboardingContent(
      title: l10n.levelUpSkills,
      description: l10n.levelUpSkillsDescription,
      pageIndex: 2,
    ),
  ];
}
