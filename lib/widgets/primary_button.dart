import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';

/// Full-width button. Shows a spinner and ignores taps while [loading] is true,
/// so a slow network can't create two accounts from a double tap.
///
/// US-060: the shape, colours and text come from the theme (a filled pill for
/// the main action, an outlined pill for the second), so every screen matches.
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool outlined;

  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.outlined = false,
  });

  static const double height = 52;

  @override
  Widget build(BuildContext context) {
    final child = loading
        ? SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
                strokeWidth: 2.5, color: outlined ? AppColors.blue : AppColors.onBlue),
          )
        : Text(label, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis);
    final onTap = loading ? null : onPressed;
    // At least [height] tall, and taller when big text needs it.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: height, minWidth: double.infinity),
      child: outlined
          ? OutlinedButton(
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(AppSpacing.sm)),
              onPressed: onTap,
              child: child,
            )
          : FilledButton(
              style: FilledButton.styleFrom(
                disabledBackgroundColor: AppColors.blue.withValues(alpha: 0.45),
                disabledForegroundColor: AppColors.onBlue,
                padding: const EdgeInsets.all(AppSpacing.sm),
              ),
              onPressed: onTap,
              child: child,
            ),
    );
  }
}
