import 'package:flutter/material.dart';

import '../../../../../core/app/app_loading_button.dart';

class RegisterButton extends StatelessWidget {
  final bool isLoading;
  final String text;
  final VoidCallback? onPressed;

  const RegisterButton({
    super.key,
    required this.isLoading,
    required this.onPressed, required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return AppLoadingButton(
      text: text,
      icon: Icons.chevron_left_rounded,
      isLoading: isLoading,
      onPressed: onPressed,
    );
  }
}