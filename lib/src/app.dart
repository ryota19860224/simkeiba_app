import 'package:flutter/material.dart';

import 'screens/dashboard_screen.dart';

class SimKeibaApp extends StatelessWidget {
  const SimKeibaApp({super.key});

  static const gold = Color(0xFFB98518);
  static const green = Color(0xFF168A55);
  static const background = Color(0xFFF4F8F2);
  static const surface = Color(0xFFFFFFFF);

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: green,
      brightness: Brightness.light,
      surface: surface,
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '競馬シュミレータR',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: scheme.copyWith(primary: green, secondary: gold),
        scaffoldBackgroundColor: background,
        cardTheme: CardThemeData(
          color: surface,
          elevation: 2,
          shadowColor: const Color(0x18143828),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: Color(0xFFDCE9E0)),
          ),
        ),
        dividerTheme: const DividerThemeData(
          color: Color(0xFFE5EEE8),
          thickness: 1,
          space: 1,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: background,
          surfaceTintColor: Colors.transparent,
          foregroundColor: Color(0xFF173B2C),
          elevation: 0,
          titleSpacing: 20,
        ),
        segmentedButtonTheme: SegmentedButtonThemeData(
          style: ButtonStyle(
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            side: const WidgetStatePropertyAll(
              BorderSide(color: Color(0xFFD4E4D9)),
            ),
            textStyle: const WidgetStatePropertyAll(
              TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ),
      home: const DashboardScreen(),
    );
  }
}
