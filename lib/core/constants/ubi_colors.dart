import 'package:flutter/material.dart';

class UbiColors {
  // Backgrounds
  static const bgPrimary    = Color(0xFF0A0A0F);   // Near black
  static const bgSecondary  = Color(0xFF111118);   // Card bg
  static const bgTertiary   = Color(0xFF1A1A24);   // Elevated surface
  static const bgGlass      = Color(0x1AFFFFFF);   // Glass effect

  // Accent Colors
  static const accentPrimary  = Color(0xFF6C63FF);  // Purple — main
  static const accentCyan     = Color(0xFF00D4FF);  // Cyan
  static const accentBlue     = Color(0xFF2962FF);  // Blue — idle state
  static const accentGreen    = Color(0xFF00FF88);  // Green — success/speaking
  static const accentGold     = Color(0xFFFFD700);  // Gold — secure/vault
  static const accentRed      = Color(0xFFFF4444);  // Red — error/locked

  // Text
  static const textPrimary   = Color(0xFFE8E8F0);  // Near white
  static const textSecondary = Color(0xFF8888A0);  // Muted
  static const textMuted     = Color(0xFF444460);  // Very muted

  // Borders
  static const borderSubtle  = Color(0xFF2A2A3A);  // Card borders
  static const borderActive  = Color(0xFF6C63FF);  // Active element

  // Glow effects
  static const glowPurple = Color(0x406C63FF);
  static const glowCyan   = Color(0x4000D4FF);
  static const glowGreen  = Color(0x4000FF88);
  static const glowGold   = Color(0x40FFD700);
}

class UbiTypography {
  static const fontFamily = 'Outfit'; // Using Outfit as requested
  
  static const h1 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28, fontWeight: FontWeight.w700,
    color: UbiColors.textPrimary, letterSpacing: -0.5,
  );
  static const h2 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22, fontWeight: FontWeight.w600,
    color: UbiColors.textPrimary, letterSpacing: -0.3,
  );
  static const body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15, fontWeight: FontWeight.w400,
    color: UbiColors.textPrimary, height: 1.5,
  );
  static const caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12, fontWeight: FontWeight.w400,
    color: UbiColors.textSecondary, letterSpacing: 0.2,
  );
  static const label = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11, fontWeight: FontWeight.w600,
    color: UbiColors.accentPrimary, letterSpacing: 1.2,
  );
}
