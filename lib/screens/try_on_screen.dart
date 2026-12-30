import 'dart:async';

import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../models/post.dart';
import '../models/saved_look.dart';
import '../services/avatar_store.dart';
import '../services/look_store.dart';
import '../services/try_on_service.dart';
import '../utils/try_on.dart';
import '../utils/pick.dart';
import '../widgets/size/size_advice_card.dart';

import 'body_scan_intro_screen.dart';

/// US-077, US-078, US-080: a garment on my avatar.
///
/// It opens in my recommended size (US-077 AC1, US-078 AC1) with a progress
/// animation while it is made (US-077 AC2). If that takes more than 15
/// seconds a message offers to keep waiting or cancel (US-077 AC3). The
/// label says it is a preview of fit, not a photo (US-077 AC4).
///
/// Without measurements it asks me to scan first (US-078 AC2); without a
/// garment scan from the shop it says try-on isn't available for this item
/// (US-078 AC4). Errors and retries are US-081. The size buttons switch the
/// garment and the fit map in well under a second (US-080), and Save look
/// keeps it (US-083). Poses come from PosedAvatar (US-076).
class TryOnScreen extends StatefulWidget {
  final Post post;

  /// A size chosen on the product page, or null for my recommended size.
  final String? size;

  const TryOnScreen({super.key, required this.post, this.size});

  @override
  State<TryOnScreen> createState() => _TryOnScreenState();
}

class _TryOnScreenState extends State<TryOnScreen> {
  static const Duration slowAfter = Duration(seconds: 15);
  static const int failuresBeforeAdvice = 3;

  TryOnResult? result;
  TryOnProblem? problem;
  bool loading = true;
  bool slow = false;
  bool fitMap = false;
  int failures = 0;
  String? wantedSize;
  Timer? _slowTimer;

  @override
  void initState() {
    super.initState();
    wantedSize = widget.size;
    // So the bookmark knows whether this look is already saved (US-083 AC3).
    LookStore.instance.load().then((_) {
      if (mounted) setState(() {});
    });
    _run();
  }

  @override
  void dispose() {
    _slowTimer?.cancel();
    super.dispose();
  }

  Future<void> _run() async {
    setState(() {
      loading = true;
      slow = false;
      problem = null;
    });
    _slowTimer?.cancel();
    _slowTimer = Timer(slowAfter, () {
      if (mounted && loading) setState(() => slow = true);
    });
    try {
      final r = await TryOnService.instance.create(widget.post, size: wantedSize);
      if (!mounted) return;
      setState(() {
        result = r;
        failures = 0;
      });
    } on TryOnFailure catch (f) {
      if (!mounted) return;
      setState(() {
        problem = f.problem;
        if (f.problem == TryOnProblem.offline || f.problem == TryOnProblem.unavailable) failures++;
      });
    } finally {
      _slowTimer?.cancel();
      if (mounted) setState(() => loading = false);
    }
  }

  /// US-080 AC1: another size. The avatar keeps its pose and angle.
  void _pickSize(String size) {
    if (size == result?.size || loading) return;
    wantedSize = size;
    _run();
  }

  Future<void> _createAvatar() async {
    setState(() => loading = true);
    await AvatarStore.instance.create();
    if (mounted) _run();
  }

  /// US-083: saves the garment's shape and colour, never a picture.
  Future<void> _save() async {
    final r = result;
    if (r == null) return;
    final saved = await LookStore.instance.save(SavedLook(
      postId: r.post.id,
      shopId: r.post.shopId,
      title: r.post.title,
      shopName: r.post.shopName,
      size: r.size,
      garment: r.post.garment,
      colour: r.garmentColour,
      roomCm: r.layer.roomCm,
      lengthCm: r.layer.lengthCm,
      sleeveCm: r.layer.sleeveCm,
      savedAt: DateTime.now(),
    ));
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(saved ? AppStrings.lookSaved : AppStrings.lookAlreadySaved)));
  }

  Widget _message(IconData icon, String title, String body, {String? action, VoidCallback? onAction, Widget? below}) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 40),
        Icon(icon, size: 72, color: AppColors.blue),
        const SizedBox(height: 16),
        Text(title, textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.navy)),
        const SizedBox(height: 8),
        Text(body, textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary, height: 1.4)),
        if (action != null) ...[
          const SizedBox(height: 20),
          Center(child: FilledButton(onPressed: onAction, child: Text(action))),
        ],
        if (below != null) ...[const SizedBox(height: 24), below],
      ],
    );
  }

  Widget _loading() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(AppStrings.puttingItOn, style: TextStyle(color: AppColors.textSecondary)),
            // US-077 AC3: past 15 seconds, keep waiting or cancel.
            if (slow) ...[
              const SizedBox(height: 16),
              Text(AppStrings.tryOnSlow, textAlign: TextAlign.center, style: TextStyle(color: AppColors.navy)),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(onPressed: () => setState(() => slow = false), child: Text(AppStrings.keepWaiting)),
                  const SizedBox(width: 8),
                  OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: Text(AppStrings.cancel)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _problem(TryOnProblem p) {
    switch (p) {
      case TryOnProblem.noMeasurements:
      // US-078 AC2.
        return _message(Icons.accessibility_new, AppStrings.scanFirstTitle, AppStrings.scanFirstBody,
            action: AppStrings.scanMyBody,
            onAction: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BodyScanIntroScreen())));
      case TryOnProblem.noAvatar:
      // US-074 AC3: an avatar is needed first.
        return _message(Icons.face_retouching_natural, AppStrings.needAvatarTitle, AppStrings.needAvatarBody,
            action: AppStrings.createAvatar, onAction: _createAvatar);
      case TryOnProblem.notScanned:
      // US-078 AC4, with the size advice so the visit is still useful.
        return _message(Icons.straighten, AppStrings.tryOnNotForItem, AppStrings.tryOnNotScannedBody,
            below: SizeAdviceCard(post: widget.post));
      case TryOnProblem.offline:
      case TryOnProblem.unavailable:
      // US-081 AC4: after three failures, the size advice instead.
        if (failures >= failuresBeforeAdvice) {
          return _message(Icons.straighten, AppStrings.tryOnGaveUpTitle, AppStrings.tryOnGaveUpBody,
              below: SizeAdviceCard(post: widget.post));
        }
        return TryOnErrorView(problem: p, onRetry: _run);
    }
  }

  Widget _sizes(TryOnResult r) {
    final sizes = widget.post.sizes;
    return SizedBox(
      height: 64,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          for (final s in sizes)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ChoiceChip(
                    label: Text(s),
                    selected: s == r.size,
                    onSelected: (_) => _pickSize(s),
                  ),
                  // US-080 AC4: my recommended size.
                  if (s == r.bestSize)
                    Text(AppStrings.bestFit, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.success)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _result(TryOnResult r) {
    return Column(
      children: [
        if (loading) const LinearProgressIndicator(minHeight: 2),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
          child: Row(
            children: [
              // US-077 AC4.
              Flexible(
                child: Chip(
                  avatar: Icon(Icons.info_outline, size: 18, color: AppColors.blue),
                  label: Text(AppStrings.previewOfFit, overflow: TextOverflow.ellipsis),
                ),
              ),
              const Spacer(),
              Text(AppStrings.fitMapLabel, style: TextStyle(color: AppColors.navy)),
              Switch(value: fitMap, onChanged: (on) => setState(() => fitMap = on)),
            ],
          ),
        ),
        Expanded(
          child: PosedAvatar(
            shape: r.shape,
            avatar: r.avatar,
            garment: r.layer,
            garmentColour: r.garmentColour,
            // US-079: coloured areas with labels beside them, or just the garment.
            areaColours: fitMap ? TryOn.fitColours(r.areas) : null,
            overlay: fitMap ? (mesh, yaw) => FitMapLabels(mesh: mesh, yaw: yaw, areas: r.areas) : null,
          ),
        ),
        if (fitMap)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: FitMapLegend(),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(AppStrings.sizeOnAvatar(r.size), style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
          ),
        ),
        _sizes(r),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = result;
    final p = problem;
    final saved = r != null && LookStore.instance.isSaved(r.post.id, r.size);
    Widget body;
    if (p != null && !(loading && r != null)) {
      body = _problem(p);
    } else if (r != null) {
      body = _result(r);
    } else {
      body = _loading();
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.post.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          if (r != null && p == null)
            IconButton(
              tooltip: saved ? AppStrings.lookAlreadySaved : AppStrings.saveLook,
              onPressed: _save,
              icon: Icon(saved ? Icons.bookmark : Icons.bookmark_add_outlined),
            ),
        ],
      ),
      body: SafeArea(child: body),
    );
  }
}