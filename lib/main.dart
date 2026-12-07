import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/services/firebase_bootstrap.dart';
import 'core/theme/theme.dart';
import 'core/widgets/fluid_background.dart';
import 'features/auth/services/cloud_sync_service.dart';
import 'features/home/screens/home_screen.dart';
import 'features/settings/providers/settings_provider.dart';
import 'l10n/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kIsWeb) {
    usePathUrlStrategy();
    RendererBinding.instance.ensureSemantics();
  }

  await FirebaseBootstrap.init();
  await Future.wait([
    initializeDateFormatting('ar', null),
    initializeDateFormatting('en', null),
  ]);

  runApp(
    const ProviderScope(
      child: SiyaqApp(),
    ),
  );
}

class SiyaqApp extends ConsumerWidget {
  const SiyaqApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    PerformanceModeScope.reducedEffects = settings.reducedEffectsMode;
    // Keep auto-sync controller active across app lifecycle
    ref.watch(cloudSyncProvider);

    final themeMode = switch (settings.themeMode) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    final activeLocale = Locale(settings.languageCode == 'en' ? 'en' : 'ar');

    return MaterialApp(
      title: 'ميقاف - Meeqaf',
      debugShowCheckedModeBanner: false,
      locale: activeLocale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: SiyaqTheme.lightTheme,
      darkTheme: SiyaqTheme.darkTheme,
      themeMode: themeMode,
      onGenerateRoute: (settingsRoute) {
        int initialIndex = 0;
        final name = settingsRoute.name ?? '/';
        if (name.contains('calendar')) initialIndex = 1;
        if (name.contains('assistant')) initialIndex = 2;
        if (name.contains('settings')) initialIndex = 3;
        return MaterialPageRoute(
          settings: settingsRoute,
          builder: (context) => HomeScreen(initialIndex: initialIndex),
        );
      },
    );
  }
}
