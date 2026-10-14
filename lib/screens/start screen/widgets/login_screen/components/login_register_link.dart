import 'package:flutter/material.dart';

import '../../../../../../core/screen size/screen_size.dart';
import '../../../../../../core/theme/app_colors.dart';
import '../../../../../../core/theme/app_text_styles.dart';

class LoginRegisterLink
    extends StatelessWidget {

  final bool enabled;

  final VoidCallback onTap;

  const LoginRegisterLink({
    super.key,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(
      BuildContext context,
      ) {

    return GestureDetector(
      onTap:
      enabled
          ? onTap
          : null,

      child:
      Center(
        child:
        RichText(
          textDirection:
          TextDirection.rtl,

          text:
          TextSpan(
            children: [

              TextSpan(
                text:
                'ليس لديك حساب؟ ',

                style:
                AppTextStyles.caption.copyWith(
                  color:
                  AppColors.textMuted,

                  fontSize:
                  width(context) *
                      0.021,
                ),
              ),

              TextSpan(
                text:
                'أنشئ حسابًا جديدًا',

                style:
                AppTextStyles.link.copyWith(
                  fontSize:
                  width(context) *
                      0.021,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}