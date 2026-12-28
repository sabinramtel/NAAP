import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_radius.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_strings.dart';
import '../../models/body_landmarks.dart';
import '../../models/measurements.dart';
import '../../services/auth_service.dart';
import '../../services/pose_service.dart';
import '../../services/scan_history_store.dart';
import '../../utils/measurement_estimator.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/ui/success_check.dart';
import 'scan_camera_screen.dart';
import 'scan_result_screen.dart';

enum ScanStep { landmarks, measuring, avatar }

/// US-035: shows each processing step with a tick when it finishes, and what
/// went wrong with a Try again button if it fails.
/// US-028: runs the measuring and saves the result within 60 seconds; the
/// photos are deleted afterwards so none are kept.
class ScanProcessingScreen extends StatefulWidget {
  final File front;
  final File side;
  final int heightCm;

  const ScanProcessingScreen({super.key, required this.front, required this.side, required this.heightCm});

  @override
  State<ScanProcessingScreen> createState() => _ScanProcessingScreenState();
}

class _ScanProcessingScreenState extends State<ScanProcessingScreen> {
  static const limit = Duration(seconds: 60);

  ScanStep step = ScanStep.landmarks;
  final done = <ScanStep>{};
  String? error;
  bool noBody = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    setState(() {
      step = ScanStep.landmarks;
      done.clear();
      error = null;
      noBody = false;
    });
    try {
      final result = await _process().timeout(limit);
      await _deletePhotos();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => ScanResultScreen(measurements: result)));
    } on TimeoutException {
      if (mounted) setState(() => error = AppStrings.scanTooSlow);
    } on _NoBodyFound {
      if (mounted) {
        setState(() {
          noBody = true;
          error = AppStrings.scanNoBody;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  Future<Measurements> _process() async {
    // 1. Body points in both photos.
    BodyLandmarks? front;
    BodyLandmarks? side;
    var detectorWorks = true;
    try {
      front = await PoseService.instance.fromPhoto(widget.front.path);
      side = await PoseService.instance.fromPhoto(widget.side.path);
    } on Exception {
      // No pose detector on this device (for example an emulator without
      // Google Play services): carry on with height-based demo values.
      detectorWorks = false;
    }
    if (detectorWorks && front == null) throw _NoBodyFound();
    _finish(ScanStep.landmarks, ScanStep.measuring);

    // 2. Measurements. Demo values (isSample) when the front photo lacks points.
    final m = MeasurementEstimator.estimate(front: front, side: side, heightCm: widget.heightCm);
    _finish(ScanStep.measuring, ScanStep.avatar);

    // 3. Save as current and in history (US-036). The 3D avatar itself is Sprint 5.
    await ScanHistoryStore.instance.save(AuthService.instance.currentUser?.email ?? '', m);
    await Future.delayed(const Duration(milliseconds: 400));
    _finish(ScanStep.avatar, ScanStep.avatar);
    return m;
  }

  void _finish(ScanStep finished, ScanStep next) {
    if (!mounted) return;
    setState(() {
      done.add(finished);
      step = next;
    });
  }

  Future<void> _deletePhotos() async {
    for (final f in [widget.front, widget.side]) {
      try {
        if (await f.exists()) await f.delete();
      } on FileSystemException {
        // Already gone.
      }
    }
  }

  Future<void> _retake() async {
    await _deletePhotos();
    if (!mounted) return;
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => ScanCameraScreen(heightCm: widget.heightCm)));
  }

  String _label(ScanStep s) => switch (s) {
        ScanStep.landmarks => AppStrings.stepLandmarks,
        ScanStep.measuring => AppStrings.stepMeasuring,
        ScanStep.avatar => AppStrings.stepAvatar,
      };

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(AppStrings.bodyScan), automaticallyImplyLeading: error != null),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.md, AppSpacing.xl, AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(error == null ? AppStrings.processingTitle : AppStrings.scanFailed, style: type.headlineSmall),
              AppSpacing.gapXl,
              for (final s in ScanStep.values)
                Semantics(
                  liveRegion: s == step,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    // US-060: each finished step draws its own tick.
                    leading: done.contains(s)
                        ? SuccessCheck(size: 28, semanticLabel: AppStrings.done)
                        : s == step && error == null
                            ? const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3))
                            : Icon(Icons.radio_button_unchecked, color: AppColors.border, size: 28),
                    title: Text(_label(s),
                        style: type.titleMedium?.copyWith(
                          fontWeight: s == step ? FontWeight.w700 : FontWeight.w500,
                          color: done.contains(s) || s == step ? AppColors.textPrimary : AppColors.textSecondary,
                        )),
                  ),
                ),
              if (error != null) ...[
                AppSpacing.gapMd,
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: AppRadius.mdAll,
                  ),
                  child: Text(error!, style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w600)),
                ),
                const Spacer(),
                if (noBody)
                  PrimaryButton(label: AppStrings.retakePhotos, onPressed: _retake)
                else
                  PrimaryButton(label: AppStrings.tryAgain, onPressed: _run),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NoBodyFound implements Exception {}
