import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_radius.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_strings.dart';
import '../../data/brands.dart';
import '../../data/style_options.dart';

/// US-018: "Your style", the chosen styles (US-014) and brands (US-015) as
/// soft chips, like Spotify's taste chips. The last chip opens the styles.
class StyleDna extends StatelessWidget {
  final List<String> styles;
  final List<String> brands;
  final VoidCallback onEdit;

  const StyleDna({super.key, required this.styles, required this.brands, required this.onEdit});

  /// Brand id to name, built once: O(brands) space, then O(1) per chip.
  static final Map<String, String> _brandNames = {for (final b in Brands.all) b.id: b.name};

  @override
  Widget build(BuildContext context) {
    final empty = styles.isEmpty && brands.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppStrings.yourStyle, style: Theme.of(context).textTheme.titleMedium),
        AppSpacing.gapXxs,
        // O(styles + brands), a couple of dozen at most.
        Wrap(
          spacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final id in styles) _TasteChip(label: StyleOptions.labelFor(id), color: AppColors.blueSoft),
            for (final id in brands)
              _TasteChip(label: _brandNames[id] ?? id, color: AppColors.tape.withValues(alpha: 0.18)),
            ActionChip(
              onPressed: onEdit,
              materialTapTargetSize: MaterialTapTargetSize.padded, // 48 px to tap
              avatar: Icon(empty ? Icons.add : Icons.edit_outlined, size: 16, color: AppColors.blue),
              label: Text(empty ? AppStrings.pickYourStyles : AppStrings.editValue),
            ),
          ],
        ),
      ],
    );
  }
}

class _TasteChip extends StatelessWidget {
  final String label;
  final Color color;

  const _TasteChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 7),
      decoration: BoxDecoration(color: color, borderRadius: AppRadius.pill),
      child: Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppColors.navy)),
    );
  }
}
