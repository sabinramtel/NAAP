import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_strings.dart';
import '../../models/post.dart';
import '../../models/shop.dart';
import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../services/follow_store.dart';
import '../../services/post_store.dart';
import '../../services/profile_store.dart';
import '../../services/saved_store.dart';
import '../../services/shop_store.dart';
import '../../utils/profile_helpers.dart';
import '../../widgets/profile_avatar.dart';
import '../../widgets/verify_email_banner.dart';
import '../following_screen.dart';
import '../post_screen.dart';
import '../profile_setup_screen.dart';
import '../settings_screen.dart';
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

  const ProfileData({
    this.profile,
    this.shop,
    this.posts = const [],
    this.following = 0,
    this.saved = const [],
  });
}

/// Reads [ProfileData]. [fresh] is true for pull down to refresh.
typedef ProfileLoader = Future<ProfileData> Function({required bool fresh});

/// US-018: the Profile tab, laid out like an Instagram profile. The name sits
/// in the app bar with a menu button for Settings, then the photo and the
/// numbers, the bio, Edit profile and a second button, and a grid of posts
/// and saved items under icon tabs. Every list item the tab used to have is
/// in SettingsScreen now, except Sell on NAAP (US-046), which lives here:
/// a card for shoppers, like Instagram's "Switch to a professional account",
/// and the Your shop button for shop owners.
class ProfileTab extends StatefulWidget {
  final ScrollController scrollController;

  /// Tests pass their own data here, so they need no Firebase.
  final ProfileLoader loader;

  const ProfileTab({super.key, required this.scrollController, @visibleForTesting this.loader = loadFromStores});

  /// Reads the profile, my shop and its posts, the shops I follow and my saved
  /// items at the same time, not one after another, so the wait is the
  /// slowest read instead of the sum of them. Each store keeps what it reads,
  /// so after the first time most of this is O(1) from memory.
  static Future<ProfileData> loadFromStores({required bool fresh}) async {
    final email = AuthService.instance.currentUser?.email;
    if (email == null) return const ProfileData();
    final (profile, (shop, posts), _, saved) = await (
      ProfileStore.instance.load(email, fresh: fresh),
      _shopAndPosts(fresh),
      FollowStore.instance.load(fresh: fresh),
      SavedStore.instance.items(fresh: fresh),
    ).wait;
    return ProfileData(
      profile: profile,
      shop: shop,
      posts: posts,
      following: FollowStore.instance.following.length,
      saved: saved,
    );
  }

  /// The posts query only runs when I own a shop, so a shopper never pays for
  /// it. My shop is one document (O(1)); the posts are one query: O(limit).
  static Future<(Shop?, List<Post>)> _shopAndPosts(bool fresh) async {
    final shop = await ShopStore.instance.mine(fresh: fresh);
    if (shop == null) return (null, const <Post>[]);
    return (shop, await PostStore.instance.published(shop.id, fresh: fresh));
  }

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> with TickerProviderStateMixin {
  ProfileData data = const ProfileData();
  bool loaded = false;
  late TabController tabs = TabController(length: 1, vsync: this);

  /// Goes up on every load, so an older answer that arrives late is ignored.
  int _ticket = 0;

  /// Any store the tab shows changed: an edit, a follow, a save or a new post.
  late final Listenable _changes = Listenable.merge([
    ProfileStore.instance.revision,
    ShopStore.instance.revision,
    FollowStore.instance.revision,
    SavedStore.instance.revision,
    PostStore.instance.revision,
  ]);

  bool get _hasShop => data.shop != null;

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

  void _reload() {
    if (!_refreshing) _load();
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
      data = next;
      _syncTabs();
      loaded = true;
    });
  }

  /// Posts and Saved for a shop owner, Saved only for a shopper. The first
  /// load opens on the first tab; after that, Saved stays selected when the
  /// Posts tab comes or goes.
  void _syncTabs() {
    final count = _hasShop ? 2 : 1;
    if (tabs.length == count) return;
    final wasSaved = loaded && tabs.index == tabs.length - 1;
    final old = tabs;
    tabs = TabController(length: count, vsync: this, initialIndex: wasSaved ? count - 1 : 0);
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

  /// Copies my name for sharing. There is no profile link yet (only posts
  /// have links), so it is the name and "on NAAP".
  Future<void> _shareProfile(String name) async {
    await Clipboard.setData(ClipboardData(text: AppStrings.shareProfileText(name)));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppStrings.copied)));
  }

  /// Tapping Posts or Saved selects that tab and scrolls the header away so
  /// the grid is in view, like Instagram.
  void _showTab(int index) {
    tabs.animateTo(index);
    final c = widget.scrollController;
    if (c.hasClients) {
      c.animateTo(c.position.maxScrollExtent, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser;
    final p = data.profile;
    final name = (p?.name.isNotEmpty ?? false) ? p!.name : (user?.name ?? '');
    final shop = data.shop;
    final savedTab = _hasShop ? 1 : 0;

    final stats = <Widget>[
      if (shop != null) ...[
        _Stat(
          count: data.posts.length,
          label: AppStrings.posts,
          // The grid holds at most this many, so a full grid means "or more".
          more: data.posts.length >= PostStore.profileGridLimit,
          onTap: () => _showTab(0),
        ),
        // The stored number on the shop, never counted on the fly. No tap
        // yet: there is no follower list.
        _Stat(count: shop.followers, label: AppStrings.followers),
      ],
      _Stat(count: data.following, label: AppStrings.following, onTap: () => _open(const FollowingScreen())),
      if (shop == null) _Stat(count: data.saved.length, label: AppStrings.tabSaved, onTap: () => _showTab(savedTab)),
    ];

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProfileAvatar(name: name, photoPath: p?.photoPath, radius: 42),
              const SizedBox(width: 12),
              Expanded(child: Row(children: [for (final s in stats) Expanded(child: s)])),
            ],
          ),
          const SizedBox(height: 10),
          Text(name, style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.navy)),
          if (shop != null) ...[
            if (shop.bio.isNotEmpty) Text(shop.bio, style: TextStyle(color: AppColors.textPrimary, height: 1.35)),
            if (!shop.isApproved) const Padding(padding: EdgeInsets.only(top: 6), child: _PendingChip()),
          ] else
            Text(user?.email ?? '', style: TextStyle(color: AppColors.textSecondary)),
          if (user != null && !user.emailVerified) ...[
            const SizedBox(height: 12),
            VerifyEmailBanner(onVerified: () => setState(() {})),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ProfileButton(
                  label: AppStrings.editProfile,
                  onPressed: () => _open(const ProfileSetupScreen(editing: true)),
                ),
              ),
              const SizedBox(width: 6),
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
            const SizedBox(height: 12),
            _SellCard(onTap: _openSignup),
          ],
        ],
      ),
    );

    final tabBar = TabBar(
      controller: tabs,
      labelColor: AppColors.navy,
      unselectedLabelColor: AppColors.textSecondary,
      indicatorColor: AppColors.navy,
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: AppColors.border,
      tabs: [
        if (_hasShop) Tab(icon: Icon(Icons.grid_on, semanticLabel: AppStrings.posts)),
        Tab(icon: Icon(Icons.bookmark_border, semanticLabel: AppStrings.tabSaved)),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          // The tooltip is also what screen readers say for this button.
          IconButton(
            icon: const Icon(Icons.menu),
            tooltip: AppStrings.settings,
            onPressed: () => _open(const SettingsScreen()),
          ),
        ],
      ),
      // Pull down past the top for fresh reads of everything on the tab.
      // The pull lands on the grid inside the tabs, a few scroll views deep,
      // so any vertical scroll may start it, not only the outer one.
      body: RefreshIndicator(
        notificationPredicate: (n) => n.metrics.axis == Axis.vertical,
        onRefresh: _refresh,
        child: NestedScrollView(
          // main_shell uses this for scroll to top.
          controller: widget.scrollController,
          headerSliverBuilder: (context, _) => [
            SliverToBoxAdapter(child: header),
            // The tab bar stays at the top once the header has scrolled away.
            SliverOverlapAbsorber(
              handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
              sliver: SliverPersistentHeader(pinned: true, delegate: _TabBarHeader(tabBar)),
            ),
          ],
          body: TabBarView(
            controller: tabs,
            children: [
              if (_hasShop)
                _PostGrid(
                  storageKey: 'profile-posts',
                  posts: loaded ? data.posts : null,
                  emptyIcon: Icons.photo_camera_outlined,
                  emptyTitle: AppStrings.profileNoPosts,
                  emptyHelp: AppStrings.profileNoPostsHelp,
                ),
              _PostGrid(
                storageKey: 'profile-saved',
                posts: loaded ? [for (final s in data.saved) s.post] : null, // O(saved)
                emptyIcon: Icons.bookmark_border,
                emptyTitle: AppStrings.nothingSaved,
                emptyHelp: AppStrings.profileNothingSavedHelp,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One number on the profile: the count in bold with its label under it.
/// The whole column is one tap target, at least 48 px tall, and a screen
/// reader hears it as one item with the full number.
class _Stat extends StatelessWidget {
  final int count;
  final String label;

  /// Adds "+" when the real number may be bigger than [count].
  final bool more;
  final VoidCallback? onTap;

  const _Stat({required this.count, required this.label, this.more = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final shown = '${ProfileHelpers.compactCount(count)}${more ? '+' : ''}';
    return Semantics(
      label: AppStrings.profileStat(count, label),
      button: onTap != null,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(shown,
                    maxLines: 1, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.navy)),
                Text(label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: AppColors.textPrimary)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The grey, rounded, compact button under the bio, like Instagram's. It looks
/// 36 px tall, but the tap target is padded to 48 px.
class _ProfileButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _ProfileButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.border,
        foregroundColor: AppColors.textPrimary,
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        tapTargetSize: MaterialTapTargetSize.padded,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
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
      borderRadius: BorderRadius.circular(18),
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
  const _PendingChip();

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

/// A 3 column grid of square cover photos with thin gaps, or a loading
/// spinner, or the empty message. Built lazily: only the cells on screen
/// exist, so memory is O(cells on screen), not O(posts).
class _PostGrid extends StatelessWidget {
  final String storageKey;

  /// Null while loading.
  final List<Post>? posts;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptyHelp;

  const _PostGrid({
    required this.storageKey,
    required this.posts,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyHelp,
  });

  @override
  Widget build(BuildContext context) {
    final list = posts;
    final tile = (MediaQuery.sizeOf(context).width / 3 * MediaQuery.devicePixelRatioOf(context)).round();
    return CustomScrollView(
      key: PageStorageKey<String>(storageKey),
      slivers: [
        SliverOverlapInjector(handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context)),
        if (list == null)
          const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator()))
        else if (list.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: _EmptyGrid(icon: emptyIcon, title: emptyTitle, help: emptyHelp),
          )
        else
          SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 1.5,
              crossAxisSpacing: 1.5,
            ),
            itemCount: list.length,
            itemBuilder: (context, i) => _GridCell(post: list[i], cacheWidth: tile),
          ),
      ],
    );
  }
}

/// One square cover photo, the same way the feed draws it: Post.coverBytes
/// is decoded once per post and drawn at the cell's width (cacheWidth).
class _GridCell extends StatelessWidget {
  final Post post;
  final int cacheWidth;

  const _GridCell({required this.post, required this.cacheWidth});

  @override
  Widget build(BuildContext context) {
    final bytes = post.coverBytes;
    return Semantics(
      button: true,
      label: post.title,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PostScreen(postId: post.id))),
        child: bytes == null
            ? Container(color: AppColors.blueSoft, child: Icon(Icons.checkroom, color: AppColors.blue))
            : Image.memory(bytes, fit: BoxFit.cover, cacheWidth: cacheWidth, gaplessPlayback: true),
      ),
    );
  }
}

/// Instagram's empty grid: a big outlined icon in a ring, one bold line and
/// one short grey line.
class _EmptyGrid extends StatelessWidget {
  final IconData icon;
  final String title;
  final String help;

  const _EmptyGrid({required this.icon, required this.title, required this.help});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 40, 32, 32),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.navy, width: 2)),
            child: Icon(icon, size: 44, color: AppColors.navy),
          ),
          const SizedBox(height: 16),
          Text(title,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.navy)),
          const SizedBox(height: 6),
          Text(help, textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
