import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_strings.dart';
import '../../models/measurements.dart';
import '../../utils/device_checker.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/ui/state_view.dart';
import '../measurements_screen.dart';

/// Shown when [DeviceChecker] reports the phone cannot run a body scan (US-037).
///
/// Acceptance Criteria (US-037):
///  AC3  Unsupported device → clear message + option to enter measurements by hand.
///
/// [reason] is the specific incompatibility from [DeviceChecker.check].
/// [onEnterManually] navigates to [ManualMeasurementsScreen].
/// US-060: the shared state look, theme buttons with the main one pinned at
/// the bottom, and the screen's own labels in English and Nepali.
class DeviceUnsupportedScreen extends StatelessWidget {
  final DeviceUnsupportedReason reason;
  final String userEmail;

  const DeviceUnsupportedScreen({
    super.key,
    required this.reason,
    required this.userEmail,
  });

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.bodyScan)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // US-037 AC3: a clear message, in the shared state look.
                      StateView(icon: Icons.smartphone_outlined, title: reason.title, message: reason.message, isError: true),
                      if (reason == DeviceUnsupportedReason.androidVersionTooLow)
                        Text(AppStrings.scanUnsupportedHandEntry,
                            textAlign: TextAlign.center,
                            style: type.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                      if (reason == DeviceUnsupportedReason.cameraResolutionTooLow)
                        Center(
                          child: OutlinedButton.icon(
                            onPressed: () => SystemNavigator.pop(), // placeholder; replace with app_settings pkg
                            icon: const Icon(Icons.settings_outlined, size: 18),
                            label: Text(AppStrings.openPhoneSettings),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              AppSpacing.gapMd,
              // US-037 AC3: enter measurements by hand, the main action, pinned at the bottom.
              PrimaryButton(
                label: AppStrings.enterMeasurementsByHand,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => MeasurementsScreen(measurements: Measurements.sample(170))),
                ),
              ),
              AppSpacing.gapXs,
              TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(AppStrings.goBack)),
            ],
          ),
        ),
      ),
    );
  }
}
