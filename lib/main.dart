import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MandelaApp());
}

class MandelaApp extends StatelessWidget {
  const MandelaApp({super.key});

  static const Color _azure = Color(0xFF24526C);
  static const Color _sage = Color(0xFFD2DCB6);
  static const Color _lightGray = Color(0xFFD9D9D9);
  static const Color _black = Color(0xFF111111);
  static const Color _charcoal = Color(0xFF2B2B2B);
  static const Color _white = Color(0xFFFFFFFF);
  static const Color _offWhite = Color(0xFFF7F7F7);

  @override
  Widget build(BuildContext context) {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: _azure,
      brightness: Brightness.light,
    );

    final colorScheme = baseScheme.copyWith(
      primary: _azure,
      onPrimary: _white,
      primaryContainer: _sage,
      onPrimaryContainer: _black,
      secondary: _charcoal,
      onSecondary: _white,
      secondaryContainer: _lightGray,
      onSecondaryContainer: _black,
      surface: _white,
      onSurface: _black,
      surfaceContainerLowest: _white,
      surfaceContainerLow: _offWhite,
      surfaceContainer: _lightGray,
      surfaceContainerHigh: _lightGray,
      surfaceContainerHighest: _sage,
      onSurfaceVariant: _charcoal,
      outline: _charcoal,
      outlineVariant: _lightGray,
    );

    const textTheme = TextTheme(
      headlineSmall: TextStyle(
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w700,
        color: _black,
      ),
      titleLarge: TextStyle(
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w600,
        color: _black,
      ),
      titleMedium: TextStyle(
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w600,
        color: _black,
      ),
      titleSmall: TextStyle(
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w500,
        color: _black,
      ),
      bodyLarge: TextStyle(
        fontFamily: 'Calibri',
        color: _black,
      ),
      bodyMedium: TextStyle(
        fontFamily: 'Calibri',
        color: _black,
      ),
      bodySmall: TextStyle(
        fontFamily: 'Calibri',
        color: _charcoal,
      ),
      labelLarge: TextStyle(
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w600,
      ),
      labelMedium: TextStyle(
        fontFamily: 'Calibri',
        fontWeight: FontWeight.w600,
      ),
    );

    return MaterialApp(
      title: 'Mandela Timetable Viewer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        textTheme: textTheme,
        scaffoldBackgroundColor: _white,
        appBarTheme: const AppBarTheme(
          backgroundColor: _white,
          foregroundColor: _black,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          titleTextStyle: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: _black,
          ),
          iconTheme: IconThemeData(color: _azure),
        ),
        cardTheme: CardThemeData(
          color: _offWhite,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: _lightGray),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: _azure,
            backgroundColor: _white,
            side: const BorderSide(color: _lightGray, width: 1.5),
            textStyle: const TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: _azure,
          foregroundColor: _white,
          elevation: 2,
          extendedTextStyle: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w600,
          ),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: _white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: _lightGray),
          ),
          titleTextStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: _black,
          ),
          contentTextStyle: const TextStyle(
            fontFamily: 'Calibri',
            fontSize: 15,
            color: _charcoal,
          ),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}