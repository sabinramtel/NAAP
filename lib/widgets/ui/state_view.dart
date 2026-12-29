import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_strings.dart';

/// US-060: one look for every empty, error and offline state: a large
/// outlined icon in a soft circle, a bold title, a short grey line and an
/// optional button. Using it everywhere means a shopper learns it once.
class StateView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Error states tint the circle with the error colour.
  final bool isError;

  const StateView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.isError = false,
  });

  /// Something failed to load. [onRetry] shows a Try again button.
  factory StateView.error({Key? key, VoidCallback? onRetry}) => StateView(
        key: key,
        icon: Icons.error_outline,
        title: AppStrings.errorTitle,
        message: AppStrings.errorBody,
        actionLabel: onRetry == null ? null : AppStrings.tryAgain,
        onAction: onRetry,
        isError: true,
      );

  /// No internet. [onRetry] shows a Try again button.
  factory StateView.offline({Key? key, VoidCallback? onRetry}) => StateView(
        key: key,
        icon: Icons.wifi_off_outlined,
        title: AppStrings.offlineTitle,
        message: AppStrings.offlineBody,
        actionLabel: onRetry == null ? null : AppStrings.tryAgain,
        onAction: onRetry,
      );

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final tint = isError ? AppColors.error : AppColors.blue;
    return Semantics(
      // Read out as soon as it appears, so a screen reader user knows the
      // list is empty or failed without hunting for it.
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl, vertical: AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(shape: BoxShape.circle, color: tint.withValues(alpha: 0.12)),
              child: Icon(icon, size: 44, color: tint),
            ),
            AppSpacing.gapMd,
            Text(title, textAlign: TextAlign.center, style: type.titleLarge),
            if (message != null) ...[
              AppSpacing.gapXs,
              Text(message!,
                  textAlign: TextAlign.center, style: type.bodyMedium?.copyWith(color: AppColors.textSecondary)),
            ],
            if (actionLabel != null && onAction != null) ...[
              AppSpacing.gapLg,
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
