import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/localization/app_localizations.dart';
import '../core/theme/app_colors.dart';

const List<String> shellPaths = <String>[
  '/home',
  '/courses',
  '/playground',
  '/leaderboard',
  '/profile',
];

int shellIndexFor(String location) {
  final index = shellPaths.indexWhere(
    (path) => location == path || location.startsWith('$path/'),
  );
  return index < 0 ? 0 : index;
}

/// Bottom-navigation shell shared by the five primary destinations.
///
/// Keeping the nav in the router (instead of inside the home page) means deep
/// links and back navigation keep the same chrome as ordinary tab switches.
class AppShell extends StatelessWidget {
  final int selectedIndex;
  final Widget child;

  const AppShell({super.key, required this.selectedIndex, required this.child});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final labels = <String>[
      l10n.home,
      l10n.courses,
      l10n.code,
      l10n.league,
      l10n.profile,
    ];
    const icons = <IconData>[
      Icons.home_rounded,
      Icons.menu_book_rounded,
      Icons.terminal_rounded,
      Icons.leaderboard_rounded,
      Icons.person_rounded,
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) => context.go(shellPaths[index]),
        destinations: [
          for (var i = 0; i < labels.length; i++)
            NavigationDestination(icon: Icon(icons[i]), label: labels[i]),
        ],
      ),
    );
  }
}
