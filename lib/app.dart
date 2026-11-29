import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:couple_mt/core/providers/preferences_provider.dart';
import 'package:couple_mt/core/providers/theme_provider.dart';
import 'package:couple_mt/core/theme/app_theme.dart';
import 'package:couple_mt/features/auth/presentation/auth_gate.dart';

class CoupleApp extends ConsumerWidget {
  const CoupleApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appThemeMode = ref.watch(appThemeModeProvider);
    final prefs = ref.watch(userPreferencesProvider);

    return MaterialApp(
      title: 'Couple MT',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.softPastel(),
      darkTheme: AppTheme.celestialDark(),
      themeMode: appThemeMode == AppThemeMode.celestialDark
          ? ThemeMode.dark
          : ThemeMode.light,
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: TextScaler.linear(prefs.fontScale),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const AuthGate(),
    );
  }
}
