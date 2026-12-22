import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'providers/app_providers.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/onboarding_screen.dart';

class RendiApp extends ConsumerWidget {
  const RendiApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(profileProvider);

    const seedColor = Color(0xFF0F766E);
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.light,
    );

    const buttonTextStyle = TextStyle(
      fontSize: 16.5,
      fontWeight: FontWeight.w700,
    );

    return MaterialApp(
      title: 'RendiApp',
      debugShowCheckedModeBanner: false,
      locale: const Locale('es', 'CL'),
      supportedLocales: const [
        Locale('es', 'CL'),
        Locale('es'),
      ],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        textTheme: const TextTheme(
          headlineSmall: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          titleMedium: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          titleSmall: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          bodyLarge: TextStyle(fontSize: 17, height: 1.35),
          bodyMedium: TextStyle(fontSize: 16, height: 1.35),
          bodySmall: TextStyle(fontSize: 14.5, height: 1.3),
          labelLarge: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
          labelMedium: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
          labelSmall: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
        ),
        appBarTheme: const AppBarTheme(
          titleTextStyle: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F172A),
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colorScheme.outlineVariant),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 18,
          ),
          labelStyle: const TextStyle(fontSize: 16.5),
          hintStyle: const TextStyle(fontSize: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 56),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            iconSize: 23,
            textStyle: buttonTextStyle,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 56),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            iconSize: 23,
            textStyle: buttonTextStyle,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            textStyle: buttonTextStyle,
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          extendedPadding: EdgeInsets.symmetric(horizontal: 22, vertical: 16),
          extendedTextStyle: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      home: profileAsync.when(
        loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        error: (err, _) => Scaffold(
          body: Center(child: Text('Error al iniciar la aplicación: $err')),
        ),
        data: (bootstrap) => bootstrap.requiereOnboarding
            ? const OnboardingScreen()
            : const HomeScreen(),
      ),
    );
  }
}
