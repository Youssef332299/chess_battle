import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppShadows {
  AppShadows._();

  static List<BoxShadow> purpleGlow = [
    BoxShadow(
      color: AppColors.primary.withOpacity(0.14),
      blurRadius: 18,
      spreadRadius: 1,
    ),
  ];

  static List<BoxShadow> buttonGlow = [
    BoxShadow(
      color: AppColors.primary.withOpacity(0.18),
      blurRadius: 18,
      spreadRadius: 1,
    ),
  ];

  static List<BoxShadow> card = [
    BoxShadow(
      color: Colors.black.withOpacity(0.18),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];
}