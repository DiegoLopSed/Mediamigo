import 'package:flutter/material.dart';

import '../../../core/theme/colors.dart';

class AccessibleSnackBar {
  AccessibleSnackBar._();

  static void show(
    BuildContext context, {
    required String message,
    bool isError = false,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        backgroundColor: isError ? AppColors.alert : AppColors.textPrimary,
        duration: const Duration(seconds: 4),
        action: actionLabel != null
            ? SnackBarAction(
                label: actionLabel,
                textColor: Colors.white,
                onPressed: onAction ?? () {},
              )
            : null,
      ),
    );
  }

  static void success(BuildContext context, String message) =>
      show(context, message: message);

  static void error(BuildContext context, String message) =>
      show(context, message: message, isError: true);
}
