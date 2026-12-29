import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_strings.dart';
import '../../models/measurements.dart';
import '../../services/auth_service.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/ui/success_check.dart';
import 'scan_history_screen.dart';

/// The scan's results (US-028 AC3). Values not measured from the photos are
/// labelled "Demo data" (US-035 AC4).
/// US-060: a tick draws itself at the top so the scan clearly worked, values
/// use the theme type, and Done (the main action) is pinned at the bottom.
class ScanResultScreen extends StatelessWidget {
  final Measurements measurements;

  const ScanResultScreen({super.key, required this.measurements});

  @override
  Widget build(BuildContext context) {
    final m = measurements;
    final rows = <(String, double)>[
      (AppStrings.chest, m.chest),
      (AppStrings.waist, m.waist),
      (AppStrings.hip, m.hip),
      (AppStrings.shoulder, m.shoulder),
      (AppStrings.inseam, m.inseam),
      (AppStrings.sleeve, m.sleeve),
    ];
    final type = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.yourMeasurements), automaticallyImplyLeading: false),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.md),
                children: [
                  Center(child: SuccessCheck(semanticLabel: AppStrings.done)),
                  AppSpacing.gapMd,
                  if (m.isSample)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Chip(
                        label: Text(AppStrings.demoData, style: const TextStyle(fontWeight: FontWeight.w700)),
                        backgroundColor: AppColors.tape.withValues(alpha: 0.25),
                      ),
                    ),
                  Text(m.isSample ? AppStrings.scanDemoNote : AppStrings.scanEstimateNote,
                      style: type.bodyLarge?.copyWith(color: AppColors.textSecondary)),
                  AppSpacing.gapSm,
                  // Six fixed rows: O(1).
                  for (final (label, value) in rows)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(label, style: type.bodyLarge),
                      trailing: Text('${value.toStringAsFixed(1)} cm', style: type.titleMedium),
                    ),
                ],
              ),
            ),
            // The two choices stay at the bottom, the main one first.
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.md),
              child: Column(
                children: [
                  PrimaryButton(
                      label: AppStrings.done,
                      onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst)),
                  AppSpacing.gapSm,
                  PrimaryButton(
                    label: AppStrings.scanHistory,
                    outlined: true,
                    onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(
                      builder: (_) => ScanHistoryScreen(email: AuthService.instance.currentUser?.email ?? ''),
                    )),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
