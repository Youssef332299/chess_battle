import 'package:flutter/material.dart';

import '../../../../../../core/screen size/screen_size.dart';
import '../../../../../../core/theme/app_colors.dart';
import '../../../../../../core/theme/app_text_styles.dart';

class LoginBackButton
    extends StatefulWidget {

  final bool enabled;

  final VoidCallback onTap;

  const LoginBackButton({
    super.key,
    required this.enabled,
    required this.onTap,
  });

  @override
  State<LoginBackButton>
  createState() =>
      _LoginBackButtonState();
}

class _LoginBackButtonState
    extends State<LoginBackButton> {

  bool hovered = false;

  @override
  Widget build(
      BuildContext context,
      ) {

    return MouseRegion(
      cursor:
      widget.enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,

      onEnter: (_) {
        if (!widget.enabled) return;

        setState(() {
          hovered = true;
        });
      },

      onExit: (_) {
        if (!mounted) return;

        setState(() {
          hovered = false;
        });
      },

      child: GestureDetector(
        onTap:
        widget.enabled
            ? widget.onTap
            : null,

        child:
        AnimatedContainer(
          duration:
          const Duration(
            milliseconds: 180,
          ),

          transform:
          Matrix4.translationValues(
            hovered ? -3 : 0,
            0,
            0,
          ),

          child: Row(
            mainAxisAlignment:
            MainAxisAlignment.start,

            children: [

              AnimatedDefaultTextStyle(
                duration:
                const Duration(
                  milliseconds: 180,
                ),

                style:
                AppTextStyles.caption.copyWith(
                  color:
                  hovered
                      ? AppColors.primaryLight
                      : AppColors.textSecondary,

                  fontSize:
                  width(context) * 0.022,
                ),

                child:
                const Text(
                  'رجوع',
                ),
              ),

              SizedBox(
                width:
                width(context) * 0.012,
              ),

              AnimatedPadding(
                duration:
                const Duration(
                  milliseconds: 180,
                ),

                padding:
                EdgeInsets.only(
                  left: hovered
                      ? width(context) * 0.008
                      : 0,
                ),

                child: Icon(
                  Icons
                      .chevron_left_rounded,

                  color:
                  hovered
                      ? AppColors.primaryLight
                      : AppColors.textSecondary,

                  size:
                  width(context) * 0.045,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}