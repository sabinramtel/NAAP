import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_radius.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_strings.dart';
import '../../models/measurements.dart';
import '../../services/unit_store.dart';
import '../../utils/fit_labels.dart';
import '../../utils/length_units.dart';
import '../../utils/profile_helpers.dart';
import '../../utils/size_recommender.dart';
import '../ui/skeleton.dart';

/// US-018: the Fit ID, the card only NAAP can make: the measurements, the
/// fit and the usual sizes of whoever is being shopped for, like a card in
/// Apple Wallet. With no measurements it keeps its shape and offers a scan.
///
/// [sizes] comes ready made, worked out once per load, so building the card
/// is O(1). It has its own RepaintBoundary, so scrolling reuses its picture.
class FitIdCard extends StatelessWidget {
  final String name;
  final int? heightCm;
  final Measurements? measurements;
  final FitPreference fit;
  final List<UsualSize> sizes;
  final VoidCallback onOpen;
  final VoidCallback onScan;
  final VoidCallback onEnter;

  const FitIdCard({
    super.key,
    required this.name,
    required this.heightCm,
    required this.measurements,
    required this.fit,
    required this.sizes,
    required this.onOpen,
    required this.onScan,
    required this.onEnter,
  });

  /// The grey shape while the first load runs.
  static Widget skeleton() => Skeleton.box(height: 220, radius: 20);

  /// Softer white for labels. The card is dark in both modes.
  static final Color _muted = AppColors.onBrand.withValues(alpha: 0.78);

  @override
  Widget build(BuildContext context) {
    final m = measurements;
    return RepaintBoundary(
      child: Material(
        color: AppColors.brandNavy,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.brandNavy, Color.lerp(AppColors.brandNavy, AppColors.brandBlue, 0.4)!],
            ),
          ),
          child: InkWell(
            // Screen readers get one clear item inside instead.
            excludeFromSemantics: true,
            onTap: m == null ? null : onOpen,
            child: Stack(
              children: [
                const Positioned(left: 0, top: 0, bottom: 0, width: 5, child: ColoredBox(color: AppColors.tape)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg + 2, AppSpacing.md, AppSpacing.md, AppSpacing.xs),
                  child: m == null
                      ? _empty(context)
                      : ValueListenableBuilder<LengthUnit>(
                          valueListenable: UnitStore.instance.unit,
                          builder: (context, unit, _) => _filled(context, m, unit),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _title(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppStrings.fitId, style: type.labelMedium?.copyWith(color: AppColors.tape, letterSpacing: 0.6)),
        Text(name,
            maxLines: 1, overflow: TextOverflow.ellipsis, style: type.titleLarge?.copyWith(color: AppColors.onBrand)),
      ],
    );
  }

  static String _garment(Garment g) => switch (g) {
        Garment.top => AppStrings.tops,
        Garment.jeans => AppStrings.jeans,
        Garment.dress => AppStrings.dresses,
      };

  Widget _filled(BuildContext context, Measurements m, LengthUnit unit) {
    final type = Theme.of(context).textTheme;
    final height = heightCm;
    // At most four values: O(1).
    final values = [
      if (height != null) (AppStrings.height, LengthUnits.format(height.toDouble(), unit)),
      (AppStrings.chest, LengthUnits.format(m.chest, unit)),
      (AppStrings.waist, LengthUnits.format(m.waist, unit)),
      (AppStrings.hip, LengthUnits.format(m.hip, unit)),
    ];
    final fitText = AppStrings.fitLabel(fit.label);
    final spoken = [
      for (final (label, value) in values) '$label $value',
      fitText,
      if (sizes.isNotEmpty) AppStrings.usualSizes,
      for (final s in sizes)
        '${_garment(s.garment)} ${s.size}'
            '${s.tighterSize == null ? '' : ', ${AppStrings.betweenShort(s.tighterSize!, s.size)}'}',
    ].join('. ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          button: true,
          label: AppStrings.fitIdSemantics(name, spoken),
          onTap: onOpen,
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(flex: 2, child: _title(context)),
                  AppSpacing.gapXs,
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(fitText, style: type.labelMedium?.copyWith(color: AppColors.onBrand)),
                    ),
                  ),
                  Icon(Icons.chevron_right, color: _muted),
                ],
              ),
              AppSpacing.gapSm,
              _Values(values: values, muted: _muted),
              if (sizes.isNotEmpty) ...[
                AppSpacing.gapMd,
                Text(AppStrings.usualSizes, style: type.bodySmall?.copyWith(color: _muted)),
                AppSpacing.gapXs,
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [for (final s in sizes) _SizeChip(garment: _garment(s.garment), size: s)],
                ),
              ],
            ],
          ),
        ),
        AppSpacing.gapXxs,
        Row(
          children: [
            Expanded(
              child: Text(ProfileHelpers.measuredHow(m, DateTime.now()),
                  style: type.bodySmall?.copyWith(color: _muted)),
            ),
            TextButton(
              onPressed: onScan,
              style: TextButton.styleFrom(foregroundColor: AppColors.tape),
              child: Text(AppStrings.rescan),
            ),
          ],
        ),
      ],
    );
  }

  Widget _empty(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(context),
        AppSpacing.gapMd,
        Text(AppStrings.fitIdEmptyTitle, style: type.titleMedium?.copyWith(color: AppColors.onBrand)),
        AppSpacing.gapXxs,
        Text(AppStrings.fitIdEmptyBody, style: type.bodyMedium?.copyWith(color: _muted)),
        AppSpacing.gapMd,
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xxs,
          children: [
            FilledButton(
              onPressed: onScan,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.tape,
                foregroundColor: AppColors.brandNavy,
                minimumSize: const Size(64, AppSpacing.minTap),
              ),
              child: Text(AppStrings.scanMyBody),
            ),
            TextButton(
              onPressed: onEnter,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.onBrand,
                minimumSize: const Size(64, AppSpacing.minTap),
              ),
              child: Text(AppStrings.enterMeasurements),
            ),
          ],
        ),
        AppSpacing.gapXs,
      ],
    );
  }
}

/// The measurements side by side, or two in a row when the text is big.
class _Values extends StatelessWidget {
  final List<(String, String)> values;
  final Color muted;

  const _Values({required this.values, required this.muted});

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final columns = MediaQuery.textScalerOf(context).scale(10) > 13.5 ? 2 : 4;
    return LayoutBuilder(
      builder: (context, box) {
        const gap = AppSpacing.xs;
        // Rounded down, so four cells never add up to a hair over the width.
        final width = ((box.maxWidth - gap * (columns - 1)) / columns).floorToDouble();
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (label, value) in values)
              SizedBox(
                width: width,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: type.bodySmall?.copyWith(color: muted)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(value, maxLines: 1, style: type.titleSmall?.copyWith(color: AppColors.onBrand)),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SizeChip extends StatelessWidget {
  final String garment;
  final UsualSize size;

  const _SizeChip({required this.garment, required this.size});

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final tighter = size.tighterSize;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 6),
      decoration: BoxDecoration(color: AppColors.onBrand.withValues(alpha: 0.12), borderRadius: AppRadius.mdAll),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              text: '$garment ',
              children: [TextSpan(text: size.size, style: const TextStyle(fontWeight: FontWeight.w800))],
            ),
            style: type.labelLarge?.copyWith(color: AppColors.onBrand, fontWeight: FontWeight.w500),
          ),
          if (tighter != null)
            Text(AppStrings.betweenShort(tighter, size.size),
                style: type.labelSmall
                    ?.copyWith(color: AppColors.onBrand.withValues(alpha: 0.85), fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
