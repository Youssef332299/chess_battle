import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import 'package:chess_battle/core/assets/lottie.dart';
import 'package:chess_battle/core/screen size/screen_size.dart';
import 'package:chess_battle/core/theme/app_colors.dart';
import 'package:chess_battle/core/theme/app_shapes.dart';
import 'package:chess_battle/core/theme/app_shadows.dart';
import 'package:chess_battle/core/theme/app_text_styles.dart';

class AppLoadingButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final bool showIcon;
  final double? buttonHeight;

  const AppLoadingButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.showIcon = true,
    this.buttonHeight,
  });

  @override
  State<AppLoadingButton>
  createState() =>
      _AppLoadingButtonState();
}

class _AppLoadingButtonState
    extends State<AppLoadingButton>
    with SingleTickerProviderStateMixin {
  late AnimationController
  _scaleController;

  @override
  void initState() {
    super.initState();

    _scaleController =
        AnimationController(
          vsync: this,
          duration:
          const Duration(
            milliseconds: 100,
          ),
          lowerBound: 0.96,
          upperBound: 1.0,
          value: 1.0,
        );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  void _onTapDown(
      TapDownDetails details) {
    if (widget.isLoading ||
        widget.onPressed == null) {
      return;
    }

    _scaleController.reverse();
  }

  void _onTapUp(
      TapUpDetails details) {
    if (widget.isLoading ||
        widget.onPressed == null) {
      return;
    }

    _scaleController.forward();
  }

  void _onTapCancel() {
    _scaleController.forward();
  }

  @override
  Widget build(BuildContext context) {
    final double buttonHeight =
        widget.buttonHeight ??
            height(context) * 0.062;

    final bool disabled =
        widget.isLoading ||
            widget.onPressed == null;

    return ScaleTransition(
      scale: _scaleController,
      child: GestureDetector(
        onTapDown:
        disabled
            ? null
            : _onTapDown,
        onTapUp:
        disabled
            ? null
            : _onTapUp,
        onTapCancel:
        disabled
            ? null
            : _onTapCancel,
        onTap:
        disabled
            ? null
            : widget.onPressed,
        child: Container(
          width: double.infinity,
          height: buttonHeight,
          decoration:
          BoxDecoration(
            borderRadius:
            BorderRadius.circular(
              AppShapes.buttonRadius,
            ),
            gradient:
            LinearGradient(
              begin:
              Alignment.centerLeft,
              end:
              Alignment.centerRight,
              colors: [
                AppColors.primaryDark,
                AppColors.primary,
                AppColors.primaryLight,
              ],
            ),
            boxShadow:
            disabled
                ? null
                : AppShadows.buttonGlow,
          ),
          child: Center(
            child: AnimatedSwitcher(
              duration:
              const Duration(
                milliseconds: 200,
              ),
              child: widget.isLoading
                  ? SizedBox(
                key:
                const ValueKey(
                  'loading',
                ),
                width:
                height(context) *
                    0.04,
                height:
                height(context) *
                    0.04,
                child:
                Lottie.asset(
                  loadingNight,
                  fit:
                  BoxFit.contain,
                ),
              )
                  : Row(
                key:
                const ValueKey(
                  'content',
                ),
                mainAxisSize:
                MainAxisSize.min,
                children: [
                  Text(
                    widget.text,
                    style:
                    AppTextStyles
                        .button,
                  ),

                  if (widget.showIcon &&
                      widget.icon !=
                          null) ...[
                    SizedBox(
                      width:
                      width(context) *
                          0.02,
                    ),
                    Icon(
                      widget.icon,
                      color:
                      Colors.white,
                      size:
                      height(context) *
                          0.022,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}