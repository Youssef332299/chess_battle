import 'package:flutter/material.dart';

import 'package:chess_battle/core/theme/app_colors.dart';
import 'package:chess_battle/core/theme/app_text_styles.dart';
import 'package:chess_battle/core/screen size/screen_size.dart';

class RegisterHeader extends StatelessWidget {
  final int step;

  const RegisterHeader({
    super.key,
    required this.step,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.end,
      children: [
        Text(
          'إنشاء حساب · الخطوة $step من 2',
          style:
          AppTextStyles.small.copyWith(
            color: AppColors.primaryLight,
            fontWeight:
            FontWeight.w600,
          ),
        ),

        SizedBox(
          height: height(context) * 0.012,
        ),

        Text(
          step == 1
              ? 'بياناتك الأساسية'
              : 'ملفك الشطرنجي',
          textAlign: TextAlign.right,
          style:
          AppTextStyles.h1.copyWith(
            color: AppColors.textPrimary,
          ),
        ),

        SizedBox(
          height: height(context) * 0.007,
        ),

        Text(
          step == 1
              ? 'اختر الاسم الذي سيظهر لأصدقائك وبطولاتك.'
              : 'أكمل بيانات ملفك الشخصي لتبدأ اللعب.',
          textAlign: TextAlign.right,
          style:
          AppTextStyles.body.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}