import 'package:flutter/material.dart';

import '../../../../../../core/screen size/screen_size.dart';
import '../../../../../../core/theme/app_colors.dart';
import '../../../../../../core/theme/app_shadows.dart';
import '../../../../../../core/theme/app_shapes.dart';
import '../../../../../../core/theme/app_text_styles.dart';

class LoginButton extends StatelessWidget {
  final bool isLoading;

  final Animation<double> animation;

  final VoidCallback onTap;

  final VoidCallback onTapDown;

  final VoidCallback onTapUp;

  final VoidCallback onTapCancel;

  const LoginButton({
    super.key,
    required this.isLoading,
    required this.animation,
    required this.onTap,
    required this.onTapDown,
    required this.onTapUp,
    required this.onTapCancel,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: isLoading ? SystemMouseCursors.basic : SystemMouseCursors.click,

      child: GestureDetector(
        onTapDown: (_) => onTapDown(),

        onTapUp: (_) => onTapUp(),

        onTapCancel: onTapCancel,

        onTap: isLoading ? null : onTap,

        child: AnimatedBuilder(
          animation: animation,

          builder: (context, child) {
            return Transform.scale(
              scale: animation.value,

              child: Container(
                width: double.infinity,

                height: height(context) * 0.061,

                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.centerRight,

                    end: Alignment.centerLeft,

                    colors: [Color(0xFF7541D5), Color(0xFF9657F4)],
                  ),

                  borderRadius: BorderRadius.circular(AppShapes.buttonRadius),

                  boxShadow: AppShadows.buttonGlow,
                ),

                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,

                    children: [
                      Text(
                        'دخول إلى حسابي',

                        style: AppTextStyles.button.copyWith(
                          fontSize: width(context) * 0.026,
                        ),
                      ),

                      SizedBox(width: width(context) * 0.025),

                      Icon(
                        Icons.chevron_left_rounded,

                        color: AppColors.white,

                        size: width(context) * 0.055,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
