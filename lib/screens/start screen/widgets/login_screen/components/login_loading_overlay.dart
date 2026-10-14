import 'package:chess_battle/core/assets/lottie.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../../../../../core/screen size/screen_size.dart';
import '../../../../../../core/theme/app_colors.dart';
import '../../../../../../core/theme/app_text_styles.dart';

class LoginLoadingOverlay
    extends StatefulWidget {

  final String message;
  final String subtitle;

  const LoginLoadingOverlay({
    super.key,
    this.message = 'جاري تسجيل الدخول...',
    this.subtitle = 'يرجى الانتظار',
  });

  @override
  State<LoginLoadingOverlay>
  createState() =>
      _LoginLoadingOverlayState();
}

class _LoginLoadingOverlayState
    extends State<LoginLoadingOverlay> {

  @override
  Widget build(
      BuildContext context,
      ) {

    return Positioned.fill(
      child:
      AbsorbPointer(
        absorbing:
        true,

        child:
        TweenAnimationBuilder<double>(
          tween:
          Tween<double>(
            begin: 0,
            end: 1,
          ),

          duration:
          const Duration(
            milliseconds: 250,
          ),

          curve:
          Curves.easeOut,

          builder:
              (
              context,
              opacity,
              child,
              ) {

            return Opacity(
              opacity:
              opacity,

              child:
              Container(
                color:
                AppColors.black
                    .withOpacity(
                  0.72,
                ),

                child:
                Center(
                  child:
                  TweenAnimationBuilder<double>(
                    tween:
                    Tween<double>(
                      begin: 0.75,
                      end: 1,
                    ),

                    duration:
                    const Duration(
                      milliseconds: 350,
                    ),

                    curve:
                    Curves.easeOutBack,

                    builder:
                        (
                        context,
                        scale,
                        child,
                        ) {

                      return Transform.scale(
                        scale:
                        scale,

                        child:
                        child,
                      );
                    },

                    child:
                    Column(
                      mainAxisSize:
                      MainAxisSize.min,

                      children: [

                        // ==================================================
                        // Lottie
                        // ==================================================

                        SizedBox(
                          width:
                          width(context) *
                              0.42,

                          height:
                          width(context) *
                              0.42,

                          child:
                          Lottie.asset(
                            loadingNight,

                            fit:
                            BoxFit.contain,

                            repeat:
                            true,

                            animate:
                            true,
                          ),
                        ),

                        SizedBox(
                          height:
                          height(context) *
                              0.012,
                        ),

                        // ==================================================
                        // Main Text
                        // ==================================================

                        Text(
                          widget.message,

                          style:
                          AppTextStyles.bodyMedium.copyWith(
                            color:
                            AppColors.textPrimary,

                            fontSize:
                            width(context) *
                                0.032,

                            fontWeight:
                            FontWeight.w500,
                          ),
                        ),

                        SizedBox(
                          height:
                          height(context) *
                              0.008,
                        ),

                        // ==================================================
                        // Secondary Text
                        // ==================================================

                        Text(
                          widget.subtitle,

                          style:
                          AppTextStyles.caption.copyWith(
                            color:
                            AppColors.white
                                .withOpacity(
                              0.55,
                            ),

                            fontSize:
                            width(context) *
                                0.023,
                          ),
                        ),
                      ],
                    ),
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