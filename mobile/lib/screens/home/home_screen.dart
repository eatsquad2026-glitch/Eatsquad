import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../state/auth_store.dart';
import '../../state/cart_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'branch_menu_screen.dart';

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
  static const Color _elevated = EatsquadColors.darkElevated;
  static const Color _border = EatsquadColors.border;
  static const Color _gold = EatsquadColors.amber;

  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  bool _loading = true;
  String? _error;
  List<CityModel> _cities = [];
  String? _selectedCityId;
  List<BranchModel> _branches = [];
  PlatformSettingsModel _settings = const PlatformSettingsModel();
  final Set<String> _favoriteBranchIds = {};

  @override
  void initState() {
    super.initState();
    _selectedCityId = widget.authStore.selectedCityId;
    _fetchHome();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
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

  String get _firstName {
    final full = widget.authStore.user?.name.trim() ?? '';
    if (full.isEmpty) return '';
    return full.split(RegExp(r'\s+')).first;
  }

  bool get _anyBranchOpen => _branches.any((b) => b.isOpen);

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
      if (_searchCtrl.text.trim().isNotEmpty) {
        params['search'] = _searchCtrl.text.trim();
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

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _fetchHome);
  }

  void _openBranch(BranchModel branch) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BranchMenuScreen(
          api: widget.api,
          cartStore: widget.cartStore,
          branch: branch,
          cityDeliveryCharge: _activeDeliveryCharge,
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

    return Container(
      color: _bg,
      child: Column(
        children: [
          // Top Bar + Balanced 2-Line Header + Search Bar
          Container(
            padding: EdgeInsets.fromLTRB(16, topPad + 10, 16, 14),
            decoration: const BoxDecoration(
              color: _bg,
              border: Border(bottom: BorderSide(color: Color(0x0DFFFFFF))),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Image.asset(
                      'assets/brand/logo-horizontal.png',
                      height: 32,
                      fit: BoxFit.contain,
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('No new notifications right now.'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _elevated,
                          shape: BoxShape.circle,
                          border: Border.all(color: _border),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            const Icon(
                              Icons.notifications_none_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            Positioned(
                              top: 9,
                              right: 10,
                              child: Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: _gold,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Balanced 2-line greeting + live status pill
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        _firstName.isNotEmpty
                            ? 'Hello, $_firstName'
                            : 'Hello there',
                        style: const TextStyle(
                          color: Color(0xFF9CA3AF),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _elevated,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: _anyBranchOpen || _loading
                                  ? const Color(0xFF34D399)
                                  : const Color(0xFF9CA3AF),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _anyBranchOpen || _loading
                                ? 'Open Now'
                                : 'Closed',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'What would you like to eat?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 14),

                // Search Field
                SizedBox(
                  height: 48,
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: _onSearchChanged,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    cursorColor: _gold,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: _elevated,
                      hintText: 'Search restaurants, biryani, burgers...',
                      hintStyle: const TextStyle(
                        color: Color(0xFF9CA3AF),
                        fontSize: 13.5,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: Colors.white70,
                        size: 20,
                      ),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchCtrl.clear();
                                _fetchHome();
                              },
                              icon: const Icon(
                                Icons.close_rounded,
                                color: Colors.white60,
                                size: 18,
                              ),
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: _border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: _border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: _gold, width: 1.2),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Popular Restaurants List
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: _gold))
                : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.wifi_off_rounded,
                            size: 42,
                            color: Color(0xFF9CA3AF),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF9CA3AF),
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _fetchHome,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    color: _gold,
                    backgroundColor: _surface,
                    onRefresh: _fetchHome,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Popular Restaurants',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                if (_searchCtrl.text.isNotEmpty) {
                                  _searchCtrl.clear();
                                  _fetchHome();
                                }
                              },
                              child: Row(
                                children: [
                                  Text(
                                    _searchCtrl.text.isNotEmpty
                                        ? 'See All'
                                        : '${_branches.length} ${_branches.length == 1 ? 'Place' : 'Places'}',
                                    style: const TextStyle(
                                      color: _gold,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    color: _gold,
                                    size: 16,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        if (_branches.isEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 36,
                            ),
                            decoration: BoxDecoration(
                              color: _surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: _border),
                            ),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.storefront_outlined,
                                  size: 40,
                                  color: Color(0xFF9CA3AF),
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'No restaurants found',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _searchCtrl.text.isNotEmpty
                                      ? 'Try a different search keyword.'
                                      : 'Restaurants will appear here once active.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: Color(0xFF9CA3AF),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ..._branches.map(_buildRestaurantCard),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildRestaurantCard(BranchModel branch) {
    final isFav = _favoriteBranchIds.contains(branch.id);
    final subtitle = (branch.description != null &&
            branch.description!.trim().isNotEmpty)
        ? branch.description!.trim()
        : branch.address;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openBranch(branch),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _border),
            ),
            child: Row(
              children: [
                Stack(
                  children: [
                    NetworkThumb(
                      url: branch.imageUrl,
                      width: 92,
                      height: 82,
                      fallbackIcon: Icons.restaurant_rounded,
                      borderRadius: 12,
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            if (isFav) {
                              _favoriteBranchIds.remove(branch.id);
                            } else {
                              _favoriteBranchIds.add(branch.id);
                            }
                          });
                        },
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: const BoxDecoration(
                            color: Color(0xB30A0B0E),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isFav
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 14,
                            color: isFav ? const Color(0xFFEF4444) : Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        branch.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF9CA3AF),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: branch.isOpen
                                  ? const Color(0x2610B981)
                                  : const Color(0x2694A3B8),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              branch.isOpen ? 'Open' : 'Closed',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: branch.isOpen
                                    ? const Color(0xFF34D399)
                                    : const Color(0xFF9CA3AF),
                              ),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _elevated,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _gold.withValues(alpha: 0.7),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.delivery_dining_rounded,
                                  size: 13,
                                  color: _gold,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '₹$_activeDeliveryCharge',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
