import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_motion.dart';
import '../../constants/app_radius.dart';
import '../../constants/app_spacing.dart';
import '../../constants/app_strings.dart';
import '../../models/family_member.dart';
import '../../models/measurements.dart';
import '../../models/naap_user.dart';
import '../../models/post.dart';
import '../../models/shop.dart';
import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../services/family_store.dart';
import '../../services/follow_store.dart';
import '../../services/measurement_store.dart';
import '../../services/post_store.dart';
import '../../services/profile_store.dart';
import '../../services/saved_store.dart';
import '../../services/scan_history_store.dart';
import '../../services/shop_store.dart';
import '../../services/unit_store.dart';
import '../../utils/profile_helpers.dart';
import '../../utils/size_recommender.dart';
import '../../widgets/profile/completeness_ring.dart';
import '../../widgets/profile/family_switcher.dart';
import '../../widgets/profile/fit_id_card.dart';
import '../../widgets/profile/hero_header.dart';
import '../../widgets/profile/post_grid.dart';
import '../../widgets/profile/saved_boards.dart';
import '../../widgets/profile/stats_row.dart';
import '../../widgets/profile/style_dna.dart';
import '../../widgets/ui/entrance.dart';
import '../../widgets/verify_email_banner.dart';
import '../body_scan_intro_screen.dart';
import '../family_screen.dart';
import '../following_screen.dart';
import '../height_screen.dart';
import '../measurements_screen.dart';
import '../profile_setup_screen.dart';
import '../saved_board_screen.dart';
import '../scan/manual_measurements_screen.dart';
import '../scan/scan_history_screen.dart';
import '../settings_screen.dart';
import '../setup/brand_screen.dart';
import '../setup/fit_screen.dart';
import '../setup/style_screen.dart';
import '../shop/shop_signup_screen.dart';
import '../shop/shop_workspace_screen.dart';

/// Everything the Profile tab shows, read in one go (US-018).
class ProfileData {
  final UserProfile? profile;

  /// My shop, or null for a shopper.
  final Shop? shop;

  /// My shop's newest published posts, at most PostStore.profileGridLimit.
  final List<Post> posts;

  /// How many shops I follow.
  final int following;
  final List<SavedItem> saved;

  /// My family, oldest first (US-043).
  final List<FamilyMember> family;

  /// Who I'm shopping for, or null for me.
  final FamilyMember? active;

  /// The measurements of whoever I'm shopping for.
  final Measurements? measurements;

  /// My own measurements, for the profile checklist.
  final Measurements? myMeasurements;

  /// How many scans whoever I'm shopping for has.
  final int scans;

  const ProfileData({
    this.profile,
    this.shop,
    this.posts = const [],
    this.following = 0,
    this.saved = const [],
    this.family = const [],
    this.active,
    this.measurements,
    this.myMeasurements,
    this.scans = 0,
  });
}

/// Reads [ProfileData]. [fresh] is true for pull down to refresh.
typedef ProfileLoader = Future<ProfileData> Function({required bool fresh});

/// The tabs under the profile. Posts is for shop owners only.
enum _Section { posts, saved, boards }

/// US-018: the Profile tab as a "Fit Profile". From the top: a header that
/// closes as you scroll, the name with a completeness ring, who I'm shopping
/// for, the numbers, the buttons, the Fit ID card, my style, and pinned tabs
/// for Posts, Saved and Boards. The pieces are in lib/widgets/profile/.
///
/// It is one CustomScrollView. Settings (the menu button) holds the list
/// items the tab used to have, and Sell on NAAP (US-046) stays here: a card
/// for shoppers and the Your shop button for shop owners.
class ProfileTab extends StatefulWidget {
  final ScrollController scrollController;

  /// Tests pass their own data here, so they need no Firebase.
  final ProfileLoader loader;

  const ProfileTab({super.key, required this.scrollController, @visibleForTesting this.loader = loadFromStores});

  /// Reads everything at the same time, not one after another, so the wait is
  /// the slowest read instead of the sum of them. Each store keeps what it
  /// reads, so after the first time most of this is O(1) from memory.
  static Future<ProfileData> loadFromStores({required bool fresh}) async {
    final email = AuthService.instance.currentUser?.email;
    if (email == null) return const ProfileData();
    // Family and measurements share one server read, so both wait for it.
    final people = fresh ? FamilyStore.instance.refresh() : Future<void>.value();
    final (profile, (shop, posts), _, saved, (family, active), (measurements, mine), scans, _) = await (
      ProfileStore.instance.load(email, fresh: fresh),
      _shopAndPosts(fresh),
      FollowStore.instance.load(fresh: fresh),
      SavedStore.instance.items(fresh: fresh),
      _family(email, people),
      _measurements(email, people),
      _scanCount(email, fresh),
      UnitStore.instance.load(),
    ).wait;
    return ProfileData(
      profile: profile,
      shop: shop,
      posts: posts,
      following: FollowStore.instance.following.length,
      saved: saved,
      family: family,
      active: active,
      measurements: measurements,
      myMeasurements: mine,
      scans: scans,
    );
  }

  /// The posts query only runs when I own a shop, so a shopper never pays for
  /// it. My shop is one document (O(1)); the posts are one query: O(limit).
  static Future<(Shop?, List<Post>)> _shopAndPosts(bool fresh) async {
    final shop = await ShopStore.instance.mine(fresh: fresh);
    if (shop == null) return (null, const <Post>[]);
    return (shop, await PostStore.instance.published(shop.id, fresh: fresh));
  }

  /// O(family members).
  static Future<(List<FamilyMember>, FamilyMember?)> _family(String email, Future<void> people) async {
    await people;
    return (FamilyStore.instance.load(email), FamilyStore.instance.active(email)).wait;
  }

  /// The chosen person's measurements and mine. One document each, and only
  /// one read when I'm shopping for myself: O(1).
  static Future<(Measurements?, Measurements?)> _measurements(String email, Future<void> people) async {
    await people;
    final owner = await FamilyStore.instance.ownerId(email);
    final store = MeasurementStore.instance;
    if (owner == FamilyStore.me) {
      final mine = await store.loadFor(owner);
      return (mine, mine);
    }
    return (store.loadFor(owner), store.loadFor(FamilyStore.me)).wait;
  }

  /// O(scans).
  static Future<int> _scanCount(String email, bool fresh) async {
    if (fresh) await ScanHistoryStore.instance.refresh(email);
    return (await ScanHistoryStore.instance.loadAll(email)).length;
  }

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> with TickerProviderStateMixin {
  ProfileData data = const ProfileData();
  bool loaded = false;
  late TabController tabs = TabController(length: _sections.length, vsync: this);

  // Worked out once per load, so build() does no heavy work.
  List<UsualSize> _sizes = const []; // at most one per garment: O(1) space
  List<SavedBoard> _boards = const []; // O(saved items) space
  List<Post> _savedPosts = const []; // O(saved items) space
  Set<String> _dropped = const {}; // O(saved items) space, O(1) per check

  /// On the pinned tab bar, to find where it sits in the scroll view.
  final GlobalKey _tabsKey = GlobalKey();

  /// Goes up on every load, so an older answer that arrives late is ignored.
  int _ticket = 0;

  /// Any store the tab shows changed: an edit, a follow, a save, a new post,
  /// a scan or another family member.
  late final Listenable _changes = Listenable.merge([
    ProfileStore.instance.revision,
    ShopStore.instance.revision,
    FollowStore.instance.revision,
    SavedStore.instance.revision,
    PostStore.instance.revision,
    FamilyStore.instance.revision,
    MeasurementStore.instance.revision,
    ScanHistoryStore.instance.revision,
  ]);

  bool get _hasShop => data.shop != null;

  List<_Section> get _sections => [if (_hasShop) _Section.posts, _Section.saved, _Section.boards];

  String get _email => AuthService.instance.currentUser?.email ?? '';

  @override
  void initState() {
    super.initState();
    _changes.addListener(_reload);
    _load();
  }

  @override
  void dispose() {
    _changes.removeListener(_reload);
    tabs.dispose();
    super.dispose();
  }

  /// True during pull down to refresh. The fresh reads can bump the stores'
  /// revisions, and a reload started by that would throw away the refresh's
  /// own answer, so those reloads wait it out.
  bool _refreshing = false;

  /// Switching person bumps three stores in a row; this makes it one reload.
  bool _reloadQueued = false;

  void _reload() {
    if (_refreshing || _reloadQueued) return;
    _reloadQueued = true;
    scheduleMicrotask(() {
      _reloadQueued = false;
      if (mounted && !_refreshing) _load();
    });
  }

  Future<void> _refresh() async {
    _refreshing = true;
    try {
      await _load(fresh: true);
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _load({bool fresh = false}) async {
    final ticket = ++_ticket;
    final ProfileData next;
    try {
      next = await widget.loader(fresh: fresh);
    } catch (e) {
      // Keep what is on screen; the stores already fall back to the phone's copy.
      debugPrint('Profile load failed: $e');
      return;
    }
    if (!mounted || ticket != _ticket) return;
    setState(() {
      final before = _sections;
      data = next;
      final m = next.measurements;
      _sizes = m == null ? const [] : ProfileHelpers.usualSizes(m, _fit);
      _boards = ProfileHelpers.boardsOf(next.saved);
      _savedPosts = [for (final s in next.saved) s.post]; // O(saved)
      _dropped = {
        for (final s in next.saved)
          if (s.priceDropped) s.post.id,
      };
      _syncTabs(before);
      loaded = true;
    });
  }

  FitPreference get _fit => FitPreferenceCode.fromCode(data.profile?.fit);

  /// The Posts tab comes or goes with the shop. The first load opens on the
  /// first tab; after that, the chosen tab stays chosen.
  void _syncTabs(List<_Section> before) {
    final now = _sections;
    if (tabs.length == now.length) return;
    final kept = loaded ? now.indexOf(before[tabs.index]) : 0;
    final old = tabs;
    tabs = TabController(length: now.length, vsync: this, initialIndex: math.max(kept, 0));
    // The old TabBar still holds it until this frame is built.
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  void _open(Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  /// US-046: shop signup from the Sell on NAAP card. Coming back, my shop is
  /// read fresh from the server (one document: O(1)), so the card goes and
  /// Your shop shows without restarting the app.
  Future<void> _openSignup() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ShopSignupScreen()));
    if (!mounted) return;
    await ShopStore.instance.mine(fresh: true);
    if (mounted) _load();
  }

  void _say(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  /// Copies my name for sharing. There is no profile link yet (only posts
  /// have links), so it is the name and "on NAAP".
  Future<void> _shareProfile(String name) async {
    await Clipboard.setData(ClipboardData(text: AppStrings.shareProfileText(name)));
    if (mounted) _say(AppStrings.copied);
  }

  /// The profile checklist. Each missing item opens the screen that fills it.
  Future<void> _openChecklist(ProfileCompleteness completeness) async {
    final check = await showCompletenessSheet(context, completeness);
    if (check == null || !mounted) return;
    switch (check) {
      case ProfileCheck.photo:
        _open(const ProfileSetupScreen(editing: true));
      case ProfileCheck.email:
        await _resendEmail();
      case ProfileCheck.height:
        _open(const HeightScreen(editing: true));
      case ProfileCheck.measurements:
        // A scan is saved under whoever is chosen, and this one is mine.
        if (data.active != null) await FamilyStore.instance.setActive(_email, null);
        if (mounted) _open(const BodyScanIntroScreen());
      case ProfileCheck.fit:
        _open(const FitScreen(editing: true));
      case ProfileCheck.styles:
        _open(const StyleScreen(editing: true));
      case ProfileCheck.brands:
        _open(const BrandScreen(editing: true));
    }
  }

  Future<void> _resendEmail() async {
    String message;
    try {
      await AuthService.instance.sendVerificationEmail();
      message = AppStrings.verificationSent;
    } on AuthException catch (e) {
      message = e.message;
    }
    if (mounted) _say(message);
  }

  /// How tall the header is once it has closed.
  double get _closedHeader => MediaQuery.paddingOf(context).top + kToolbarHeight;

  /// The scroll offset where the tab bar reaches the header. O(1).
  double? get _pinOffset {
    final sliver = _tabsKey.currentContext?.findRenderObject();
    if (sliver is! RenderSliver) return null;
    return sliver.constraints.precedingScrollExtent - _closedHeader;
  }

  /// Tapping Posts or Saved selects that tab and scrolls the header away so
  /// the grid is in view, like Instagram.
  void _showSection(_Section section) {
    tabs.animateTo(_sections.indexOf(section));
    final c = widget.scrollController;
    final to = _pinOffset;
    if (!c.hasClients || to == null) return;
    AppMotion.reduced(context) ? c.jumpTo(to) : c.animateTo(to, duration: AppMotion.normal, curve: AppMotion.move);
  }

  /// A tab was tapped. The tabs share one scroll view, so a tab opened from
  /// deep inside another one starts from its top.
  void _tabTapped(int _) {
    HapticFeedback.selectionClick();
    final c = widget.scrollController;
    final pin = _pinOffset;
    if (c.hasClients && pin != null && c.offset > pin) c.jumpTo(pin);
  }

  List<ProfileStat> _stats() {
    final shop = data.shop;
    final following =
        ProfileStat(count: data.following, label: AppStrings.following, onTap: () => _open(const FollowingScreen()));
    if (shop != null) {
      return [
        ProfileStat(
          count: data.posts.length,
          label: AppStrings.posts,
          // The grid holds at most this many, so a full grid means "or more".
          more: data.posts.length >= PostStore.profileGridLimit,
          onTap: () => _showSection(_Section.posts),
        ),
        // The stored number on the shop, never counted on the fly. No tap
        // yet: there is no follower list.
        ProfileStat(count: shop.followers, label: AppStrings.followers),
        following,
      ];
    }
    return [
      following,
      ProfileStat(count: data.saved.length, label: AppStrings.tabSaved, onTap: () => _showSection(_Section.saved)),
      ProfileStat(
          count: data.scans, label: AppStrings.scans, onTap: () => _open(ScanHistoryScreen(email: _email))),
    ];
  }

  /// One block of the page. Each fades in 40 ms after the one above it, only
  /// the first time it is built.
  Widget _block(int step, Widget child) => SliverToBoxAdapter(
        child: Entrance(
          offset: 12,
          duration: const Duration(milliseconds: 300),
          delay: Duration(milliseconds: 40 * step),
          child: child,
        ),
      );

  Widget _nameBlock(String name, NaapUser? user, ProfileCompleteness? completeness) {
    final type = Theme.of(context).textTheme;
    final shop = data.shop;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.md, 0),
      child: Column(
        children: [
          Text(name, textAlign: TextAlign.center, style: type.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          if (completeness != null && !completeness.isComplete)
            TextButton(
              onPressed: () => _openChecklist(completeness),
              child: Text(AppStrings.profileDone(completeness.count, completeness.total), textAlign: TextAlign.center),
            )
          else
            AppSpacing.gapXxs,
          if (shop != null) ...[
            if (shop.bio.isNotEmpty) Text(shop.bio, textAlign: TextAlign.center, style: type.bodyMedium),
            if (!shop.isApproved) Padding(padding: const EdgeInsets.only(top: 6), child: _PendingChip()),
          ] else
            Text(user?.email ?? '',
                textAlign: TextAlign.center, style: type.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          if (user != null && !user.emailVerified) ...[
            AppSpacing.gapSm,
            VerifyEmailBanner(onVerified: () => setState(() {})),
          ],
          AppSpacing.gapXs,
        ],
      ),
    );
  }

  Widget _actions(String name) {
    final shop = data.shop;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.md, 0),
      child: Column(
        children: [
          StatsRow(stats: loaded ? _stats() : null),
          AppSpacing.gapXs,
          Row(
            children: [
              Expanded(
                child: _ProfileButton(
                  label: AppStrings.editProfile,
                  onPressed: () => _open(const ProfileSetupScreen(editing: true)),
                ),
              ),
              AppSpacing.gapXs,
              Expanded(
                // Never Sell on NAAP here: for a shopper that is the card
                // below, so the same action never shows twice.
                child: shop != null
                    ? _ProfileButton(label: AppStrings.yourShop, onPressed: () => _open(const ShopWorkspaceScreen()))
                    : _ProfileButton(label: AppStrings.shareProfile, onPressed: () => _shareProfile(name)),
              ),
            ],
          ),
          if (shop == null && loaded) ...[
            AppSpacing.gapXs,
            _SellCard(onTap: _openSignup),
          ],
        ],
      ),
    );
  }

  Widget _fitId(String name) {
    final active = data.active;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
      child: !loaded
          ? FitIdCard.skeleton()
          : FitIdCard(
              name: active?.name ?? name,
              heightCm: active?.heightCm ?? data.profile?.heightCm,
              measurements: data.measurements,
              fit: _fit,
              sizes: _sizes,
              onOpen: () => _open(const MeasurementsScreen()),
              onScan: () => _open(const BodyScanIntroScreen()),
              onEnter: () => _open(const ManualMeasurementsScreen()),
            ),
    );
  }

  /// What the chosen tab shows, as a sliver.
  Widget _content(_Section section) {
    if (!loaded) return const SliverToBoxAdapter(child: PostGridSkeleton());
    Widget empty(IconData icon, String title, String help) =>
        SliverToBoxAdapter(child: ProfileEmpty(icon: icon, title: title, help: help));
    return switch (section) {
      _Section.posts => data.posts.isEmpty
          ? empty(Icons.photo_camera_outlined, AppStrings.profileNoPosts, AppStrings.profileNoPostsHelp)
          : PostGridSliver(key: const ValueKey(_Section.posts), posts: data.posts),
      _Section.saved => _savedPosts.isEmpty
          ? empty(Icons.bookmark_border, AppStrings.nothingSaved, AppStrings.profileNothingSavedHelp)
          : PostGridSliver(key: const ValueKey(_Section.saved), posts: _savedPosts, dropped: _dropped),
      _Section.boards => _boards.isEmpty
          ? empty(Icons.dashboard_outlined, AppStrings.noBoards, AppStrings.noBoardsHelp)
          : SliverToBoxAdapter(
              child: SavedBoards(boards: _boards, onOpen: (b) => _open(SavedBoardScreen(board: b))),
            ),
    };
  }

  /// Empty room under a short tab, so the tab bar can always reach the top
  /// and the page doesn't jump when the tabs have different lengths. O(1).
  Widget _roomBelow(double closedHeader) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final tabBar = _tabsKey.currentContext?.findRenderObject();
        // The tab bar is above this, so it has been laid out already.
        final used = tabBar is RenderSliver
            ? constraints.precedingScrollExtent - tabBar.constraints.precedingScrollExtent
            : constraints.viewportMainAxisExtent;
        final room = constraints.viewportMainAxisExtent - closedHeader - used;
        return SliverToBoxAdapter(child: SizedBox(height: math.max(room, 0)));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser;
    final p = data.profile;
    final name = (p?.name.isNotEmpty ?? false) ? p!.name : (user?.name ?? '');
    final completeness = !loaded
        ? null
        : ProfileHelpers.completeness(
            profile: p,
            emailVerified: user?.emailVerified ?? false,
            measurements: data.myMeasurements,
          );
    final sections = _sections;

    final tabBar = TabBar(
      controller: tabs,
      onTap: _tabTapped,
      labelColor: AppColors.navy,
      unselectedLabelColor: AppColors.textSecondary,
      indicatorColor: AppColors.navy,
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: AppColors.border,
      tabs: [
        for (final s in sections)
          switch (s) {
            _Section.posts => Tab(icon: Icon(Icons.grid_on, semanticLabel: AppStrings.posts)),
            _Section.saved => Tab(icon: Icon(Icons.bookmark_border, semanticLabel: AppStrings.tabSaved)),
            _Section.boards => Tab(icon: Icon(Icons.dashboard_outlined, semanticLabel: AppStrings.boards)),
          },
      ],
    );

    return Scaffold(
      // Pull down past the top for fresh reads of everything on the tab.
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: CustomScrollView(
          // main_shell uses this for scroll to top.
          controller: widget.scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            HeroHeader(
              name: name,
              photoPath: p?.photoPath,
              completeness: completeness,
              onSettings: () => _open(const SettingsScreen()),
            ),
            _block(1, _nameBlock(name, user, completeness)),
            _block(
              1,
              !loaded
                  ? const SizedBox(height: AppSpacing.minTap)
                  : FamilySwitcher(
                      myName: name,
                      myPhotoPath: p?.photoPath,
                      members: data.family,
                      activeId: data.active?.id,
                      onChoose: (id) => FamilyStore.instance.setActive(_email, id),
                      onAdd: () => _open(const FamilyScreen()),
                    ),
            ),
            _block(2, _actions(name)),
            _block(3, _fitId(name)),
            _block(
              4,
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.xs),
                child: !loaded
                    ? const SizedBox(height: AppSpacing.minTap)
                    : Align(
                        alignment: Alignment.centerLeft,
                        child: StyleDna(
                          styles: p?.styles ?? const [],
                          brands: p?.brands ?? const [],
                          onEdit: () => _open(const StyleScreen(editing: true)),
                        ),
                      ),
              ),
            ),
            // The tab bar stays under the header once the rest has scrolled away.
            SliverPersistentHeader(key: _tabsKey, pinned: true, delegate: _TabBarHeader(tabBar)),
            // Only this part rebuilds on a tab change, not the whole page.
            ListenableBuilder(
              listenable: tabs,
              builder: (context, _) => _content(sections[tabs.index]),
            ),
            _roomBelow(_closedHeader),
          ],
        ),
      ),
    );
  }
}

/// The soft tinted button under the numbers: 44 px tall, with the tap target
/// padded to 48 px.
class _ProfileButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _ProfileButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.blueSoft,
        foregroundColor: AppColors.navy,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        tapTargetSize: MaterialTapTargetSize.padded,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
      ),
      child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}

/// US-046: the Sell on NAAP card for someone without a shop, like
/// Instagram's "Switch to a professional account". The whole card is one
/// tap target, well over 48 px tall, and one item for a screen reader.
class _SellCard extends StatelessWidget {
  final VoidCallback onTap;

  const _SellCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: AppRadius.cardAll,
      side: BorderSide(color: AppColors.border),
    );
    return Semantics(
      button: true,
      label: AppStrings.sellCardSemantics(AppStrings.sellOnNaap, AppStrings.sellOnNaapHelp),
      excludeSemantics: true,
      child: Material(
        color: AppColors.card,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.blue.withValues(alpha: 0.12)),
                    child: Icon(Icons.storefront_outlined, color: AppColors.blue),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(AppStrings.sellOnNaap,
                            style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
                        Text(AppStrings.sellOnNaapHelp, style: TextStyle(color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: AppColors.textSecondary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small "Pending approval" chip under the bio while the team checks a
/// new shop (US-046).
class _PendingChip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.tape.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.tape.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.hourglass_top, size: 14, color: AppColors.navy),
          const SizedBox(width: 4),
          Text(AppStrings.pendingApproval,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.navy)),
        ],
      ),
    );
  }
}

/// Keeps the tab bar pinned under the app bar.
class _TabBarHeader extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  const _TabBarHeader(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) =>
      ColoredBox(color: AppColors.background, child: tabBar);

  // Cheap to rebuild, and it must follow the tabs and dark mode.
  @override
  bool shouldRebuild(_TabBarHeader oldDelegate) => true;
}
