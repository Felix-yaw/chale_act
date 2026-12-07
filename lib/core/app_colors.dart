import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  static const Color background = Color(0xFF08090F);
  static const Color obsidian = Color(0xFF0F111A);
  static const Color surface = Color(0xFF1A1D2E);
  static const Color elevated = Color(0xFF23273D);
  static const Color kenteGold = Color(0xFFF5B700);
  static const Color kenteGoldLight = Color(0xFFFFD036);
  static const Color kenteGoldDark = Color(0xFFB88600);
  static const Color adinkraEmerald = Color(0xFF00C896);
  static const Color emeraldLight = Color(0xFF1AE0AC);
  static const Color emeraldDark = Color(0xFF008A67);
  static const Color coralRed = Color(0xFFFF4D5A);
  static const Color coralLight = Color(0xFFFF6B76);
  static const Color coralDark = Color(0xFFC42B37);
  static const Color electricIndigo = Color(0xFF6C5CE7);
  static const Color indigoLight = Color(0xFF8375FF);
  static const Color indigoDark = Color(0xFF4838B8);
  static const Color cardBottom = Color(0xFF161929);
  static const Color heroMid = Color(0xFF4B3CC4);
  static const Color heroDeep = Color(0xFF1D1B4B);

  static const List<Color> kenteStripColors = [
    kenteGold, // 0-10
    adinkraEmerald, // 10-18
    coralRed, // 18-26
    obsidian, // 26-30
    electricIndigo, // 30-38
  ];

  static const List<double> kenteStripStops = [
    0,
    10 / 38,
    18 / 38,
    26 / 38,
    30 / 38,
    1,
  ];

  static const Color slate200 = Color(0xFFE2E8F0);
  static const Color slate300 = Color(0xFFCBD5E1);
  static const Color slate400 = Color(0xFF94A3B8);
  static const Color slate500 = Color(0xFF64748B);
  static const Color orange400 = Color(0xFFFB923C);
  static const Color indigo100 = Color(0xFFE0E7FF);
  static const Color indigo200 = Color(0xFFC7D2FE);
  static const Color indigo300 = Color(0xFFA5B4FC);
}
