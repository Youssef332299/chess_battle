import 'package:flutter/material.dart';

import '../../../../../../core/screen size/screen_size.dart';
import '../../../../../../core/theme/app_colors.dart';
import '../../../../../../core/theme/app_shapes.dart';
import '../../../../../../core/theme/app_shadows.dart';
import '../../../../../../core/theme/app_text_styles.dart';

enum LoginFieldType {
  username,
  password,
}

class LoginTextField extends StatefulWidget {

  final String label;

  final String hint;

  final TextEditingController controller;

  final FocusNode focusNode;

  final LoginFieldType type;

  final bool focused;

  final bool enabled;

  final bool obscureText;

  final VoidCallback? onTogglePassword;

  final ValueChanged<String>? onChanged;

  final ValueChanged<String>? onSubmitted;

  const LoginTextField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    required this.focusNode,
    required this.type,
    required this.focused,
    required this.enabled,
    this.obscureText = false,
    this.onTogglePassword,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  State<LoginTextField> createState() =>
      _LoginTextFieldState();
}

class _LoginTextFieldState
    extends State<LoginTextField> {

  bool hovered = false;

  bool get active =>
      widget.focused || hovered;

  @override
  Widget build(
      BuildContext context,
      ) {

    return Column(
      crossAxisAlignment:
      CrossAxisAlignment.stretch,

      children: [

        // ========================================================
        // Label
        // ========================================================

        AnimatedDefaultTextStyle(
          duration:
          const Duration(
            milliseconds: 200,
          ),

          style:
          AppTextStyles.label.copyWith(
            color:
            widget.focused
                ? AppColors.primaryLight
                : AppColors.textSecondary,

            fontWeight:
            widget.focused
                ? FontWeight.w600
                : FontWeight.w400,

            fontSize:
            width(context) * 0.023,
          ),

          child:
          Text(
            widget.label,

            textAlign:
            TextAlign.right,
          ),
        ),

        SizedBox(
          height:
          height(context) * 0.009,
        ),

        // ========================================================
        // Field
        // ========================================================

        MouseRegion(
          onEnter: (_) {
            setState(() {
              hovered = true;
            });
          },

          onExit: (_) {
            setState(() {
              hovered = false;
            });
          },

          child: AnimatedContainer(
            duration:
            const Duration(
              milliseconds: 220,
            ),

            curve:
            Curves.easeOut,

            height:
            height(context) * 0.052,

            decoration:
            BoxDecoration(
              color:
              active
                  ? const Color(
                0xFF14151D,
              )
                  : AppColors.surfaceDark,

              borderRadius:
              BorderRadius.circular(
                AppShapes.inputRadius,
              ),

              border:
              Border.all(
                color:
                widget.focused
                    ? AppColors.borderFocused
                    : hovered
                    ? AppColors.borderLight
                    : AppColors.border,

                width:
                widget.focused
                    ? 1.4
                    : 1,
              ),

              boxShadow:
              widget.focused
                  ? AppShadows.purpleGlow
                  : null,
            ),

            transform:
            Matrix4.identity()
              ..scale(
                hovered
                    ? 1.008
                    : 1.0,
              ),

            child:
            TextField(
              controller:
              widget.controller,

              focusNode:
              widget.focusNode,

              enabled:
              widget.enabled,

              obscureText:
              widget.obscureText,

              textDirection:
              TextDirection.rtl,

              style:
              AppTextStyles.bodyMedium.copyWith(
                color:
                widget.focused
                    ? AppColors.textPrimary
                    : const Color(
                  0xFFB8BAC2,
                ),

                fontSize:
                width(context) * 0.025,

                fontWeight:
                FontWeight.w500,
              ),

              cursorColor:
              AppColors.primaryLight,

              onChanged:
              widget.onChanged,

              onSubmitted:
              widget.onSubmitted,

              decoration:
              InputDecoration(
                hintText:
                widget.hint,

                hintStyle:
                AppTextStyles.small.copyWith(
                  color:
                  AppColors.textMuted,

                  fontSize:
                  width(context) * 0.023,
                ),

                border:
                InputBorder.none,

                contentPadding:
                EdgeInsets.symmetric(
                  horizontal:
                  width(context) * 0.035,

                  vertical:
                  height(context) * 0.018,
                ),

                suffixIcon:
                _buildIcon(context),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Field Icon
  // ============================================================

  Widget _buildIcon(
      BuildContext context,
      ) {

    final bool isPassword =
        widget.type ==
            LoginFieldType.password;

    final IconData icon =
    isPassword
        ? (widget.obscureText
        ? Icons.lock_outline_rounded
        : Icons.visibility_outlined)
        : Icons.person_outline_rounded;

    return GestureDetector(
      onTap:
      isPassword
          ? widget.onTogglePassword
          : null,

      child:
      AnimatedContainer(
        duration:
        const Duration(
          milliseconds: 200,
        ),

        margin:
        EdgeInsets.all(
          width(context) * 0.015,
        ),

        width:
        width(context) * 0.075,

        height:
        width(context) * 0.075,

        decoration:
        BoxDecoration(
          color:
          widget.focused
              ? AppColors.primaryDeep
              : AppColors.transparent,

          borderRadius:
          BorderRadius.circular(
            AppShapes.iconRadius,
          ),
        ),

        child:
        AnimatedSwitcher(
          duration:
          const Duration(
            milliseconds: 180,
          ),

          child:
          Icon(
            icon,

            key:
            ValueKey(icon),

            color:
            widget.focused
                ? AppColors.primaryLight
                : const Color(
              0xFF6B6E79,
            ),

            size:
            width(context) * 0.05,
          ),
        ),
      ),
    );
  }
}