import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_shapes.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/screen size/screen_size.dart';

class StartOptionCard extends StatefulWidget {
  final IconData icon;

  final String title;

  final String subtitle;

  final bool isSelected;

  final VoidCallback onTap;

  const StartOptionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<StartOptionCard> createState() =>
      _StartOptionCardState();
}

class _StartOptionCardState
    extends State<StartOptionCard> {

  bool _isHovered = false;

  bool _isPressed = false;

  // ============================================================
  // Scale
  // ============================================================

  double get _scale {
    if (_isPressed) {
      return 0.97;
    }

    if (_isHovered) {
      return 1.015;
    }

    return 1.0;
  }

  // ============================================================
  // Border Color
  // ============================================================

  Color get _borderColor {
    if (_isPressed) {
      return AppColors.primaryLight;
    }

    if (_isHovered) {
      return AppColors.borderLight;
    }

    if (widget.isSelected) {
      return AppColors.borderFocused;
    }

    return AppColors.border;
  }

  // ============================================================
  // Background
  // ============================================================

  Color get _backgroundColor {
    if (_isPressed) {
      return AppColors.primaryDeep;
    }

    if (_isHovered) {
      return AppColors.surfacePurple;
    }

    if (widget.isSelected) {
      return AppColors.surfacePurpleDark;
    }

    return AppColors.surfaceDark;
  }

  // ============================================================
  // Build
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return MouseRegion(

      // ========================================================
      // Hover
      // ========================================================

      onEnter: (_) {
        setState(() {
          _isHovered = true;
        });
      },

      onExit: (_) {
        setState(() {
          _isHovered = false;
        });
      },

      child: GestureDetector(

        // ======================================================
        // Press Start
        // ======================================================

        onTapDown: (_) {
          setState(() {
            _isPressed = true;
          });
        },

        // ======================================================
        // Press End
        // ======================================================

        onTapUp: (_) {
          setState(() {
            _isPressed = false;
          });
        },

        // ======================================================
        // Cancel
        // ======================================================

        onTapCancel: () {
          setState(() {
            _isPressed = false;
          });
        },

        // ======================================================
        // Navigate
        // ======================================================

        onTap: widget.onTap,

        // ======================================================
        // Animation
        // ======================================================

        child: AnimatedScale(
          scale: _scale,

          duration:
          const Duration(
            milliseconds: 140,
          ),

          curve:
          Curves.easeOut,

          child: AnimatedContainer(
            duration:
            const Duration(
              milliseconds: 180,
            ),

            curve:
            Curves.easeOut,

            height:
            height(context) * 0.078,

            decoration:
            BoxDecoration(
              color:
              _backgroundColor,

              borderRadius:
              BorderRadius.circular(
                AppShapes.cardRadius,
              ),

              border:
              Border.all(
                color:
                _borderColor,

                width:
                _isHovered ||
                    _isPressed
                    ? 1.2
                    : 1,
              ),

              boxShadow:
              _isHovered
                  ? AppShadows.purpleGlow
                  : null,
            ),

            child: Padding(
              padding:
              EdgeInsets.symmetric(
                horizontal:
                width(context) * 0.035,
              ),

              child: Row(
                children: [

                  // ==================================================
                  // Left Arrow
                  // ==================================================

                  _buildArrow(context),

                  SizedBox(
                    width:
                    width(context) * 0.025,
                  ),

                  // ==================================================
                  // Text
                  // ==================================================

                  Expanded(
                    child:
                    _buildTexts(context),
                  ),

                  SizedBox(
                    width:
                    width(context) * 0.035,
                  ),

                  // ==================================================
                  // Icon
                  // ==================================================

                  _buildIcon(context),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // Arrow
  // ============================================================

  Widget _buildArrow(
      BuildContext context,
      ) {
    return AnimatedPadding(
      duration:
      const Duration(
        milliseconds: 180,
      ),

      padding:
      EdgeInsets.only(
        left: _isHovered
            ? width(context) * 0.008
            : 0,
      ),

      child: Icon(
        Icons.chevron_left_rounded,

        color:
        _isHovered ||
            _isPressed
            ? AppColors.primaryLight
            : AppColors.textSecondary,

        size:
        width(context) * 0.06,
      ),
    );
  }

  // ============================================================
  // Texts
  // ============================================================

  Widget _buildTexts(
      BuildContext context,
      ) {
    return Column(
      mainAxisAlignment:
      MainAxisAlignment.center,

      crossAxisAlignment:
      CrossAxisAlignment.end,

      children: [

        // ======================================================
        // Title
        // ======================================================

        Text(
          widget.title,

          textAlign:
          TextAlign.right,

          maxLines: 1,

          overflow:
          TextOverflow.ellipsis,

          style:
          AppTextStyles.bodyMedium.copyWith(
            color:
            AppColors.textPrimary,

            fontSize:
            width(context) * 0.035,

            fontWeight:
            FontWeight.w500,
          ),
        ),

        SizedBox(
          height:
          height(context) * 0.004,
        ),

        // ======================================================
        // Subtitle
        // ======================================================

        AnimatedDefaultTextStyle(
          duration:
          const Duration(
            milliseconds: 180,
          ),

          style:
          AppTextStyles.caption.copyWith(
            color:
            _isHovered
                ? AppColors.textSecondary
                : AppColors.textMuted,

            fontSize:
            width(context) * 0.022,
          ),

          child: Text(
            widget.subtitle,

            textAlign:
            TextAlign.right,

            maxLines: 1,

            overflow:
            TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // Icon
  // ============================================================

  Widget _buildIcon(
      BuildContext context,
      ) {
    return AnimatedContainer(
      duration:
      const Duration(
        milliseconds: 180,
      ),

      width:
      width(context) * 0.085,

      height:
      width(context) * 0.085,

      decoration:
      BoxDecoration(
        color:
        _isHovered ||
            _isPressed
            ? AppColors.primaryDeep
            : AppColors.primaryDeep,

        borderRadius:
        BorderRadius.circular(
          AppShapes.iconRadius,
        ),
      ),

      child: AnimatedScale(
        scale:
        _isHovered
            ? 1.08
            : 1.0,

        duration:
        const Duration(
          milliseconds: 180,
        ),

        child: Icon(
          widget.icon,

          color:
          _isHovered ||
              _isPressed
              ? AppColors.primaryLighter
              : AppColors.primaryLight,

          size:
          width(context) * 0.05,
        ),
      ),
    );
  }
}