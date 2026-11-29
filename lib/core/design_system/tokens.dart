import 'package:flutter/material.dart';

/// Central visual tokens for NexChat's liquid-glass design system.
abstract final class NexColors {
  static const wallpaperTop = Color(0xFF54206F);
  static const wallpaperMid = Color(0xFF171A3B);
  static const wallpaperBottom = Color(0xFF080D20);
  static const violet = Color(0xFFB89AFF);
  static const blue = Color(0xFF668CFF);
  static const cyan = Color(0xFF41DBE9);
  static const coral = Color(0xFFFF756C);
  static const lightCanvas = Color(0xFFF0F2FA);
  static const lightSurface = Color(0xFFFFFFFF);
  static const darkSurface = Color(0xFF202337);
  static const darkBackground = Color(0xFF0D101B);
  static const success = Color(0xFF4CE0AC);
}

abstract final class NexSpacing {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 20.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

abstract final class NexRadii {
  static const control = 12.0;
  static const card = 24.0;
  static const panel = 28.0;
  static const pill = 999.0;
}

abstract final class NexMotion {
  static const quick = Duration(milliseconds: 220);
  static const page = Duration(milliseconds: 450);
  static const curve = Curves.easeOutCubic;
}

abstract final class NexTypography {
  static const sectionLabel = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w600,
    letterSpacing: 2,
  );
  static const wordmark = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w800,
    letterSpacing: 4,
  );
}
