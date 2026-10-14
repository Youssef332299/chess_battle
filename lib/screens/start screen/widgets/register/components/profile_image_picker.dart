import 'dart:io';

import 'package:flutter/material.dart';

import 'package:chess_battle/core/theme/app_colors.dart';
import 'package:chess_battle/core/theme/app_shapes.dart';
import 'package:chess_battle/core/theme/app_text_styles.dart';
import 'package:chess_battle/core/screen size/screen_size.dart';

class ProfileImagePicker
    extends StatelessWidget {
  final File? image;
  final VoidCallback onPick;

  const ProfileImagePicker({
    super.key,
    required this.image,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.end,
      children: [
        Text(
          'صورة ملفك الشخصي',
          style:
          AppTextStyles.label.copyWith(
            color:
            AppColors.textSecondary,
          ),
        ),

        SizedBox(
          height: height(context) * 0.009,
        ),

        GestureDetector(
          onTap: onPick,
          child: Container(
            width: double.infinity,

            padding:
            EdgeInsets.all(
              width(context) * 0.03,
            ),

            decoration: BoxDecoration(
              color:
              AppColors.surfacePurple,

              borderRadius:
              BorderRadius.circular(
                AppShapes.cardRadius,
              ),

              border: Border.all(
                color:
                AppColors.borderFocused,
              ),
            ),

            child: Row(
              children: [
                Container(
                  width:
                  width(context) *
                      0.16,

                  height:
                  width(context) *
                      0.16,

                  decoration:
                  BoxDecoration(
                    shape:
                    BoxShape.circle,

                    border:
                    Border.all(
                      color:
                      AppColors.primary,
                      width: 1.5,
                    ),

                    image: image != null
                        ? DecorationImage(
                      image:
                      FileImage(
                        image!,
                      ),
                      fit:
                      BoxFit.cover,
                    )
                        : null,
                  ),

                  child: image == null
                      ? Icon(
                    Icons
                        .person_outline_rounded,
                    color:
                    AppColors.primaryLight,
                    size:
                    width(context) *
                        0.085,
                  )
                      : null,
                ),

                SizedBox(
                  width:
                  width(context) *
                      0.03,
                ),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment
                        .end,
                    children: [
                      Text(
                        'صورة من جهازك',
                        textAlign:
                        TextAlign.right,
                        style: AppTextStyles
                            .bodyMedium
                            .copyWith(
                          color:
                          AppColors.textPrimary,
                        ),
                      ),

                      SizedBox(
                        height:
                        height(context) *
                            0.004,
                      ),

                      Text(
                        'الصورة الشخصية مطلوبة لإكمال التسجيل',
                        textAlign:
                        TextAlign.right,
                        style: AppTextStyles
                            .small
                            .copyWith(
                          color:
                          AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(
                  width:
                  width(context) *
                      0.02,
                ),

                Container(
                  padding:
                  EdgeInsets.symmetric(
                    horizontal:
                    width(context) *
                        0.025,
                    vertical:
                    height(context) *
                        0.006,
                  ),

                  decoration:
                  BoxDecoration(
                    color:
                    AppColors.primaryDeep,
                    borderRadius:
                    BorderRadius.circular(
                      AppShapes.smallRadius,
                    ),
                  ),

                  child: Text(
                    image == null
                        ? 'اختيار صورة'
                        : 'تغيير الصورة',
                    style: AppTextStyles
                        .small
                        .copyWith(
                      color:
                      AppColors.primaryLighter,
                      fontWeight:
                      FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}