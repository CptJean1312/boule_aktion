import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'src/models.dart';
part 'src/storage.dart';
part 'src/helpers.dart';
part 'src/app_shell.dart';
part 'src/home_and_match.dart';
part 'src/stats_views.dart';
part 'src/settings_views.dart';
part 'src/wiki.dart';

void main() {
  runApp(const BouleAktionApp());
}

/// =====================
/// THEME (schwarz/rot/weiß, atzig)
/// =====================
class BouleAktionApp extends StatelessWidget {
  const BouleAktionApp({super.key});

  @override
  Widget build(BuildContext context) {
    const black = Color(0xFF0B0B0B);
    const red = Color(0xFFE10600);
    const white = Color(0xFFF5F5F5);

    final theme = ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: black,
      colorScheme: const ColorScheme.dark(
        primary: red,
        secondary: red,
        surface: Color(0xFF121212),
        onPrimary: white,
        onSurface: white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: black,
        foregroundColor: white,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF121212),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        elevation: 0,
      ),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(fontWeight: FontWeight.w800),
        titleLarge: TextStyle(fontWeight: FontWeight.w800),
      ),
      useMaterial3: true,
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Antifaschistische Boule Aktion',
      theme: theme,
      home: const BootScreen(),
    );
  }
}
