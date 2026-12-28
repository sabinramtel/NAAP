import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';

/// "Continue with Google" button, same idea as SocialMediaCard in the class project.
///
/// US-060: the theme's outlined pill, at least 52 px tall and taller when big
/// text needs it, with the label wrapping to a second line instead of running
/// off the button.
class SocialButton extends StatelessWidget {
  final String label;
  final String image;
  final VoidCallback onPressed;

  const SocialButton({super.key, required this.label, required this.image, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52, minWidth: double.infinity),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.card,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(image, width: 22, height: 22),
            AppSpacing.gapSm,
            Flexible(
              child: Text(label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}
