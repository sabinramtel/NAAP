import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../models/post.dart';
import '../services/bag_store.dart';
import '../services/post_store.dart';
import '../services/size_advice.dart';
import '../services/size_chart_store.dart';
import '../utils/share_post.dart';
import '../widgets/bag/bag_button.dart';
import '../widgets/size/size_advice_card.dart';
import '../widgets/size/size_chart_table.dart';
import '../widgets/social/comments_sheet.dart';
import '../widgets/social/like_button.dart';
import '../widgets/social/save_button.dart';
import '../widgets/social/verified_badge.dart';
import 'shop/shop_profile_screen.dart';
import 'try_on_screen.dart';

/// US-058: the product page for a shop's post. Photos you can swipe (AC2),
/// shop, name, price, sizes, fabric and care (AC1), the size chart (AC3), and
/// Try on and Add to bag kept at the bottom while you scroll (AC4).
/// Sprint 6: my size and how it fits near the top (US-062, US-064, US-067,
/// US-068), and the shop's size chart (US-066).
/// Sprint 7: pick a size and add it to the bag (US-084), and Try on opens the
/// try-on on my avatar (US-077, US-078).
///
/// The post shows at once from memory, then is read fresh from the server so
/// sold-out sizes are never stale (US-050 AC4). The other photos load only
/// here, never in the feed.
class PostScreen extends StatefulWidget {
  final String postId;

  const PostScreen({super.key, required this.postId});

  @override
  State<PostScreen> createState() => _PostScreenState();
}

class _PostScreenState extends State<PostScreen> {
  Post? post;
  List<Uint8List> photos = [];
  bool missing = false;
  int page = 0;

  /// US-084: the size chosen with the chips, or null to use my recommended one.
  String? size;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cached = await PostStore.instance.byId(widget.postId);
    if (!mounted) return;
    setState(() {
      post = cached;
      if (cached?.coverBytes != null) photos = [cached!.coverBytes!];
    });
    final fresh = await PostStore.instance.byId(widget.postId, fresh: true);
    if (!mounted) return;
    setState(() {
      post = fresh ?? cached;
      missing = post == null;
    });
    if (post == null || post!.photoCount <= 1) return;
    final all = await PostStore.instance.photosOf(widget.postId);
    if (!mounted || all.isEmpty) return;
    // Decoded once here, not on every swipe.
    setState(() => photos = [for (final p in all) base64Decode(p)]);
  }

  /// US-077, US-078: the try-on screen checks for measurements, an avatar
  /// and a garment scan itself, and says what is missing.
  void _tryOn(Post p) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => TryOnScreen(post: p, size: size)));

  /// US-084: adds the chosen size, or my recommended size when none is chosen
  /// (AC2), and says which size went in. A size that isn't my best fit is
  /// added but flagged (AC3); the same size again raises the quantity (AC4).
  Future<void> _addToBag(Post p) async {
    final advice = await SizeAdvice.instance.forPostLoaded(p);
    final best = advice?.size;
    final available = [for (final s in p.sizes) if (!p.isSoldOut(s)) s];
    final chosen = size ?? (best != null && !p.isSoldOut(best) ? best : (available.isEmpty ? null : available.first));
    if (chosen == null || !mounted) return;
    final line = await BagStore.instance.add(p, chosen, bestSize: best);
    if (!mounted) return;
    final String message;
    if (size == null && chosen == best) {
      message = AppStrings.addedYourSize(chosen);
    } else if (line.notBestSize) {
      message = AppStrings.addedNotBest(chosen);
    } else {
      message = AppStrings.addedSize(chosen);
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(line.qty > 1 ? '$message ${AppStrings.nowInBag(line.qty)}' : message),
      ));
  }

  Future<void> _sizeChart(Post p) async {
    final chart = await SizeChartStore.instance.chart(p.shopId, p.garment);
    if (!mounted) return;
    await showSizeChartSheet(context, chart);
  }

  Widget _photos(Post p) {
    final width = MediaQuery.sizeOf(context).width;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return AspectRatio(
      aspectRatio: 4 / 5,
      child: Stack(
        children: [
          PageView.builder(
            itemCount: photos.isEmpty ? 1 : photos.length,
            onPageChanged: (i) => setState(() => page = i),
            itemBuilder: (_, i) => photos.isEmpty
                ? Container(color: AppColors.blueSoft, child: Icon(Icons.checkroom, size: 64, color: AppColors.blue))
                : Image.memory(photos[i], fit: BoxFit.cover, cacheWidth: (width * dpr).round(), gaplessPlayback: true),
          ),
          if (photos.length > 1)
            Positioned(
              bottom: 10,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < photos.length; i++)
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == page ? Colors.white : Colors.white54,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _detail(String label, String value) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(color: AppColors.textSecondary, height: 1.4)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = post;
    if (p == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: missing ? Text(AppStrings.postGone) : const CircularProgressIndicator(),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(tooltip: AppStrings.share, onPressed: () => SharePost.share(p), icon: const Icon(Icons.share_outlined)),
          SaveButton(post: p),
          const BagButton(),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _photos(p),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => ShopProfileScreen(shopId: p.shopId))),
                  child: Row(
                    children: [
                      Text(p.shopName, style: TextStyle(color: AppColors.blue, fontWeight: FontWeight.w600)),
                      VerifiedBadge(shopId: p.shopId),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Text(p.title, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.navy)),
                const SizedBox(height: 4),
                Text(AppStrings.price(p.priceNpr),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.blue)),
                const SizedBox(height: 14),
                // US-062: my size near the top.
                SizeAdviceCard(post: p),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Text(AppStrings.sizes, style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                    const Spacer(),
                    // US-066: the shop's own chart, or NAAP's standard one.
                    TextButton(onPressed: () => _sizeChart(p), child: Text(AppStrings.sizeChart)),
                  ],
                ),
                // US-084: tap a size to choose it; tap again to go back to my
                // recommended size. Sold-out sizes can't be chosen.
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in p.sizes)
                      ChoiceChip(
                        label: Text(p.isSoldOut(s) ? '$s · ${AppStrings.soldOut}' : s),
                        selected: size == s,
                        onSelected: p.isSoldOut(s) ? null : (on) => setState(() => size = on ? s : null),
                      ),
                  ],
                ),
                _detail(AppStrings.fabric, p.fabric),
                _detail(AppStrings.care, p.care),
                _detail(AppStrings.caption, p.caption),
                if (p.garmentCm.isNotEmpty)
                  _detail(
                    AppStrings.garmentMeasurements,
                    [for (final e in p.garmentCm.entries) '${AppStrings.garmentPartName(e.key)} ${e.value.toStringAsFixed(1)} cm']
                        .join(' · '),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    LikeButton(post: p),
                    TextButton.icon(
                      onPressed: () => showCommentsSheet(context, p),
                      icon: Icon(Icons.mode_comment_outlined, color: AppColors.textSecondary),
                      label: Text(AppStrings.comments, style: TextStyle(color: AppColors.textSecondary)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      // AC4: always visible at the bottom.
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Expanded(child: OutlinedButton(onPressed: () => _tryOn(p), child: Text(AppStrings.tryOn))),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: p.isAllSoldOut ? null : () => _addToBag(p),
                  child: Text(p.isAllSoldOut ? AppStrings.soldOut : AppStrings.addToBag),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}