import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/localization/app_localizations.dart';
import '../core/observability/error_reporting.dart';
import '../core/localization/app_locale.dart';
import '../core/localization/locale_controller.dart';
import '../core/state/app_providers.dart';
import 'router.dart';
import 'theme.dart';

class CodeBroApp extends ConsumerStatefulWidget {
  const CodeBroApp({super.key});

  @override
  ConsumerState<CodeBroApp> createState() => _CodeBroAppState();
}

class _CodeBroAppState extends ConsumerState<CodeBroApp> {
  VoidCallback? _restoreErrorHooks;

  @override
  void initState() {
    super.initState();
    _restoreErrorHooks = installErrorHooks(ref.read(errorReportingProvider));
  }

  @override
  void dispose() {
    _restoreErrorHooks?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final localeController = ref.watch(localeControllerProvider);
    return ListenableBuilder(
      listenable: localeController,
      builder: (context, _) {
        return LocaleScope(
          controller: localeController,
          child: Directionality(
            textDirection: localeController.direction,
            child: MaterialApp.router(
              title: 'CodeBro',
              debugShowCheckedModeBanner: false,
              routerConfig: router,
              theme: buildAppTheme(),
              locale: Locale(localeController.code),
              supportedLocales: AppLocale.supportedLocales,
              localizationsDelegates: AppLocalizations.delegates,
            ),
          ),
        );
      },
    );
  }
}
