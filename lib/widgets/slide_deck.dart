import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_motion.dart';
import '../constants/app_spacing.dart';
import '../constants/app_strings.dart';
import 'page_dots.dart';
import 'primary_button.dart';
import 'ui/entrance.dart';

class Slide {
  final IconData icon;
  final String title;
  final String body;

  const Slide({required this.icon, required this.title, required this.body});
}

/// A swipe-through set of slides with Skip, page dots and a Next button that
/// becomes [doneLabel] on the last slide. Used by the welcome screens (US-009)
/// and the first-time Home guide (US-027), so both look and behave the same.
///
/// US-060: each slide's picture, title and text arrive with a short, calm
/// entrance (skipped when the phone asks for fewer animations), the picture
/// has the tape yellow accent ring, text uses the theme's type scale and
/// scrolls when it is too big for the screen, and the button stays pinned at
/// the bottom.
class SlideDeck extends StatefulWidget {
  final List<Slide> slides;
  final String doneLabel;
  final VoidCallback onDone;

  const SlideDeck({super.key, required this.slides, required this.doneLabel, required this.onDone});

  @override
  State<SlideDeck> createState() => _SlideDeckState();
}

class _SlideDeckState extends State<SlideDeck> {
  final PageController controller = PageController();
  int page = 0;

  void _next() {
    if (page == widget.slides.length - 1) {
      widget.onDone();
    } else if (AppMotion.reduced(context)) {
      controller.jumpToPage(page + 1);
    } else {
      controller.nextPage(duration: AppMotion.slow, curve: AppMotion.move);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = page == widget.slides.length - 1;
    final type = Theme.of(context).textTheme;
    return SafeArea(
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: widget.onDone, child: Text(AppStrings.skip)),
          ),
          Expanded(
            child: PageView.builder(
              controller: controller,
              itemCount: widget.slides.length,
              onPageChanged: (i) => setState(() => page = i),
              itemBuilder: (context, i) {
                final slide = widget.slides[i];
                // Scrolls when big text or a short phone leaves too little room.
                return LayoutBuilder(
                  builder: (context, box) => SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl - AppSpacing.xxs),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Entrance(
                              child: Container(
                                width: 180,
                                height: 180,
                                decoration: BoxDecoration(
                                  color: AppColors.blueSoft,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: AppColors.tape.withValues(alpha: 0.6), width: 3),
                                ),
                                child: Icon(slide.icon, size: 84, color: AppColors.blue),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxl + AppSpacing.md),
                          Entrance(
                            delay: AppMotion.fast,
                            child: Text(slide.title, style: type.headlineLarge),
                          ),
                          AppSpacing.gapSm,
                          Entrance(
                            delay: AppMotion.fast * 2,
                            child: Text(slide.body, style: type.bodyLarge?.copyWith(color: AppColors.textSecondary)),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          PageDots(count: widget.slides.length, current: page),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: PrimaryButton(label: last ? widget.doneLabel : AppStrings.next, onPressed: _next),
          ),
        ],
      ),
    );
  }
}
