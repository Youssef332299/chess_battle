import 'package:flutter/material.dart';

import '../../../../../../core/screen size/screen_size.dart';
import '../../../../../../core/theme/app_colors.dart';
import '../../../../../../core/theme/app_shapes.dart';
import '../../../../../../core/theme/app_text_styles.dart';

class LoginRememberRow extends StatelessWidget {

  final bool rememberMe;

  final bool enabled;

  final ValueChanged<bool>
  onRememberChanged;

  final VoidCallback
  onForgotPassword;

  const LoginRememberRow({
    super.key,
    required this.rememberMe,
    required this.enabled,
    required this.onRememberChanged,
    required this.onForgotPassword,
  });

  @override
  Widget build(
      BuildContext context,
      ) {

    return Row(
      children: [

        // ========================================================
        // Forgot Password
        // ========================================================

        GestureDetector(
          onTap:
          enabled
              ? onForgotPassword
              : null,

          child:
          Text(
            'نسيت كلمة السر؟',

            style:
            AppTextStyles.link.copyWith(
              fontSize:
              width(context) * 0.021,
            ),
          ),
        ),

        const Spacer(),

        // ========================================================
        // Remember
        // ========================================================

        GestureDetector(
          onTap:
          enabled
              ? () {
            onRememberChanged(
              !rememberMe,
            );
          }
              : null,

          child: Row(
            children: [

              Text(
                'تذكرني',

                style:
                AppTextStyles.caption.copyWith(
                  color:
                  AppColors.textMuted,

                  fontSize:
                  width(context) * 0.021,
                ),
              ),

              SizedBox(
                width:
                width(context) * 0.015,
              ),

              AnimatedContainer(
                duration:
                const Duration(
                  milliseconds: 180,
                ),

                width:
                width(context) * 0.042,

                height:
                width(context) * 0.042,

                decoration:
                BoxDecoration(
                  color:
                  rememberMe
                      ? AppColors.primary
                      : AppColors.white,

                  borderRadius:
                  BorderRadius.circular(
                    3,
                  ),

                  border:
                  Border.all(
                    color:
                    rememberMe
                        ? AppColors.primaryLight
                        : const Color(
                      0xFF5B5D66,
                    ),
                  ),
                ),

                child:
                AnimatedSwitcher(
                  duration:
                  const Duration(
                    milliseconds: 150,
                  ),

                  child:
                  rememberMe
                      ? Icon(
                    Icons.check_rounded,

                    key:
                    const ValueKey(
                      'checked',
                    ),

                    color:
                    AppColors.white,

                    size:
                    width(context) *
                        0.032,
                  )
                      : const SizedBox(
                    key:
                    ValueKey(
                      'unchecked',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}