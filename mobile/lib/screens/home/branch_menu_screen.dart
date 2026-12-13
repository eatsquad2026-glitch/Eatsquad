import 'package:material_ui/material_ui.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../state/cart_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';

class BranchMenuScreen extends StatefulWidget {
  final ApiClient api;
  final CartStore cartStore;
  final BranchModel branch;
  final int cityDeliveryCharge;
  final VoidCallback onOpenCartTab;

  const BranchMenuScreen({
    super.key,
    required this.api,
    required this.cartStore,
    required this.branch,
    required this.cityDeliveryCharge,
    required this.onOpenCartTab,
  });

  @override
  State<BranchMenuScreen> createState() => _BranchMenuScreenState();
}

class _BranchMenuScreenState extends State<BranchMenuScreen> {
  final _searchCtrl = TextEditingController();
  bool _loading = true;
  String? _error;

  BranchModel? _fullBranch;
  List<CategoryModel> _categories = [];
  List<MenuItemModel> _items = [];

  String _selectedCategoryId = '';
  String _dietFilter = 'ALL'; // ALL | VEG | NON_VEG

  @override
  void initState() {
    super.initState();
    _fullBranch = widget.branch;
    _loadMenu();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMenu() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.api.get(
        '/api/public/branches/${widget.branch.id}/menu',
      );
      final branch = BranchModel.fromJson(
        data['branch'] as Map<String, dynamic>,
      );
      final categories = ((data['categories'] as List<dynamic>?) ?? [])
          .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
          .toList();
      final items = ((data['menuItems'] as List<dynamic>?) ?? [])
          .map((e) => MenuItemModel.fromJson(e as Map<String, dynamic>))
          .toList();

      if (!mounted) return;
      setState(() {
        _fullBranch = branch;
        _categories = categories;
        _items = items;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  List<MenuItemModel> get _filteredItems {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _items.where((item) {
      if (_selectedCategoryId.isNotEmpty &&
          item.categoryId != _selectedCategoryId) {
        return false;
      }
      if (_dietFilter == 'VEG' && !item.isVeg) return false;
      if (_dietFilter == 'NON_VEG' && item.isVeg) return false;
      if (q.isNotEmpty) {
        final inName = item.name.toLowerCase().contains(q);
        final inDesc = (item.description ?? '').toLowerCase().contains(q);
        if (!inName && !inDesc) return false;
      }
      return true;
    }).toList();
  }

  Future<void> _handleAddItem(MenuItemModel item) async {
    final activeBranch = _fullBranch ?? widget.branch;
    final deliveryCharge =
        activeBranch.city?.deliveryCharge ?? widget.cityDeliveryCharge;

    if (widget.cartStore.hasConflictWithBranch(activeBranch.id)) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Replace cart items?'),
          content: Text(
            'Your cart currently has items from ${widget.cartStore.branch?.name}. Do you want to clear it and add items from ${activeBranch.name}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep Current'),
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

  @override
  Widget build(BuildContext context) {
    final branch = _fullBranch ?? widget.branch;

    return ListenableBuilder(
      listenable: widget.cartStore,
      builder: (context, _) {
        final filtered = _filteredItems;
        final hasCartItems = !widget.cartStore.isEmpty;

        return Scaffold(
          appBar: AppBar(title: Text(branch.name)),
          bottomNavigationBar: hasCartItems
              ? SafeArea(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(top: BorderSide(color: EatsquadColors.border)),
                    ),
                    child: ElevatedButton(
                      onPressed: widget.onOpenCartTab,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${widget.cartStore.totalQuantity} ${widget.cartStore.totalQuantity == 1 ? 'item' : 'items'} Â· â‚¹${widget.cartStore.subtotal}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const Row(
                            children: [
                              Text('View Cart'),
                              SizedBox(width: 6),
                              Icon(Icons.shopping_bag_outlined, size: 18),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : null,
          body: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: EatsquadColors.amberDark),
                )
              : _error != null
              ? Center(child: Text(_error!))
              : Column(
                  children: [
                    // Branch Info + Filters
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (branch.description != null &&
                                        branch.description!.isNotEmpty)
                                      Text(
                                        branch.description!,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: EatsquadColors.textSecondary,
                                        ),
                                      ),
                                    const SizedBox(height: 2),
                                    Text(
                                      branch.address,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF94A3B8),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (!branch.isOpen)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFE4E6),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Text(
                                    'Currently Closed',
                                    style: TextStyle(
                                      color: Color(0xFF9F1239),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _searchCtrl,
                                  onChanged: (_) => setState(() {}),
                                  decoration: const InputDecoration(
                                    hintText: 'Search menu...',
                                    prefixIcon: Icon(Icons.search, size: 19),
                                    contentPadding: EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _dietChip('ALL', 'All'),
                              const SizedBox(width: 4),
                              _dietChip('VEG', 'Veg'),
                              const SizedBox(width: 4),
                              _dietChip('NON_VEG', 'Non-Veg'),
                            ],
                          ),
                          if (_categories.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 34,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: [
                                  _catChip('', 'All Items'),
                                  ..._categories.map(
                                    (c) => _catChip(c.id, c.name),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: EatsquadColors.border),

                    // Food Items List
                    Expanded(
                      child: filtered.isEmpty
                          ? const Center(
                              child: Text(
                                'No menu items match your filters.',
                                style: TextStyle(
                                  color: EatsquadColors.textSecondary,
                                ),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: filtered.length,
                              itemBuilder: (context, i) {
                                final item = filtered[i];
                                final qty = widget.cartStore.quantityOf(item.id);
                                final canOrder =
                                    branch.isOpen && item.isAvailable;

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    VegNonVegIndicator(
                                                      isVeg: item.isVeg,
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      item.categoryName,
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: EatsquadColors
                                                            .textSecondary,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  item.name,
                                                  style: const TextStyle(
                                                    fontSize: 15.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: EatsquadColors
                                                        .textPrimary,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  'â‚¹${item.price}',
                                                  style: const TextStyle(
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: EatsquadColors
                                                        .textPrimary,
                                                  ),
                                                ),
                                                if (item.description != null &&
                                                    item.description!
                                                        .trim()
                                                        .isNotEmpty) ...[
                                                  const SizedBox(height: 6),
                                                  Text(
                                                    item.description!,
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 12.5,
                                                      color: EatsquadColors
                                                          .textSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Column(
                                            children: [
                                              NetworkThumb(
                                                url: item.imageUrl,
                                                width: 78,
                                                height: 78,
                                              ),
                                              const SizedBox(height: 8),
                                              if (!canOrder)
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 5,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: const Color(
                                                      0xFFF1F5F9,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(8),
                                                  ),
                                                  child: Text(
                                                    item.isAvailable
                                                        ? 'Closed'
                                                        : 'Sold Out',
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: EatsquadColors
                                                          .textSecondary,
                                                    ),
                                                  ),
                                                )
                                              else if (qty == 0)
                                                SizedBox(
                                                  height: 34,
                                                  child: OutlinedButton(
                                                    onPressed: () =>
                                                        _handleAddItem(item),
                                                    style: OutlinedButton.styleFrom(
                                                      side: const BorderSide(
                                                        color: EatsquadColors
                                                            .amberDark,
                                                      ),
                                                      shape: RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              8,
                                                            ),
                                                      ),
                                                    ),
                                                    child: const Text(
                                                      'ADD',
                                                      style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        fontSize: 12.5,
                                                        color: EatsquadColors
                                                            .amberDark,
                                                      ),
                                                    ),
                                                  ),
                                                )
                                              else
                                                Container(
                                                  height: 34,
                                                  decoration: BoxDecoration(
                                                    color: EatsquadColors.amber,
                                                    borderRadius:
                                                        BorderRadius.circular(8),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      InkWell(
                                                        onTap: () => widget
                                                            .cartStore
                                                            .decrement(item.id),
                                                        child: const Padding(
                                                          padding:
                                                              EdgeInsets.symmetric(
                                                                horizontal: 9,
                                                              ),
                                                          child: Icon(
                                                            Icons.remove,
                                                            size: 16,
                                                          ),
                                                        ),
                                                      ),
                                                      Text(
                                                        '$qty',
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          fontSize: 13,
                                                        ),
                                                      ),
                                                      InkWell(
                                                        onTap: () => widget
                                                            .cartStore
                                                            .increment(item.id),
                                                        child: const Padding(
                                                          padding:
                                                              EdgeInsets.symmetric(
                                                                horizontal: 9,
                                                              ),
                                                          child: Icon(
                                                            Icons.add,
                                                            size: 16,
                                                          ),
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
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  Widget _dietChip(String key, String label) {
    final active = _dietFilter == key;
    return GestureDetector(
      onTap: () => setState(() => _dietFilter = key),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: active ? EatsquadColors.darkBg : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : EatsquadColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _catChip(String id, String label) {
    final active = _selectedCategoryId == id;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: active,
        selectedColor: EatsquadColors.amber,
        backgroundColor: const Color(0xFFF1F5F9),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: EatsquadColors.textPrimary,
        ),
        onSelected: (_) => setState(() => _selectedCategoryId = id),
      ),
    );
  }
}
