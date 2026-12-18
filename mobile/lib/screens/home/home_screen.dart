import 'package:material_ui/material_ui.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../state/auth_store.dart';
import '../../state/cart_store.dart';
import '../../theme/app_theme.dart';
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
  static const Color _border = EatsquadColors.border;
  static const Color _gold = EatsquadColors.amber;

  bool _loading = true;
  String? _error;
  List<CityModel> _cities = [];
  String? _selectedCityId;
  List<BranchModel> _branches = [];
  PlatformSettingsModel _settings = const PlatformSettingsModel();
  _RestaurantFilter _filter = _RestaurantFilter.all;

  List<BranchModel> get _visibleBranches {
    if (_filter == _RestaurantFilter.open) {
      return _branches.where((b) => b.isOpen).toList();
    }
    if (_filter == _RestaurantFilter.nearby) {
      final sorted = List<BranchModel>.from(_branches);
      sorted.sort((a, b) {
        final da = a.distanceKm ?? double.infinity;
        final db = b.distanceKm ?? double.infinity;
        return da.compareTo(db);
      });
      return sorted;
    }
    return _branches;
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

  String get _firstName {
    final full = widget.authStore.user?.name.trim() ?? '';
    if (full.isEmpty) return '';
    return full.split(RegExp(r'\s+')).first;
  }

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

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;

    return Container(
      color: _bg,
      child: RefreshIndicator(
        color: _gold,
        backgroundColor: _surface,
        onRefresh: _fetchHome,
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, topPad + 14, 16, 24),
          children: [
            // Centered Brand Logo
            Center(
              child: Image.asset(
                'assets/brand/logo-horizontal.png',
                height: 48,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
              ),
            ),
            const SizedBox(height: 18),

            // Spacious Hero Showcase Card
            Container(
              height: 204,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: _border),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF14171E),
                    Color(0xFF181510),
                    Color(0xFF0E1015),
                  ],
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  Positioned(
                    right: -24,
                    top: -20,
                    bottom: -20,
                    width: 220,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0.1, 0.05),
                          radius: 0.72,
                          colors: [
                            _gold.withValues(alpha: 0.36),
                            const Color(0xFFF59E0B).withValues(alpha: 0.12),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: -12,
                    top: -4,
                    bottom: -8,
                    width: 196,
                    child: ShaderMask(
                      shaderCallback: (bounds) => const RadialGradient(
                        center: Alignment(0.15, 0.05),
                        radius: 0.62,
                        colors: [Colors.white, Colors.white, Colors.transparent],
                        stops: [0.0, 0.62, 1.0],
                      ).createShader(bounds),
                      blendMode: BlendMode.dstIn,
                      child: Image.asset(
                        'assets/home/hero_biryani.jpg',
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.high,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 18,
                    right: 162,
                    top: 20,
                    bottom: 18,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _firstName.isNotEmpty
                              ? 'Hello, $_firstName'
                              : 'Welcome back',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFE5E7EB),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        RichText(
                          text: const TextSpan(
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              height: 1.15,
                              letterSpacing: -0.3,
                              color: Colors.white,
                            ),
                            children: [
                              TextSpan(text: 'What would you\nlike to '),
                              TextSpan(
                                text: 'eat today?',
                                style: TextStyle(color: _gold),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Fresh flavors delivered\nhot to your door.',
                          style: TextStyle(
                            color: Color(0xFF9CA3AF),
                            fontSize: 12,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Popular Restaurants Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Popular Restaurants',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  '${_visibleBranches.length} ${_visibleBranches.length == 1 ? 'Place' : 'Places'}',
                  style: const TextStyle(
                    color: _gold,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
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

            // Single-row Restaurant Cards (1 item per row)
            if (_loading)
              const SizedBox(
                height: 160,
                child: Center(child: CircularProgressIndicator(color: _gold)),
              )
            else if (_error != null)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _border),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.wifi_off_rounded,
                      size: 36,
                      color: Color(0xFF9CA3AF),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF9CA3AF),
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 32,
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
                      size: 38,
                      color: Color(0xFF9CA3AF),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _filter == _RestaurantFilter.open
                          ? 'No open restaurants right now'
                          : 'No restaurants available',
                      style: const TextStyle(
                        color: Colors.white,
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
                        color: Color(0xFF9CA3AF),
                      ),
                    ),
                  ],
                ),
              )
            else
              ..._visibleBranches.map(_buildSingleRowRestaurantCard),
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
          color: active ? _gold : _surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? _gold : _border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? const Color(0xFF0A0B0E) : const Color(0xFFD1D5DB),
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

  Widget _buildSingleRowRestaurantCard(BranchModel branch) {
    final isClosed = !branch.isOpen;
    final subtitle = (branch.description != null &&
            branch.description!.trim().isNotEmpty)
        ? branch.description!.trim()
        : branch.address;

    final cardContent = Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isClosed ? const Color(0xFF1E222A) : _border,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isClosed
              ? const [Color(0xFF111318), Color(0xFF0D0F13)]
              : const [Color(0xFF171B23), Color(0xFF12151B)],
        ),
        boxShadow: isClosed
            ? null
            : const [
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Framed Logo Box (grayscale when closed)
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              color: const Color(0xFF0A0B0E),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isClosed
                    ? const Color(0xFF262A33)
                    : _gold.withValues(alpha: 0.28),
                width: 1,
              ),
            ),
            padding: const EdgeInsets.all(8),
            clipBehavior: Clip.antiAlias,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: (branch.imageUrl != null &&
                      branch.imageUrl!.trim().isNotEmpty)
                  ? Image.network(
                      branch.imageUrl!,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                      errorBuilder: (_, _, _) => Image.asset(
                        'assets/home/hero_biryani.jpg',
                        fit: BoxFit.cover,
                      ),
                    )
                  : Image.asset(
                      'assets/home/hero_biryani.jpg',
                      fit: BoxFit.cover,
                    ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  branch.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: isClosed ? const Color(0xFF9CA3AF) : Colors.white,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.schedule_rounded,
                        size: 14,
                        color: isClosed ? const Color(0xFF6B7280) : _gold,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: isClosed
                              ? const Color(0xFF6B7280)
                              : const Color(0xFF9CA3AF),
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: isClosed
                            ? const Color(0xFF6B7280)
                            : const Color(0xFF22C55E),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isClosed ? 'Closed' : 'Open',
                      style: TextStyle(
                        color: isClosed
                            ? const Color(0xFF9CA3AF)
                            : const Color(0xFFE5E7EB),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    if (!isClosed)
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 15,
                        color: _gold.withValues(alpha: 0.85),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: _surface,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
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
                  child: Opacity(opacity: 0.55, child: cardContent),
                )
              : cardContent,
        ),
      ),
    );
  }
}
