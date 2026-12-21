import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

enum ToastType { info, success, error, warning }

abstract final class AppToast {
  static void show(
    BuildContext context,
    String message, {
    ToastType type = ToastType.info,
  }) {
    final (Color accent, IconData icon) = switch (type) {
      ToastType.success => (
          const Color(0xFF22C55E),
          Icons.check_circle_rounded,
        ),
      ToastType.error => (
          const Color(0xFFEF4444),
          Icons.error_rounded,
        ),
      ToastType.warning => (
          const Color(0xFFF59E0B),
          Icons.warning_amber_rounded,
        ),
      ToastType.info => (
          const Color(0xFF60A5FA),
          Icons.info_rounded,
        ),
    };

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.ink,
          elevation: 6,
          duration: const Duration(seconds: 2),
          margin: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          content: Row(
            children: <Widget>[
              Icon(icon, color: accent, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }
}
