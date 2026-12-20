import 'package:material_ui/material_ui.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../state/auth_store.dart';
import '../../state/cart_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'branch_menu_screen.dart';

enum _RestaurantFilter { all, open, nearby }

class _FoodCategory {
  final String id;
  final String label;
  final String asset;
  final List<String> keywords;

  const _FoodCategory({
    required this.id,
    required this.label,
    required this.asset,
    required this.keywords,
  });
}

const List<_FoodCategory> _homeCategories = [
  _FoodCategory(
    id: 'biryani',
    label: 'Biryani',
    asset: 'assets/home/cat_biryani.jpg',
    keywords: ['biryani', 'briyani', 'biriyani', 'pulao'],
  ),
  _FoodCategory(
    id: 'grill',
    label: 'Grill',
    asset: 'assets/home/banner_burger.jpg',
    keywords: ['grill', 'tandoori', 'tikka', 'bbq', 'kebab', 'alfaham'],
  ),
  _FoodCategory(
    id: 'parotta',
    label: 'Parotta',
    asset: 'assets/home/cat_indian.jpg',
    keywords: ['parota', 'parotta', 'dosa', 'dosai', 'roti', 'naan', 'chapathi', 'idly', 'idli'],
  ),
  _FoodCategory(
    id: 'gravy',
    label: 'Gravy',
    asset: 'assets/home/hero_biryani.jpg',
    keywords: ['gravy', 'masala', 'curry', 'kulambu', 'korma', 'butter chicken'],
  ),
  _FoodCategory(
    id: 'rice',
    label: 'Fried Rice',
    asset: 'assets/home/cat_pizza.jpg',
    keywords: ['fried rice', 'noodles', 'schezwan', 'chilli'],
  ),
  _FoodCategory(
    id: 'fry',
    label: 'Starters',
    asset: 'assets/home/cat_burgers.jpg',
    keywords: ['fry', '65', 'roast', 'pepper', 'lollipop', 'wings'],
  ),
];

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

  bool _loading = true;
  String? _error;
  List<CityModel> _cities = [];
  String? _selectedCityId;
  List<BranchModel> _branches = [];
  PlatformSettingsModel _settings = const PlatformSettingsModel();
  _RestaurantFilter _filter = _RestaurantFilter.all;
  String? _selectedCategoryId;

  _FoodCategory? get _selectedCategory {
    if (_selectedCategoryId == null) return null;
    for (final c in _homeCategories) {
      if (c.id == _selectedCategoryId) return c;
    }
    return null;
  }

  List<BranchModel> get _visibleBranches {
    Iterable<BranchModel> list = _branches;
    if (_selectedCategoryId != null &&
        _branches.any((b) => b.matchedCategories.isNotEmpty)) {
      list = list.where(
        (b) => b.matchedCategories.contains(_selectedCategoryId),
      );
    }
    if (_filter == _RestaurantFilter.open) {
      return list.where((b) => b.isOpen).toList();
    }
    if (_filter == _RestaurantFilter.nearby) {
      final sorted = List<BranchModel>.from(list);
      sorted.sort((a, b) {
        final da = a.distanceKm ?? double.infinity;
        final db = b.distanceKm ?? double.infinity;
        return da.compareTo(db);
      });
      return sorted;
    }
    return list.toList();
  }

  @override
  void initState() {
    super.initState();
    _selectedCityId = widget.authStore.selectedCityId;
    _fetchHome();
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
        _branches = branches;
        _settings = settings;
        _loading = false;
      });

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
    final activeCategory = _selectedCategory;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BranchMenuScreen(
          api: widget.api,
          cartStore: widget.cartStore,
          branch: branch,
          cityDeliveryCharge: branch.deliveryCharge ?? _activeDeliveryCharge,
          initialCategoryLabel: activeCategory?.label,
          initialCategoryKeywords: activeCategory?.keywords,
          onOpenCartTab: () {
            Navigator.of(context).pop();
            widget.onOpenCartTab();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    final cityName = _currentCity?.name.trim().isNotEmpty == true
        ? _currentCity!.name.trim()
        : 'your city';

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
            // Dark Top Header (Logo + Headline, no search bar)
            Padding(
              padding: EdgeInsets.fromLTRB(20, topPad + 14, 20, 24),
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
                  const SizedBox(height: 22),
                  RichText(
                    text: TextSpan(
                      style: const TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                        height: 1.18,
                        letterSpacing: -0.4,
                        color: Colors.white,
                      ),
                      children: [
                        const TextSpan(
                          text: 'Order from your\nfavourite restaurant in ',
                        ),
                        TextSpan(
                          text: cityName,
                          style: const TextStyle(color: _gold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // White/Light Rounded Sheet Body with 2-Column Restaurant Cards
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
                  const Text(
                    "What's on your mind?",
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 100,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _homeCategories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 14),
                      itemBuilder: (_, index) {
                        final cat = _homeCategories[index];
                        final selected = _selectedCategoryId == cat.id;
                        return GestureDetector(
                          onTap: () {
                            final hasLocalCatData = _branches.any(
                              (b) => b.matchedCategories.isNotEmpty,
                            );
                            setState(() {
                              _selectedCategoryId = selected ? null : cat.id;
                            });
                            if (!hasLocalCatData) {
                              _fetchHome();
                            }
                          },
                          child: SizedBox(
                            width: 72,
                            child: Column(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  width: 68,
                                  height: 68,
                                  padding: const EdgeInsets.all(2.5),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: selected
                                          ? _gold
                                          : const Color(0xFFE5E7EB),
                                      width: selected ? 2.5 : 1.2,
                                    ),
                                    color: Colors.white,
                                    boxShadow: selected
                                        ? [
                                            BoxShadow(
                                              color: _gold.withValues(
                                                alpha: 0.35,
                                              ),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: ClipOval(
                                    child: Image.asset(
                                      cat.asset,
                                      cacheWidth: 160,
                                      fit: BoxFit.cover,
                                      filterQuality: FilterQuality.medium,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  cat.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: selected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: selected
                                        ? const Color(0xFF111827)
                                        : const Color(0xFF4B5563),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 18),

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
                          '${_visibleBranches.length} ${_visibleBranches.length == 1 ? 'Place' : 'Places'}',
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
                  const SizedBox(height: 16),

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
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _visibleBranches.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 14,
                        childAspectRatio: 0.78,
                      ),
                      itemBuilder: (_, index) =>
                          _buildGridRestaurantCard(_visibleBranches[index]),
                    ),
                ],
              ),
            ),
          ],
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
            fontSize: 12.5,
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

  Widget _buildGridRestaurantCard(BranchModel branch) {
    final isClosed = !branch.isOpen;
    final subtitle = (branch.description != null &&
            branch.description!.trim().isNotEmpty)
        ? branch.description!.trim()
        : branch.address;

    final cardContent = Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isClosed ? const Color(0xFFF3F4F6) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isClosed ? const Color(0xFFE5E7EB) : const Color(0xFFE5E7EB),
        ),
        boxShadow: isClosed
            ? null
            : const [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Restaurant Brand Logo / Photo
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFF0F1F4)),
              ),
              padding: const EdgeInsets.all(8),
              clipBehavior: Clip.antiAlias,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: (branch.imageUrl != null &&
                        branch.imageUrl!.trim().isNotEmpty)
                    ? Image.network(
                        optimizeImageUrl(branch.imageUrl!, maxWidth: 320),
                        cacheWidth: 320,
                        gaplessPlayback: true,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                        errorBuilder: (_, _, _) => Image.asset(
                          'assets/home/hero_biryani.jpg',
                          cacheWidth: 320,
                          fit: BoxFit.cover,
                        ),
                      )
                    : Image.asset(
                        'assets/home/hero_biryani.jpg',
                        cacheWidth: 320,
                        fit: BoxFit.cover,
                      ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            branch.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: isClosed ? const Color(0xFF6B7280) : const Color(0xFF111827),
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              color: Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: isClosed
                      ? const Color(0xFF9CA3AF)
                      : const Color(0xFF16A34A),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                isClosed ? 'Closed' : 'Open',
                style: TextStyle(
                  color: isClosed
                      ? const Color(0xFF6B7280)
                      : const Color(0xFF15803D),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              if (!isClosed)
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 13,
                  color: Color(0xFFB45309),
                ),
            ],
          ),
        ],
      ),
    );

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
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
    );
  }
}
