import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_strings.dart';
import '../../services/try_on_service.dart';

/// US-081: a clear message when a try-on can't be made, and a way on.
/// "Try-on isn't available right now" with Try again (AC1), or a request to
/// check the connection when the phone is offline (AC2). Try again sends the
/// request again (AC3); after three failures the try-on screen shows the
/// size advice instead (AC4).
class TryOnErrorView extends StatelessWidget {
  final TryOnProblem problem;
  final VoidCallback onRetry;

  const TryOnErrorView({super.key, required this.problem, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final offline = problem == TryOnProblem.offline;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Semantics(
          liveRegion: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(offline ? Icons.wifi_off_rounded : Icons.cloud_off_rounded, size: 72, color: AppColors.blue),
              const SizedBox(height: 16),
              Text(
                offline ? AppStrings.tryOnOfflineTitle : AppStrings.tryOnUnavailable,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.navy),
              ),
              const SizedBox(height: 8),
              Text(
                offline ? AppStrings.tryOnOfflineBody : AppStrings.tryOnUnavailableBody,
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: Text(AppStrings.tryAgain)),
            ],
          ),
        ),
      ),
    );
  }
}