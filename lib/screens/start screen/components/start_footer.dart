import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/screen size/screen_size.dart';

class StartFooter extends StatelessWidget {
  const StartFooter({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom:
        height(context) * 0.025,
      ),

      child: Text(
        'بالمتابعة أنت توافق على شروط الاستخدام وسياسة الخصوصية',

        textAlign:
        TextAlign.center,

        style:
        AppTextStyles.caption.copyWith(
          color:
          AppColors.textDisabled,

          fontSize:
          width(context) * 0.021,

          height: 1.5,
        ),
      ),
    );
  }
}