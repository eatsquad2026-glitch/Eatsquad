import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../state/auth_store.dart';
import '../../state/cart_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../location/delivery_location_picker_screen.dart';
import 'branch_menu_screen.dart';

enum _RestaurantFilter { all, open, nearby }

class HomeScreen extends StatefulWidget {
  final ApiClient api;
  final AuthStore authStore;
  final CartStore cartStore;
  final void Function(
    PlatformSettingsModel settings,
    LegalDocModel privacy,
    LegalDocModel terms,
  ) onMetadataLoaded;
  final VoidCallback onOpenCartTab;

  const HomeScreen({
    super.key,
    required this.api,
    required this.authStore,
    required this.cartStore,
    required this.onMetadataLoaded,
    required this.onOpenCartTab,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Color _bg = EatsquadColors.darkBg;
  static const Color _surface = EatsquadColors.darkSurface;
  static const Color _gold = EatsquadColors.amber;

  final PageController _bannerController = PageController(viewportFraction: 0.86);
  Timer? _bannerTimer;
  int _activeBannerIndex = 0;

  bool _loading = true;
  String? _error;
  List<CityModel> _cities = [];
  String? _selectedCityId;
  List<BannerModel> _banners = [];
  List<BranchModel> _branches = [];
  PlatformSettingsModel _settings = const PlatformSettingsModel();
  _RestaurantFilter _filter = _RestaurantFilter.all;
  bool _starRatedOnly = false;
  bool _pureVegOnly = false;

  @override
  void initState() {
    super.initState();
    _selectedCityId = widget.authStore.selectedCityId;
    _fetchHome();
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _bannerController.dispose();
    super.dispose();
  }

  void _startBannerAutoScroll() {
    _bannerTimer?.cancel();
    if (_banners.length <= 1) return;
    _bannerTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || !_bannerController.hasClients || _banners.length <= 1) {
        return;
      }
      _bannerController.nextPage(
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  List<BranchModel> get _visibleBranches {
    Iterable<BranchModel> list = _branches;
    if (_starRatedOnly) {
      list = list.where((b) => b.isStarRated);
    }
    if (_pureVegOnly) {
      list = list.where((b) => b.isPureVeg);
    }
    if (_filter == _RestaurantFilter.open) {
      list = list.where((b) => b.isOpen);
    }
    final result = list.toList();
    if (_filter == _RestaurantFilter.nearby) {
      result.sort((a, b) {
        final da = a.distanceKm ?? double.infinity;
        final db = b.distanceKm ?? double.infinity;
        return da.compareTo(db);
      });
    }
    return result;
  }

  CityModel? get _currentCity {
    if (_cities.isEmpty) return null;
    for (final c in _cities) {
      if (c.id == _selectedCityId) return c;
    }
    return _cities.first;
  }

  int get _activeDeliveryCharge =>
      _currentCity?.deliveryCharge ?? _settings.defaultDeliveryCharge;

  Future<void> _fetchHome() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final params = <String, String>{};
      if (_selectedCityId != null && _selectedCityId!.isNotEmpty) {
        params['cityId'] = _selectedCityId!;
      }
      final lat = widget.authStore.latitude;
      final lng = widget.authStore.longitude;
      if (lat != null && lng != null) {
        params['lat'] = lat.toString();
        params['lng'] = lng.toString();
      }
      final query = params.isEmpty
          ? ''
          : '?${Uri(queryParameters: params).query}';

      final data = await widget.api.get('/api/public/home$query');

      final cities = ((data['cities'] as List<dynamic>?) ?? [])
          .map((e) => CityModel.fromJson(e as Map<String, dynamic>))
          .toList();
      final resolvedCityId = (data['selectedCityId'] as String?) ??
          (cities.isNotEmpty ? cities.first.id : null);
      final banners = ((data['banners'] as List<dynamic>?) ?? [])
          .map((e) => BannerModel.fromJson(e as Map<String, dynamic>))
          .toList();
      final branches = ((data['branches'] as List<dynamic>?) ?? [])
          .map((e) => BranchModel.fromJson(e as Map<String, dynamic>))
          .toList();
      final settings = PlatformSettingsModel.fromJson(
        data['settings'] as Map<String, dynamic>?,
      );

      final legalMap = data['legal'] as Map<String, dynamic>?;
      final privacy = LegalDocModel.fromJson(
        legalMap?['privacyPolicy'] as Map<String, dynamic>?,
        'Privacy Policy',
      );
      final terms = LegalDocModel.fromJson(
        legalMap?['terms'] as Map<String, dynamic>?,
        'Terms & Conditions',
      );

      if (!mounted) return;
      setState(() {
        _cities = cities;
        _selectedCityId = resolvedCityId;
        _banners = banners;
        _branches = branches;
        _settings = settings;
        _activeBannerIndex = 0;
        _loading = false;
      });
      _startBannerAutoScroll();

      if (resolvedCityId != null) {
        widget.authStore.setSelectedCity(resolvedCityId);
      }
      widget.onMetadataLoaded(settings, privacy, terms);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  void _openBranch(BranchModel branch) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BranchMenuScreen(
          api: widget.api,
          cartStore: widget.cartStore,
          branch: branch,
          cityDeliveryCharge: branch.deliveryCharge ?? _activeDeliveryCharge,
          onOpenCartTab: () {
            Navigator.of(context).pop();
            widget.onOpenCartTab();
          },
        ),
      ),
    );
  }

  void _handleBannerTap(BannerModel banner) {
    final targetId = banner.targetBranchId;
    if (targetId == null || targetId.isEmpty) return;
    for (final b in _branches) {
      if (b.id == targetId) {
        if (!b.isOpen) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${b.name} is currently closed.'),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            ),
          );
          return;
        }
        _openBranch(b);
        return;
      }
    }
  }

  Future<void> _openLocationPicker() async {
    final initLat = widget.authStore.latitude ?? 11.1085;
    final initLng = widget.authStore.longitude ?? 77.3411;

    final picked = await Navigator.of(context).push<PickedDeliveryLocation>(
      MaterialPageRoute(
        builder: (_) => DeliveryLocationPickerScreen(
          api: widget.api,
          initialLatitude: initLat,
          initialLongitude: initLng,
          initialIsCustom: widget.authStore.isCustomLocation,
        ),
      ),
    );

    if (picked == null || !mounted) return;
    widget.authStore.setLocation(
      picked.latitude,
      picked.longitude,
      label: picked.shortLabel,
      isCustom: !picked.isCurrentGps,
    );
    widget.cartStore.recalculateDeliveryCharges(
      picked.latitude,
      picked.longitude,
    );
    await _fetchHome();
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;

    if (!_loading && _settings.isAppDown) {
      return Container(
        color: _bg,
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(28, topPad + 24, 28, 28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/brand/logo-horizontal.png',
              height: 48,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
            const SizedBox(height: 40),
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: const Color(0xFF1F232C),
                shape: BoxShape.circle,
                border: Border.all(color: _gold.withValues(alpha: 0.4), width: 2),
              ),
              child: const Icon(
                Icons.pause_circle_outline_rounded,
                color: _gold,
                size: 46,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Temporarily Unavailable',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _settings.appDownMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF9CA3AF),
                fontSize: 14.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: 200,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _fetchHome,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _gold,
                  foregroundColor: const Color(0xFF0A0B0E),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text(
                  'Check Again',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      color: _bg,
      child: RefreshIndicator(
        color: _gold,
        backgroundColor: _surface,
        onRefresh: _fetchHome,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            // Dark Top Header (Logo + Headline)
            Padding(
              padding: EdgeInsets.fromLTRB(20, topPad + 14, 20, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Image.asset(
                      'assets/brand/logo-horizontal.png',
                      height: 44,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Tappable Delivering-To Bar (Current GPS or Someone Else's Location)
                  ListenableBuilder(
                    listenable: widget.authStore,
                    builder: (context, _) {
                      final isCustom = widget.authStore.isCustomLocation;
                      final locLabel = widget.authStore.deliveryLabel ??
                          'Current GPS Location';
                      return Material(
                        color: const Color(0xFF1A1E27),
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          onTap: _openLocationPicker,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isCustom
                                    ? _gold.withValues(alpha: 0.7)
                                    : const Color(0xFF2B3140),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  isCustom
                                      ? Icons.person_pin_circle_rounded
                                      : Icons.my_location_rounded,
                                  color: _gold,
                                  size: 18,
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isCustom
                                            ? 'ORDERING FOR ANOTHER LOCATION'
                                            : 'DELIVERING TO',
                                        style: const TextStyle(
                                          color: Color(0xFF9CA3AF),
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                      const SizedBox(height: 1),
                                      Text(
                                        locLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _gold.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Change',
                                        style: TextStyle(
                                          color: _gold,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      SizedBox(width: 2),
                                      Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        color: _gold,
                                        size: 15,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  RichText(
                    text: const TextSpan(
                      style: TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                        height: 1.18,
                        letterSpacing: -0.4,
                        color: Colors.white,
                      ),
                      children: [
                        TextSpan(text: 'Order from your\nfavourite restaurants '),
                        TextSpan(
                          text: 'near you',
                          style: TextStyle(color: _gold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Light Rounded Sheet Body
            Container(
              constraints: BoxConstraints(
                minHeight:
                    (MediaQuery.of(context).size.height - topPad - 170).clamp(
                  360.0,
                  double.infinity,
                ),
              ),
              decoration: const BoxDecoration(
                color: Color(0xFFF4F5F7),
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Offers For You Carousel (controlled by Main Admin)
                  if (_banners.isNotEmpty) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Offers For You',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF111827),
                            letterSpacing: -0.2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 148,
                      child: NotificationListener<ScrollNotification>(
                        onNotification: (notification) {
                          if (notification is ScrollStartNotification &&
                              notification.dragDetails != null) {
                            _bannerTimer?.cancel();
                          } else if (notification is ScrollEndNotification) {
                            _startBannerAutoScroll();
                          }
                          return false;
                        },
                        child: PageView.builder(
                          controller: _bannerController,
                          padEnds: false,
                          itemCount: _banners.length > 1 ? null : _banners.length,
                          onPageChanged: (i) =>
                              setState(() => _activeBannerIndex = i % _banners.length),
                          itemBuilder: (_, index) {
                            final banner = _banners[index % _banners.length];
                            return Padding(
                              padding: EdgeInsets.only(
                                right: _banners.length > 1 ? 12 : 0,
                              ),
                              child: GestureDetector(
                                onTap: () => _handleBannerTap(banner),
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    color: const Color(0xFF171B23),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x14000000),
                                        blurRadius: 10,
                                        offset: Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Image.network(
                                    optimizeImageUrl(
                                      banner.imageUrl,
                                      maxWidth: 1080,
                                    ),
                                    fit: BoxFit.cover,
                                    cacheWidth: 1080,
                                    gaplessPlayback: true,
                                    errorBuilder: (_, _, _) => Container(
                                      color: const Color(0xFF1F2937),
                                      alignment: Alignment.center,
                                      padding: const EdgeInsets.all(16),
                                      child: Text(
                                        banner.title,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    if (_banners.length > 1) ...[
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_banners.length, (i) {
                          final active = i == _activeBannerIndex;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: active ? 16 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: active ? _gold : const Color(0xFFD1D5DB),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          );
                        }),
                      ),
                    ],
                    const SizedBox(height: 20),
                  ],

                  // Two-Column Premium Filter Cards: Star Rated | Pure Veg
                  Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildBadgeFilterTile(
                            label: 'Star Rated',
                            subtitle: 'Top rated picks',
                            accentColor: const Color(0xFFF59E0B),
                            gradientStart: const Color(0xFFFFFBEB),
                            gradientEnd: const Color(0xFFFFFFFF),
                            activeGradientStart: const Color(0xFFFEF3C7),
                            activeGradientEnd: const Color(0xFFFFFBEB),
                            badgeRingColor: const Color(0xFFFACC15),
                            icon: Icons.star_rounded,
                            iconColor: const Color(0xFFFACC15),
                            count: _branches.where((b) => b.isStarRated).length,
                            active: _starRatedOnly,
                            onTap: () => setState(
                              () => _starRatedOnly = !_starRatedOnly,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildBadgeFilterTile(
                            label: 'Pure Veg',
                            subtitle: '100% veg hotels',
                            accentColor: const Color(0xFF16A34A),
                            gradientStart: const Color(0xFFF0FDF4),
                            gradientEnd: const Color(0xFFFFFFFF),
                            activeGradientStart: const Color(0xFFDCFCE7),
                            activeGradientEnd: const Color(0xFFF0FDF4),
                            badgeRingColor: const Color(0xFF4ADE80),
                            icon: Icons.eco_rounded,
                            iconColor: const Color(0xFF4ADE80),
                            count: _branches.where((b) => b.isPureVeg).length,
                            active: _pureVegOnly,
                            onTap: () => setState(
                              () => _pureVegOnly = !_pureVegOnly,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Popular Restaurants Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Popular Restaurants',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                          letterSpacing: -0.2,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_visibleBranches.length} ${_visibleBranches.length == 1 ? 'Hotel' : 'Hotels'}',
                          style: const TextStyle(
                            color: Color(0xFFB45309),
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Filter Chips: All | Open | Nearby
                  Row(
                    children: [
                      _buildFilterChip('All', _RestaurantFilter.all),
                      const SizedBox(width: 8),
                      _buildFilterChip('Open', _RestaurantFilter.open),
                      const SizedBox(width: 8),
                      _buildFilterChip('Nearby', _RestaurantFilter.nearby),
                    ],
                  ),
                  const SizedBox(height: 14),

                  if (_loading)
                    const SizedBox(
                      height: 220,
                      child: Center(
                        child: CircularProgressIndicator(color: _gold),
                      ),
                    )
                  else if (_error != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.wifi_off_rounded,
                            size: 36,
                            color: Color(0xFF6B7280),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF4B5563),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _fetchHome,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    )
                  else if (_visibleBranches.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 34,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.storefront_outlined,
                            size: 38,
                            color: Color(0xFF9CA3AF),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _filter == _RestaurantFilter.open
                                ? 'No open restaurants right now'
                                : 'No restaurants available',
                            style: const TextStyle(
                              color: Color(0xFF111827),
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _filter == _RestaurantFilter.open
                                ? 'Switch to All to see closed shops and their timings.'
                                : 'Restaurants will appear here once active.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ..._visibleBranches.map(_buildHorizontalRestaurantCard),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBadgeFilterTile({
    required String label,
    required String subtitle,
    required Color accentColor,
    required Color gradientStart,
    required Color gradientEnd,
    required Color activeGradientStart,
    required Color activeGradientEnd,
    required Color badgeRingColor,
    required IconData icon,
    required Color iconColor,
    required int count,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: active
                  ? [activeGradientStart, activeGradientEnd]
                  : [gradientStart, gradientEnd],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: active
                  ? accentColor
                  : accentColor.withValues(alpha: 0.28),
              width: active ? 2 : 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: active
                    ? accentColor.withValues(alpha: 0.24)
                    : const Color(0x0D000000),
                blurRadius: active ? 14 : 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF1F232C), Color(0xFF0A0B0E)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: badgeRingColor.withValues(alpha: active ? 0.95 : 0.65),
                    width: active ? 1.8 : 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: badgeRingColor.withValues(alpha: active ? 0.35 : 0.16),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                              letterSpacing: -0.2,
                              height: 1.15,
                            ),
                          ),
                        ),
                        if (active)
                          Icon(
                            Icons.check_circle_rounded,
                            size: 16,
                            color: accentColor,
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: active
                                  ? accentColor.withValues(alpha: 0.9)
                                  : const Color(0xFF6B7280),
                              height: 1.1,
                            ),
                          ),
                        ),
                        if (!active && count > 0) ...[
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5.5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '$count',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: accentColor,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, _RestaurantFilter value) {
    final active = _filter == value;
    return GestureDetector(
      onTap: () => setState(() => _filter = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF111827) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? const Color(0xFF111827) : const Color(0xFFE5E7EB),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? _gold : const Color(0xFF4B5563),
            fontSize: 13,
            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ),
    );
  }

  static const ColorFilter _grayscaleFilter = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0,      0,      0,      1, 0,
  ]);

  Widget _buildHorizontalRestaurantCard(BranchModel branch) {
    final isClosed = !branch.isOpen;
    final subtitle = (branch.description != null &&
            branch.description!.trim().isNotEmpty)
        ? branch.description!.trim()
        : branch.address;

    final cardContent = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isClosed ? const Color(0xFFF3F4F6) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: isClosed
            ? null
            : const [
                BoxShadow(
                  color: Color(0x0F000000),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
      ),
      child: Row(
        children: [
          // Left: Bigger Framed Shop Logo
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: const Color(0xFF0A0B0E),
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.all(6),
            clipBehavior: Clip.antiAlias,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: (branch.imageUrl != null &&
                      branch.imageUrl!.trim().isNotEmpty)
                  ? Image.network(
                      optimizeImageUrl(branch.imageUrl!, maxWidth: 240),
                      cacheWidth: 240,
                      gaplessPlayback: true,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Image.asset(
                        'assets/home/hero_biryani.jpg',
                        cacheWidth: 240,
                        fit: BoxFit.cover,
                      ),
                    )
                  : Image.asset(
                      'assets/home/hero_biryani.jpg',
                      cacheWidth: 240,
                      fit: BoxFit.cover,
                    ),
            ),
          ),
          const SizedBox(width: 16),

          // Right: Name, Timing/Subtitle, Open/Closed Status
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  branch.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18.5,
                    fontWeight: FontWeight.w800,
                    color: isClosed
                        ? const Color(0xFF6B7280)
                        : const Color(0xFF111827),
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF6B7280),
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: isClosed
                            ? const Color(0xFF9CA3AF)
                            : const Color(0xFF16A34A),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isClosed ? 'Closed' : 'Open',
                      style: TextStyle(
                        color: isClosed
                            ? const Color(0xFF6B7280)
                            : const Color(0xFF15803D),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (!isClosed) ...[
            const SizedBox(width: 8),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: Color(0xFFB45309),
            ),
          ],
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: isClosed
              ? () {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${branch.name} is currently closed.'),
                      behavior: SnackBarBehavior.floating,
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              : () => _openBranch(branch),
          child: isClosed
              ? ColorFiltered(
                  colorFilter: _grayscaleFilter,
                  child: Opacity(opacity: 0.6, child: cardContent),
                )
              : cardContent,
        ),
      ),
    );
  }
}
