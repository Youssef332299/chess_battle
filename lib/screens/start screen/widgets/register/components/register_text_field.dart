import 'package:flutter/material.dart';

import 'package:chess_battle/core/theme/app_colors.dart';
import 'package:chess_battle/core/theme/app_shapes.dart';
import 'package:chess_battle/core/theme/app_shadows.dart';
import 'package:chess_battle/core/theme/app_text_styles.dart';
import 'package:chess_battle/core/screen size/screen_size.dart';

class RegisterTextField
    extends StatefulWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final IconData icon;

  final bool obscureText;

  final TextInputType keyboardType;

  final TextInputAction textInputAction;

  final String? Function(String?)? validator;

  final ValueChanged<String>? onChanged;

  const RegisterTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    required this.icon,
    this.obscureText = false,
    this.keyboardType =
        TextInputType.text,
    this.textInputAction =
        TextInputAction.next,
    this.validator,
    this.onChanged,
  });

  @override
  State<RegisterTextField>
  createState() =>
      _RegisterTextFieldState();
}

class _RegisterTextFieldState
    extends State<RegisterTextField> {
  bool focused = false;
  bool visible = false;

  @override
  Widget build(BuildContext context) {
    final isPassword =
        widget.obscureText;

    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.end,
      children: [
        Text(
          widget.label,
          style:
          AppTextStyles.label.copyWith(
            color:
            AppColors.textSecondary,
          ),
        ),

        SizedBox(
          height: height(context) * 0.008,
        ),

        Focus(
          onFocusChange: (value) {
            setState(() {
              focused = value;
            });
          },
          child: AnimatedContainer(
            duration:
            const Duration(
              milliseconds: 180,
            ),
            height:
            height(context) * 0.062,

            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius:
              BorderRadius.circular(
                AppShapes.inputRadius,
              ),
              border: Border.all(
                color: focused
                    ? AppColors.primary
                    : AppColors.border,
                width:
                focused ? 1.2 : 1,
              ),
              boxShadow: focused
                  ? AppShadows.purpleGlow
                  : const [],
            ),

            child: TextFormField(
              controller:
              widget.controller,

              obscureText:
              isPassword && !visible,

              keyboardType:
              widget.keyboardType,

              textInputAction:
              widget.textInputAction,

              textAlign:
              TextAlign.right,

              style:
              AppTextStyles.body.copyWith(
                color:
                AppColors.textPrimary,
              ),

              validator:
              widget.validator,

              onChanged:
              widget.onChanged,

              decoration:
              InputDecoration(
                border:
                InputBorder.none,

                hintText:
                widget.hint,

                hintStyle:
                AppTextStyles.body
                    .copyWith(
                  color:
                  AppColors.textMuted,
                ),

                prefixIcon:
                isPassword
                    ? IconButton(
                  onPressed: () {
                    setState(() {
                      visible =
                      !visible;
                    });
                  },
                  icon: Icon(
                    visible
                        ? Icons
                        .visibility_off_outlined
                        : Icons
                        .visibility_outlined,
                    color:
                    AppColors.textMuted,
                    size:
                    width(context) *
                        0.052,
                  ),
                )
                    : Icon(
                  widget.icon,
                  color:
                  AppColors.textMuted,
                  size:
                  width(context) *
                      0.052,
                ),

                contentPadding:
                EdgeInsets.symmetric(
                  horizontal:
                  width(context) *
                      0.035,
                  vertical:
                  height(context) *
                      0.016,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}