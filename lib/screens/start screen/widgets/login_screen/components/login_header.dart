import 'package:flutter/material.dart';

import '../../../../../../core/screen size/screen_size.dart';
import '../../../../../../core/theme/app_colors.dart';
import '../../../../../../core/theme/app_text_styles.dart';

class LoginHeader extends StatelessWidget {
  final bool active;

  const LoginHeader({
    super.key,
    required this.active,
  });

  @override
  Widget build(
      BuildContext context,
      ) {

    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.stretch,

      children: [

        // ========================================================
        // Welcome
        // ========================================================

        AnimatedContainer(
          duration:
          const Duration(
            milliseconds: 250,
          ),

          transform:
          Matrix4.translationValues(
            active ? -4 : 0,
            0,
            0,
          ),

          child:
          AnimatedDefaultTextStyle(
            duration:
            const Duration(
              milliseconds: 250,
            ),

            style:
            AppTextStyles.labelActive.copyWith(
              color: active
                  ? AppColors.primaryLighter
                  : AppColors.primaryLight,

              fontSize:
              width(context) * 0.029,

              fontWeight:
              FontWeight.w600,
            ),

            child:
            const Text(
              'مرحبًا بعودتك',

              textAlign:
              TextAlign.right,
            ),
          ),
        ),

        SizedBox(
          height:
          height(context) * 0.018,
        ),

        // ========================================================
        // Title
        // ========================================================

        Text(
          'تسجيل الدخول',

          textAlign:
          TextAlign.right,

          style:
          AppTextStyles.h1.copyWith(
            fontSize:
            width(context) * 0.061,

            fontWeight:
            FontWeight.w500,

            height: 1.2,
          ),
        ),

        SizedBox(
          height:
          height(context) * 0.012,
        ),

        // ========================================================
        // Description
        // ========================================================

        Text(
          'أدخل بيانات حسابك للوصول إلى بطولاتك.',

          textAlign:
          TextAlign.right,

          style:
          AppTextStyles.body.copyWith(
            color:
            AppColors.textMuted,

            fontSize:
            width(context) * 0.027,

            height: 1.6,
          ),
        ),
      ],
    );
  }
}