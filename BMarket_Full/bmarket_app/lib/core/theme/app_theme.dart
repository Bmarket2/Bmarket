import 'package:flutter/material.dart';
class AppTheme {
  static const green = Color(0xFF16A638);
  static const darkGreen = Color(0xFF08752B);
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: green, primary: green),
    scaffoldBackgroundColor: const Color(0xFFF7F9F7),
    appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: darkGreen, elevation: 0),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: const Color(0xFFF0F3F1),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
    ),
  );
}
