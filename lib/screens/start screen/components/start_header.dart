import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/screen size/screen_size.dart';

class StartHeader extends StatelessWidget {
  const StartHeader({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.stretch,
      children: [

        // ========================================================
        // Small Title
        // ========================================================

        Text(
          'أهلاً بك',
          textAlign: TextAlign.right,
          style: AppTextStyles.labelActive.copyWith(
            fontSize:
            width(context) * 0.033,
          ),
        ),

        SizedBox(
          height:
          height(context) * 0.018,
        ),

        // ========================================================
        // Main Title
        // ========================================================

        Text(
          'كيف تريد أن تبدأ؟',
          textAlign: TextAlign.right,
          style: AppTextStyles.h1.copyWith(
            fontSize:
            width(context) * 0.061,

            fontWeight:
            FontWeight.w500,

            height: 1.3,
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
          'سجّل دخولك لمتابعة بطولاتك، أو أنشئ حسابًا جديدًا من البداية.',
          textAlign: TextAlign.right,
          style: AppTextStyles.body.copyWith(
            color:
            AppColors.textMuted,

            fontSize:
            width(context) * 0.029,

            height: 1.6,
          ),
        ),
      ],
    );
  }
}