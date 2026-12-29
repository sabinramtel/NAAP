import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_radius.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_strings.dart';
import '../../models/post.dart';
import '../../utils/profile_helpers.dart';

/// The name of a board in the current language.
String savedBoardName(SavedBoardKind kind) => switch (kind) {
      SavedBoardKind.tops => AppStrings.tops,
      SavedBoardKind.jeans => AppStrings.jeans,
      SavedBoardKind.dresses => AppStrings.dresses,
      SavedBoardKind.priceDrops => AppStrings.boardPriceDrops,
    };

/// US-018: saved items grouped into boards, like Pinterest, two in a row.
/// There are four boards at most, so they are all built at once: O(1). The
/// grouping itself is done once per load, in ProfileHelpers.boardsOf.
class SavedBoards extends StatelessWidget {
  final List<SavedBoard> boards;
  final ValueChanged<SavedBoard> onOpen;

  const SavedBoards({super.key, required this.boards, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    Widget card(int i) => Expanded(
          child: i < boards.length
              ? _BoardCard(board: boards[i], onTap: () => onOpen(boards[i]))
              : const SizedBox.shrink(), // keeps an odd board at half width
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
      child: Column(
        children: [
          for (var i = 0; i < boards.length; i += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [card(i), AppSpacing.gapSm, card(i + 1)],
              ),
            ),
        ],
      ),
    );
  }
}

class _BoardCard extends StatelessWidget {
  final SavedBoard board;
  final VoidCallback onTap;

  const _BoardCard({required this.board, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final name = savedBoardName(board.kind);
    final count = AppStrings.itemCount(board.items.length);
    return Semantics(
      button: true,
      label: '$name, $count',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: AppColors.card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.cardAll, side: BorderSide(color: AppColors.border)),
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(aspectRatio: 1, child: _Collage(posts: board.covers)),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.xs, AppSpacing.sm, AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: type.titleSmall),
                    Text(count, style: type.bodySmall?.copyWith(color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Up to four photos that always fill the square: one alone, two side by
/// side, three as one tall and two small, or four as 2 x 2.
class _Collage extends StatelessWidget {
  final List<Post> posts;

  const _Collage({required this.posts});

  @override
  Widget build(BuildContext context) {
    if (posts.isEmpty) {
      return ColoredBox(color: AppColors.blueSoft, child: Icon(Icons.checkroom, size: 40, color: AppColors.blue));
    }
    // Half the screen is the widest any photo here can be.
    final cacheWidth = (MediaQuery.sizeOf(context).width / 2 * MediaQuery.devicePixelRatioOf(context)).round();
    // Post keeps the decoded bytes, so this is O(1) after the first time.
    Widget photo(Post p) => Expanded(
          child: Image.memory(p.coverBytes!, fit: BoxFit.cover, cacheWidth: cacheWidth, gaplessPlayback: true),
        );
    Widget column(List<Post> list) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, p) in list.indexed) ...[if (i > 0) const SizedBox(height: 1.5), photo(p)],
            ],
          ),
        );
    // Two columns, at most two photos in each: O(1).
    final left = posts.length < 4 ? posts.sublist(0, 1) : [posts[0], posts[2]];
    final right = posts.length < 4 ? posts.sublist(1) : [posts[1], posts[3]];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        column(left),
        if (right.isNotEmpty) ...[const SizedBox(width: 1.5), column(right)],
      ],
    );
  }
}
