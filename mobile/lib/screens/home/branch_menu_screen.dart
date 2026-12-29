import 'package:material_ui/material_ui.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../state/cart_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';

class _MenuCategoryRule {
  final String id;
  final String label;
  final List<String> keywords;
  final IconData fallbackIcon;

  const _MenuCategoryRule({
    required this.id,
    required this.label,
    required this.keywords,
    required this.fallbackIcon,
  });
}

class _MenuCategoryGroup {
  final String id;
  final String label;
  final List<MenuItemModel> items;
  final String? previewImageUrl;
  final IconData fallbackIcon;

  const _MenuCategoryGroup({
    required this.id,
    required this.label,
    required this.items,
    required this.previewImageUrl,
    required this.fallbackIcon,
  });
}

const List<_MenuCategoryRule> _kCategoryRules = [
  _MenuCategoryRule(
    id: 'biryani',
    label: 'Biryani',
    keywords: ['biryani', 'briyani', 'biriyani', 'pulao', 'mandi', 'kushka'],
    fallbackIcon: Icons.rice_bowl_rounded,
  ),
  _MenuCategoryRule(
    id: 'starters',
    label: 'Starters',
    keywords: [
      '65',
      'chilly',
      'chilli',
      'manchurian',
      'lollipop',
      'wings',
      'tikka',
      'kebab',
      'tandoori',
      'grill',
      'alfaham',
      'shawarma',
      'roast',
      'pepper',
      'dry',
      'andra',
      'andhra',
      'babycorn',
      'baby corn',
      'gobi',
      'paneer',
      'dragon',
      'majestic',
      'crispy',
      'pakoda',
      'bajji',
      'fry',
    ],
    fallbackIcon: Icons.local_fire_department_rounded,
  ),
  _MenuCategoryRule(
    id: 'parotta',
    label: 'Parotta',
    keywords: [
      'parotta',
      'parota',
      'porotta',
      'dosa',
      'dosai',
      'idly',
      'idli',
      'naan',
      'roti',
      'kulcha',
      'chapathi',
      'chapati',
      'uthappam',
      'appam',
      'kothu',
    ],
    fallbackIcon: Icons.bakery_dining_rounded,
  ),
  _MenuCategoryRule(
    id: 'rice',
    label: 'Rice & Noodles',
    keywords: ['fried rice', 'noodles', 'schezwan', 'rice', 'meals', 'thali', 'combo'],
    fallbackIcon: Icons.ramen_dining_rounded,
  ),
  _MenuCategoryRule(
    id: 'gravy',
    label: 'Gravy',
    keywords: [
      'gravy',
      'masala',
      'curry',
      'kulambu',
      'kuzhambu',
      'kurma',
      'korma',
      'butter',
      'kadai',
      'chettinad',
      'chukka',
      'varuval',
      'soup',
    ],
    fallbackIcon: Icons.soup_kitchen_rounded,
  ),
  _MenuCategoryRule(
    id: 'seafood',
    label: 'Seafood',
    keywords: ['fish', 'prawn', 'crab', 'squid', 'vanjaram', 'nethili'],
    fallbackIcon: Icons.set_meal_rounded,
  ),
  _MenuCategoryRule(
    id: 'drinks',
    label: 'Drinks & Sweet',
    keywords: [
      'payasam',
      'juice',
      'shake',
      'lassi',
      'soda',
      'tea',
      'coffee',
      'ice cream',
      'dessert',
      'gulab',
      'halwa',
      'falooda',
      'mojito',
      'lime',
      'water',
      'coke',
      'pepsi',
      'sprite',
      'drink',
      'milk',
    ],
    fallbackIcon: Icons.local_cafe_rounded,
  ),
];

class BranchMenuScreen extends StatefulWidget {
  final ApiClient api;
  final CartStore cartStore;
  final BranchModel branch;
  final int cityDeliveryCharge;
  final VoidCallback onOpenCartTab;
  final String? initialCategoryLabel;
  final List<String>? initialCategoryKeywords;

  const BranchMenuScreen({
    super.key,
    required this.api,
    required this.cartStore,
    required this.branch,
    required this.cityDeliveryCharge,
    required this.onOpenCartTab,
    this.initialCategoryLabel,
    this.initialCategoryKeywords,
  });

  @override
  State<BranchMenuScreen> createState() => _BranchMenuScreenState();
}

class _BranchMenuScreenState extends State<BranchMenuScreen> {
  static final Map<String, List<MenuItemModel>> _menuCache = {};
  static final Map<String, BranchModel> _branchCache = {};
  static final Map<String, List<CategoryModel>> _categoriesCache = {};

  final TextEditingController _searchController = TextEditingController();

  bool _loading = true;
  String? _error;

  BranchModel? _fullBranch;
  List<CategoryModel> _branchCategories = [];
  List<MenuItemModel> _items = [];
  bool _applyCategoryFilter = true;
  String _selectedCategoryId = 'all';
  bool _searchOpen = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    final cachedItems = _menuCache[widget.branch.id];
    _fullBranch = _branchCache[widget.branch.id] ?? widget.branch;
    _branchCategories = _categoriesCache[widget.branch.id] ?? const [];
    if (cachedItems != null) {
      _items = cachedItems;
      _loading = false;
    }
    _applyCategoryFilter = widget.initialCategoryKeywords != null &&
        widget.initialCategoryKeywords!.isNotEmpty;
    _loadMenu(silent: cachedItems != null);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMenu({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final data = await widget.api.get(
        '/api/public/branches/${widget.branch.id}/menu',
      );
      final branch = BranchModel.fromJson(
        data['branch'] as Map<String, dynamic>,
      );
      final categories = ((data['categories'] as List<dynamic>?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(CategoryModel.fromJson)
          .toList();
      final items = ((data['menuItems'] as List<dynamic>?) ?? [])
          .map((e) => MenuItemModel.fromJson(e as Map<String, dynamic>))
          .toList();

      _branchCache[widget.branch.id] = branch;
      _categoriesCache[widget.branch.id] = categories;
      _menuCache[widget.branch.id] = items;

      if (!mounted) return;
      setState(() {
        _fullBranch = branch;
        _branchCategories = categories;
        _items = items;
        _loading = false;
      });
    } catch (e) {
      if (mounted && !silent) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  String? _firstValidImage(List<MenuItemModel> list) {
    for (final item in list) {
      final url = item.imageUrl?.trim() ?? '';
      if (url.isNotEmpty && !url.contains('default_image.png')) {
        return url;
      }
    }
    return null;
  }

  List<MenuItemModel> get _baseFilteredItems {
    var list = _items;
    final keywords = widget.initialCategoryKeywords;
    if (_applyCategoryFilter && keywords != null && keywords.isNotEmpty) {
      list = list.where((item) {
        final lower = item.name.toLowerCase();
        return keywords.any((k) => lower.contains(k));
      }).toList();
    }
    final q = _searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where((item) {
        final nameMatch = item.name.toLowerCase().contains(q);
        final descMatch = item.description?.toLowerCase().contains(q) ?? false;
        final catMatch = item.categoryName.toLowerCase().contains(q);
        return nameMatch || descMatch || catMatch;
      }).toList();
    }
    return list;
  }

  String _normalizeCategoryKey(String raw) =>
      raw.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  IconData _iconForCategoryName(String name) {
    final lower = name.toLowerCase();
    final norm = _normalizeCategoryKey(name);
    if (norm.contains('seafood') ||
        lower.contains('fish') ||
        lower.contains('prawn') ||
        lower.contains('crab')) {
      return Icons.set_meal_rounded;
    }
    if (lower.contains('sweet') ||
        lower.contains('dessert') ||
        lower.contains('cake') ||
        lower.contains('ice cream') ||
        lower.contains('bakery') ||
        lower.contains('payasam') ||
        lower.contains('halwa')) {
      return Icons.cake_rounded;
    }
    if (lower.contains('sandwich') ||
        lower.contains('burger') ||
        lower.contains('shawarma') ||
        lower.contains('roll') ||
        lower.contains('wrap') ||
        lower.contains('toast') ||
        lower.contains('snack')) {
      return Icons.lunch_dining_rounded;
    }
    if (lower.contains('pizza') || lower.contains('pasta')) {
      return Icons.local_pizza_rounded;
    }
    if (lower.contains('biryani') ||
        lower.contains('briyani') ||
        lower.contains('pulao') ||
        lower.contains('mandi')) {
      return Icons.rice_bowl_rounded;
    }
    if (lower.contains('starter') ||
        lower.contains('tandoori') ||
        lower.contains('grill') ||
        lower.contains('fry') ||
        lower.contains('kebab') ||
        lower.contains('65')) {
      return Icons.local_fire_department_rounded;
    }
    if (lower.contains('parotta') ||
        lower.contains('dosa') ||
        lower.contains('idli') ||
        lower.contains('idly') ||
        lower.contains('roti') ||
        lower.contains('naan') ||
        lower.contains('tiffin') ||
        lower.contains('breakfast')) {
      return Icons.bakery_dining_rounded;
    }
    if (lower.contains('meal') ||
        lower.contains('thali') ||
        lower.contains('combo') ||
        lower.contains('lunch')) {
      return Icons.dinner_dining_rounded;
    }
    if (lower.contains('rice') ||
        lower.contains('noodle') ||
        lower.contains('chinese')) {
      return Icons.ramen_dining_rounded;
    }
    if (lower.contains('gravy') ||
        lower.contains('curry') ||
        lower.contains('masala') ||
        lower.contains('soup')) {
      return Icons.soup_kitchen_rounded;
    }
    if (lower.contains('drink') ||
        lower.contains('juice') ||
        lower.contains('shake') ||
        lower.contains('tea') ||
        lower.contains('coffee') ||
        lower.contains('beverage') ||
        lower.contains('mojito')) {
      return Icons.local_cafe_rounded;
    }
    return Icons.restaurant_menu_rounded;
  }

  List<_MenuCategoryGroup> _buildCategories(List<MenuItemModel> source) {
    // 1. Register hotel's explicit categories first (preserving branch sortOrder, then item order)
    final explicitOrder = <String>[];
    final explicitLabels = <String, String>{};
    final explicitBuckets = <String, List<MenuItemModel>>{};
    final normToExplicitKey = <String, String>{};

    void registerExplicitCategory(String rawName) {
      final trimmed = rawName.trim();
      if (trimmed.isEmpty) return;
      final lower = trimmed.toLowerCase();
      if (lower == 'specials') return;
      final key = 'cat:$lower';
      if (!explicitLabels.containsKey(key)) {
        explicitOrder.add(key);
        explicitLabels[key] = trimmed;
        final norm = _normalizeCategoryKey(trimmed);
        if (norm.isNotEmpty) {
          normToExplicitKey.putIfAbsent(norm, () => key);
        }
      }
    }

    for (final c in _branchCategories) {
      registerExplicitCategory(c.name);
    }
    for (final item in source) {
      if (item.categoryName.trim().isNotEmpty) {
        registerExplicitCategory(item.categoryName);
      }
    }

    // 2. Bucket items: explicit hotel category always wins; uncategorized items fall back to rules
    final ruleBuckets = <String, List<MenuItemModel>>{};
    final specials = <MenuItemModel>[];

    for (final item in source) {
      final explicitCat = item.categoryName.trim();
      if (explicitCat.isNotEmpty) {
        final lower = explicitCat.toLowerCase();
        if (lower == 'specials') {
          specials.add(item);
        } else {
          final key = 'cat:$lower';
          explicitBuckets.putIfAbsent(key, () => []).add(item);
        }
        continue;
      }

      final lowerName = item.name.toLowerCase();
      _MenuCategoryRule? matchedRule;
      for (final rule in _kCategoryRules) {
        if (rule.keywords.any((k) => lowerName.contains(k))) {
          matchedRule = rule;
          break;
        }
      }
      if (matchedRule != null) {
        // Merge into hotel's explicit category if same normalized name (e.g. "Sea food" <-> "Seafood")
        final matchingExplicitKey =
            normToExplicitKey[_normalizeCategoryKey(matchedRule.label)] ??
            normToExplicitKey[_normalizeCategoryKey(matchedRule.id)];
        if (matchingExplicitKey != null) {
          explicitBuckets.putIfAbsent(matchingExplicitKey, () => []).add(item);
        } else {
          ruleBuckets.putIfAbsent(matchedRule.id, () => []).add(item);
        }
      } else {
        specials.add(item);
      }
    }

    // 3. Assemble final category groups: Hotel categories -> Auto-detected standard -> Specials
    final groups = <_MenuCategoryGroup>[];
    for (final key in explicitOrder) {
      final list = explicitBuckets[key];
      if (list != null && list.isNotEmpty) {
        final label = explicitLabels[key] ?? key;
        groups.add(
          _MenuCategoryGroup(
            id: key,
            label: label,
            items: list,
            previewImageUrl: _firstValidImage(list),
            fallbackIcon: _iconForCategoryName(label),
          ),
        );
      }
    }
    for (final rule in _kCategoryRules) {
      final list = ruleBuckets[rule.id];
      if (list != null && list.isNotEmpty) {
        groups.add(
          _MenuCategoryGroup(
            id: rule.id,
            label: rule.label,
            items: list,
            previewImageUrl: _firstValidImage(list),
            fallbackIcon: rule.fallbackIcon,
          ),
        );
      }
    }
    if (specials.isNotEmpty) {
      groups.add(
        _MenuCategoryGroup(
          id: 'specials',
          label: 'Specials',
          items: specials,
          previewImageUrl: _firstValidImage(specials),
          fallbackIcon: Icons.restaurant_menu_rounded,
        ),
      );
    }
    return groups;
  }

  void _openCategoryJumpSheet(
    List<_MenuCategoryGroup> categories,
    int totalCount,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final navPad = MediaQuery.of(ctx).padding.bottom;
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.72,
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 14, 20, navPad + 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD1D5DB),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Browse Categories',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      _buildSheetRow(
                        ctx: ctx,
                        id: 'all',
                        label: 'All Items',
                        count: totalCount,
                        imageUrl: null,
                        fallbackIcon: Icons.grid_view_rounded,
                      ),
                      for (final cat in categories)
                        _buildSheetRow(
                          ctx: ctx,
                          id: cat.id,
                          label: cat.label,
                          count: cat.items.length,
                          imageUrl: cat.previewImageUrl,
                          fallbackIcon: cat.fallbackIcon,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSheetRow({
    required BuildContext ctx,
    required String id,
    required String label,
    required int count,
    required String? imageUrl,
    required IconData fallbackIcon,
  }) {
    final selected = _selectedCategoryId == id;
    return InkWell(
      onTap: () {
        Navigator.pop(ctx);
        setState(() => _selectedCategoryId = id);
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFEF3C7) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? const Color(0xFFF59E0B) : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            _CategoryThumb(
              imageUrl: imageUrl,
              fallbackIcon: fallbackIcon,
              size: 40,
              borderRadius: 10,
              isAll: id == 'all',
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: const Color(0xFF111827),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: selected ? Colors.white : const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: selected
                      ? const Color(0xFFB45309)
                      : const Color(0xFF4B5563),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleAddItem(MenuItemModel item) async {
    final activeBranch = _fullBranch ?? widget.branch;
    final branchFee = widget.branch.deliveryCharge;
    final deliveryCharge = (branchFee != null && branchFee > 0)
        ? branchFee
        : (activeBranch.city?.deliveryCharge ?? widget.cityDeliveryCharge);

    if (widget.cartStore.hasConflictWithBranch(activeBranch.id)) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: Colors.white,
          title: const Text(
            'Replace cart items?',
            style: TextStyle(
              color: Color(0xFF111827),
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            'Your cart currently has items from ${widget.cartStore.branch?.name}. Do you want to clear it and add items from ${activeBranch.name}?',
            style: const TextStyle(color: Color(0xFF4B5563)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text(
                'Keep Current',
                style: TextStyle(color: Color(0xFF6B7280)),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Replace Cart'),
            ),
          ],
        ),
      );

      if (replace != true) return;
      widget.cartStore.addItem(
        branch: activeBranch,
        deliveryCharge: deliveryCharge,
        item: item,
        forceReplaceBranch: true,
      );
      return;
    }

    widget.cartStore.addItem(
      branch: activeBranch,
      deliveryCharge: deliveryCharge,
      item: item,
    );
  }

  Widget _buildDishCard(BranchModel branch, MenuItemModel item) {
    final qty = widget.cartStore.quantityOf(item.id);
    final canOrder = branch.isOpen && item.isAvailable;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE5E7EB)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '₹${item.price}',
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFB45309),
                            ),
                          ),
                          if (item.description != null &&
                              item.description!.trim().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              item.description!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (!canOrder)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: item.isAvailable
                                ? const Color(0xFFF3F4F6)
                                : const Color(0xFFFEE2E2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: item.isAvailable
                                  ? const Color(0xFFE5E7EB)
                                  : const Color(0xFFFCA5A5),
                            ),
                          ),
                          child: Text(
                            item.isAvailable ? 'Closed' : 'Sold Out',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: item.isAvailable
                                  ? const Color(0xFF6B7280)
                                  : const Color(0xFFDC2626),
                            ),
                          ),
                        )
                      else if (qty == 0)
                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: OutlinedButton.icon(
                            onPressed: () => _handleAddItem(item),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: const Color(0xFFF9FAFB),
                              foregroundColor: const Color(0xFF111827),
                              side: const BorderSide(color: Color(0xFFE5E7EB)),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(
                              Icons.add_shopping_cart_rounded,
                              size: 18,
                              color: Color(0xFFB45309),
                            ),
                            label: const Text(
                              'Add to Cart',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                              ),
                            ),
                          ),
                        )
                      else
                        Container(
                          width: double.infinity,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFF59E0B)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              InkWell(
                                onTap: () => widget.cartStore.decrement(item.id),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 15,
                                    vertical: 10,
                                  ),
                                  child: Icon(
                                    Icons.remove,
                                    size: 18,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                              ),
                              Text(
                                '$qty',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  color: Color(0xFF111827),
                                ),
                              ),
                              InkWell(
                                onTap: () => widget.cartStore.increment(item.id),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 15,
                                    vertical: 10,
                                  ),
                                  child: Icon(
                                    Icons.add,
                                    size: 18,
                                    color: Color(0xFF111827),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: NetworkThumb(
                    url: item.imageUrl,
                    width: 124,
                    height: 124,
                    borderRadius: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String label, int count, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(top: 10, bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF0F1115), Color(0xFF1F2937)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: EatsquadColors.amber.withValues(alpha: 0.35),
          width: 1,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: EatsquadColors.amber.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: 17,
              color: EatsquadColors.amber,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: EatsquadColors.amber,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$count ${count == 1 ? 'item' : 'items'}',
              style: const TextStyle(
                color: Color(0xFF0A0B0E),
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryStrip(
    List<_MenuCategoryGroup> categories,
    int totalCount,
    String? allPreviewUrl,
  ) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFE5E7EB), width: 1),
        ),
      ),
      child: SizedBox(
        height: 132,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          itemCount: categories.length + 1,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, index) {
            final isAll = index == 0;
            final id = isAll ? 'all' : categories[index - 1].id;
            final label = isAll ? 'All' : categories[index - 1].label;
            final count = isAll ? totalCount : categories[index - 1].items.length;
            final imageUrl = isAll
                ? allPreviewUrl
                : categories[index - 1].previewImageUrl;
            final fallbackIcon = isAll
                ? Icons.grid_view_rounded
                : categories[index - 1].fallbackIcon;
            final active = _selectedCategoryId == id;

            return GestureDetector(
              onTap: () => setState(() => _selectedCategoryId = id),
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: 82,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 74,
                          height: 74,
                          padding: const EdgeInsets.all(2.5),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: Colors.white,
                            border: Border.all(
                              color: active
                                  ? EatsquadColors.amber
                                  : const Color(0xFFE5E7EB),
                              width: active ? 2.5 : 1,
                            ),
                            boxShadow: active
                                ? const [
                                    BoxShadow(
                                      color: Color(0x33F59E0B),
                                      blurRadius: 10,
                                      offset: Offset(0, 3),
                                    ),
                                  ]
                                : const [
                                    BoxShadow(
                                      color: Color(0x0A000000),
                                      blurRadius: 6,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                          ),
                          child: _CategoryThumb(
                            imageUrl: imageUrl,
                            fallbackIcon: fallbackIcon,
                            size: 68,
                            borderRadius: 12,
                            isAll: isAll,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                            color: active
                                ? const Color(0xFF111827)
                                : const Color(0xFF4B5563),
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          '$count',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: active
                                ? const Color(0xFFB45309)
                                : const Color(0xFF9CA3AF),
                            height: 1.1,
                          ),
                        ),
                      ],
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 3,
                      width: active ? 52 : 0,
                      decoration: BoxDecoration(
                        color: EatsquadColors.amber,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final branch = _fullBranch ?? widget.branch;

    return ListenableBuilder(
      listenable: widget.cartStore,
      builder: (context, _) {
        final baseItems = _baseFilteredItems;
        final categories = _buildCategories(baseItems);
        final allPreviewUrl = _firstValidImage(baseItems);

        final selectedExists = _selectedCategoryId == 'all' ||
            categories.any((c) => c.id == _selectedCategoryId);
        final effectiveCategoryId =
            selectedExists ? _selectedCategoryId : 'all';

        final visibleGroups = effectiveCategoryId == 'all'
            ? categories
            : categories.where((c) => c.id == effectiveCategoryId).toList();

        final hasCartItems = !widget.cartStore.isEmpty;

        return Scaffold(
          backgroundColor: const Color(0xFFF4F5F7),
          appBar: AppBar(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF111827),
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(
                height: 1,
                thickness: 1,
                color: Color(0xFFE5E7EB),
              ),
            ),
            title: _searchOpen
                ? TextField(
                    controller: _searchController,
                    autofocus: true,
                    onChanged: (v) => setState(() => _searchQuery = v),
                    style: const TextStyle(
                      color: Color(0xFF111827),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Search dishes...',
                      hintStyle: TextStyle(color: Color(0xFF9CA3AF)),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  )
                : Text(
                    branch.name,
                    style: const TextStyle(
                      color: Color(0xFF111827),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
            actions: [
              IconButton(
                onPressed: () {
                  setState(() {
                    if (_searchOpen) {
                      _searchOpen = false;
                      _searchQuery = '';
                      _searchController.clear();
                    } else {
                      _searchOpen = true;
                    }
                  });
                },
                icon: Icon(
                  _searchOpen ? Icons.close_rounded : Icons.search_rounded,
                  color: const Color(0xFF111827),
                ),
              ),
            ],
          ),
          floatingActionButton: !_loading && categories.length > 1
              ? Material(
                  color: const Color(0xFF111827),
                  elevation: 6,
                  shadowColor: const Color(0x40000000),
                  borderRadius: BorderRadius.circular(28),
                  child: InkWell(
                    onTap: () => _openCategoryJumpSheet(
                      categories,
                      baseItems.length,
                    ),
                    borderRadius: BorderRadius.circular(28),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.menu_rounded,
                            color: Colors.white,
                            size: 19,
                          ),
                          SizedBox(width: 7),
                          Text(
                            'Menu',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : null,
          bottomNavigationBar: hasCartItems
              ? SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: Color(0xFFE5E7EB), width: 1),
                      ),
                    ),
                    child: Material(
                      color: EatsquadColors.amber,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        onTap: widget.onOpenCartTab,
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          height: 58,
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${widget.cartStore.totalQuantity} ${widget.cartStore.totalQuantity == 1 ? 'Item' : 'Items'}  •  ₹${widget.cartStore.subtotal}',
                                  style: const TextStyle(
                                    color: Color(0xFF0A0B0E),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const Text(
                                'View Cart',
                                style: TextStyle(
                                  color: Color(0xFF0A0B0E),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                color: Color(0xFF0A0B0E),
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              : null,
          body: _loading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: EatsquadColors.amberDark,
                  ),
                )
              : _error != null
              ? Center(
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Color(0xFF6B7280)),
                  ),
                )
              : Column(
                  children: [
                    if (baseItems.isNotEmpty)
                      _buildCategoryStrip(
                        categories,
                        baseItems.length,
                        allPreviewUrl,
                      ),
                    if (_applyCategoryFilter &&
                        widget.initialCategoryLabel != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFFF59E0B),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Filtered: ${widget.initialCategoryLabel}',
                                    style: const TextStyle(
                                      color: Color(0xFF92400E),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () => setState(
                                      () => _applyCategoryFilter = false,
                                    ),
                                    child: const Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color: Color(0xFF92400E),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: () =>
                                  setState(() => _applyCategoryFilter = false),
                              child: const Text(
                                'Show All',
                                style: TextStyle(
                                  color: Color(0xFFB45309),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: visibleGroups.isEmpty
                          ? Center(
                              child: Text(
                                _searchQuery.trim().isNotEmpty
                                    ? 'No dishes match "$_searchQuery".'
                                    : 'No menu items available.',
                                style: const TextStyle(color: Color(0xFF6B7280)),
                              ),
                            )
                          : ListView(
                              padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
                              children: [
                                for (final group in visibleGroups) ...[
                                  _buildSectionHeader(
                                    group.label,
                                    group.items.length,
                                    group.fallbackIcon,
                                  ),
                                  for (final item in group.items)
                                    _buildDishCard(branch, item),
                                  const SizedBox(height: 6),
                                ],
                              ],
                            ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _CategoryThumb extends StatelessWidget {
  final String? imageUrl;
  final IconData fallbackIcon;
  final double size;
  final double borderRadius;
  final bool isAll;

  const _CategoryThumb({
    required this.imageUrl,
    required this.fallbackIcon,
    required this.size,
    required this.borderRadius,
    this.isAll = false,
  });

  @override
  Widget build(BuildContext context) {
    final cleanUrl = imageUrl?.trim() ?? '';
    if (cleanUrl.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Image.network(
          optimizeImageUrl(cleanUrl, maxWidth: 220),
          width: size,
          height: size,
          fit: BoxFit.cover,
          cacheWidth: 220,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => _fallback(),
        ),
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isAll ? const Color(0xFF111827) : const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      alignment: Alignment.center,
      child: Icon(
        fallbackIcon,
        size: size * 0.42,
        color: isAll ? EatsquadColors.amber : const Color(0xFFB45309),
      ),
    );
  }
}
