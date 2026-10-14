import 'package:flutter/material.dart';

import 'package:chess_battle/core/theme/app_colors.dart';
import 'package:chess_battle/core/theme/app_shapes.dart';
import 'package:chess_battle/core/theme/app_text_styles.dart';
import 'package:chess_battle/core/screen size/screen_size.dart';

class RatingField extends StatelessWidget {
  final String label;
  final TextEditingController controller;

  const RatingField({
    super.key,
    required this.label,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.end,
      children: [
        Text(
          label,
          style:
          AppTextStyles.label.copyWith(
            color:
            AppColors.textSecondary,
          ),
        ),

        SizedBox(
          height: height(context) * 0.008,
        ),

        Container(
          height:
          height(context) * 0.062,

          decoration:
          BoxDecoration(
            color:
            AppColors.surface,

            borderRadius:
            BorderRadius.circular(
              AppShapes.inputRadius,
            ),

            border: Border.all(
              color:
              AppColors.border,
            ),
          ),

          child: TextFormField(
            controller:
            controller,

            keyboardType:
            TextInputType.number,

            textAlign:
            TextAlign.right,

            style:
            AppTextStyles.body.copyWith(
              color:
              AppColors.textPrimary,
            ),

            validator: (value) {
              final rating =
              int.tryParse(
                value?.trim() ?? '',
              );

              if (rating == null) {
                return 'أدخل رقمًا صحيحًا';
              }

              if (rating < 0) {
                return 'التقييم غير صحيح';
              }

              return null;
            },

            decoration:
            InputDecoration(
              border:
              InputBorder.none,

              hintText:
              'أدخل التصنيف',

              hintStyle:
              AppTextStyles.body
                  .copyWith(
                color:
                AppColors.textMuted,
              ),

              suffixIcon:
              Icon(
                Icons
                    .show_chart_rounded,
                color:
                AppColors.textMuted,
                size:
                width(context) *
                    0.05,
              ),

              contentPadding:
              EdgeInsets.symmetric(
                horizontal:
                width(context) *
                    0.03,
                vertical:
                height(context) *
                    0.016,
              ),
            ),
          ),
        ),
      ],
    );
  }
}