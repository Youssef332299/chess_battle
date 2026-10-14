import 'package:flutter/material.dart';

import 'package:chess_battle/core/theme/app_colors.dart';
import 'package:chess_battle/core/screen size/screen_size.dart';

class RegisterProgress extends StatelessWidget {
  final int step;

  const RegisterProgress({
    super.key,
    required this.step,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: AnimatedContainer(
            duration:
            const Duration(milliseconds: 250),
            height:
            height(context) * 0.004,
            decoration: BoxDecoration(
              color: step >= 1
                  ? AppColors.primary
                  : AppColors.border,
              borderRadius:
              BorderRadius.circular(10),
            ),
          ),
        ),

        SizedBox(
          width: width(context) * 0.015,
        ),

        Expanded(
          child: AnimatedContainer(
            duration:
            const Duration(milliseconds: 250),
            height:
            height(context) * 0.004,
            decoration: BoxDecoration(
              color: step >= 2
                  ? AppColors.primary
                  : AppColors.border,
              borderRadius:
              BorderRadius.circular(10),
            ),
          ),
        ),
      ],
    );
  }
}