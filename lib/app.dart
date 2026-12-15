import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/notifications/logic/notifications_providers.dart';
import 'l10n/app_localizations.dart';

class UpahGoApp extends ConsumerWidget {
  const UpahGoApp({super.key});

  /// Bahasa Indonesia is the only UI language (PRD Bab 10).
  static const locale = Locale('id');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(pushSetupProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      themeMode: ThemeMode.light,
      locale: locale,
      supportedLocales: const [locale],
      // Material delegates come from material_ui, not flutter_localizations:
      // material_ui widgets look up material_ui's MaterialLocalizations type.
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
