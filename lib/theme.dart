import 'package:flutter/material.dart';

class C {
  static const ink = Color(0xFF16181D);
  static const ink2 = Color(0xFF22262F);
  static const ink3 = Color(0xFF2C303A);
  static const ground = Color(0xFFF6F5F1);
  static const teal = Color(0xFF0F766E);
  static const tealBright = Color(0xFF14B8A6);
  static const orange = Color(0xFFEA580C);
  static const orangeSoft = Color(0xFFFFF4E8);
  static const orangeLight = Color(0xFFFDBA74);
  static const green = Color(0xFF15803D);
  static const greenBright = Color(0xFF4ADE80);
  static const muted = Color(0xFF5B6170);
  static const mutedDark = Color(0xFFB9BDC7);
  static const line = Color(0xFFE2E0D9);
  static const soft = Color(0xFFF0EEE8);
}

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: C.teal, primary: C.teal),
    scaffoldBackgroundColor: C.ground,
    appBarTheme: const AppBarTheme(
      backgroundColor: C.ground,
      surfaceTintColor: Colors.transparent,
      foregroundColor: C.ink,
      elevation: 0,
    ),
  );
}

BoxDecoration cardBox({Color color = Colors.white, double radius = 18}) =>
    BoxDecoration(color: color, borderRadius: BorderRadius.circular(radius));
