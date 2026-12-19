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

  bool _loading = true;
  String? _error;

  BranchModel? _fullBranch;
  List<MenuItemModel> _items = [];
  bool _applyCategoryFilter = true;

  @override
  void initState() {
    super.initState();
    final cachedItems = _menuCache[widget.branch.id];
    _fullBranch = _branchCache[widget.branch.id] ?? widget.branch;
    if (cachedItems != null) {
      _items = cachedItems;
      _loading = false;
    }
    _applyCategoryFilter = widget.initialCategoryKeywords != null &&
        widget.initialCategoryKeywords!.isNotEmpty;
    _loadMenu(silent: cachedItems != null);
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
      final items = ((data['menuItems'] as List<dynamic>?) ?? [])
          .map((e) => MenuItemModel.fromJson(e as Map<String, dynamic>))
          .toList();

      _branchCache[widget.branch.id] = branch;
      _menuCache[widget.branch.id] = items;

      if (!mounted) return;
      setState(() {
        _fullBranch = branch;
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

  List<MenuItemModel> get _filteredItems {
    final keywords = widget.initialCategoryKeywords;
    if (!_applyCategoryFilter || keywords == null || keywords.isEmpty) {
      return _items;
    }
    return _items.where((item) {
      final lower = item.name.toLowerCase();
      return keywords.any((k) => lower.contains(k));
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
          backgroundColor: Colors.white,
          title: const Text(
            'Replace cart items?',
            style: TextStyle(color: Color(0xFF111827), fontWeight: FontWeight.w800),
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

  @override
  Widget build(BuildContext context) {
    final branch = _fullBranch ?? widget.branch;

    return ListenableBuilder(
      listenable: widget.cartStore,
      builder: (context, _) {
        final filtered = _filteredItems;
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
            title: Text(
              branch.name,
              style: const TextStyle(
                color: Color(0xFF111827),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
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
                      child: filtered.isEmpty
                          ? const Center(
                              child: Text(
                                'No menu items available.',
                                style: TextStyle(color: Color(0xFF6B7280)),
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
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: const Color(0xFFE5E7EB),
                                      ),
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
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        item.name,
                                                        maxLines: 2,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: const TextStyle(
                                                          fontSize: 16.5,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          color:
                                                              Color(0xFF111827),
                                                          height: 1.25,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 6),
                                                      Text(
                                                        '₹${item.price}',
                                                        style: const TextStyle(
                                                          fontSize: 15.5,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          color:
                                                              Color(0xFFB45309),
                                                        ),
                                                      ),
                                                      if (item.description !=
                                                              null &&
                                                          item.description!
                                                              .trim()
                                                              .isNotEmpty) ...[
                                                        const SizedBox(
                                                          height: 6,
                                                        ),
                                                        Text(
                                                          item.description!,
                                                          maxLines: 2,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style:
                                                              const TextStyle(
                                                            fontSize: 12.5,
                                                            color: Color(
                                                              0xFF6B7280,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ],
                                                  ),
                                                  const SizedBox(height: 12),
                                                  if (!canOrder)
                                                    Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 12,
                                                            vertical: 7,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color: const Color(
                                                          0xFFF3F4F6,
                                                        ),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              10,
                                                            ),
                                                        border: Border.all(
                                                          color: const Color(
                                                            0xFFE5E7EB,
                                                          ),
                                                        ),
                                                      ),
                                                      child: Text(
                                                        item.isAvailable
                                                            ? 'Closed'
                                                            : 'Sold Out',
                                                        style: const TextStyle(
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color:
                                                              Color(0xFF6B7280),
                                                        ),
                                                      ),
                                                    )
                                                  else if (qty == 0)
                                                    SizedBox(
                                                      width: double.infinity,
                                                      height: 44,
                                                      child: OutlinedButton.icon(
                                                        onPressed: () =>
                                                            _handleAddItem(
                                                              item,
                                                            ),
                                                        style: OutlinedButton
                                                            .styleFrom(
                                                          backgroundColor:
                                                              const Color(
                                                                0xFFF9FAFB,
                                                              ),
                                                          foregroundColor:
                                                              const Color(
                                                                0xFF111827,
                                                              ),
                                                          side:
                                                              const BorderSide(
                                                            color: Color(
                                                              0xFFE5E7EB,
                                                            ),
                                                          ),
                                                          padding:
                                                              const EdgeInsets.symmetric(
                                                                horizontal: 18,
                                                              ),
                                                          shape:
                                                              RoundedRectangleBorder(
                                                            borderRadius:
                                                                BorderRadius.circular(
                                                                  12,
                                                                ),
                                                          ),
                                                        ),
                                                        icon: const Icon(
                                                          Icons
                                                              .add_shopping_cart_rounded,
                                                          size: 18,
                                                          color:
                                                              Color(0xFFB45309),
                                                        ),
                                                        label: const Text(
                                                          'Add to Cart',
                                                          style: TextStyle(
                                                            fontWeight:
                                                                FontWeight.w700,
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
                                                        color: const Color(
                                                          0xFFFEF3C7,
                                                        ),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              12,
                                                            ),
                                                        border: Border.all(
                                                          color: const Color(
                                                            0xFFF59E0B,
                                                          ),
                                                        ),
                                                      ),
                                                      child: Row(
                                                        mainAxisAlignment:
                                                            MainAxisAlignment
                                                                .spaceEvenly,
                                                        children: [
                                                          InkWell(
                                                            onTap: () => widget
                                                                .cartStore
                                                                .decrement(
                                                                  item.id,
                                                                ),
                                                            child:
                                                                const Padding(
                                                              padding:
                                                                  EdgeInsets.symmetric(
                                                                    horizontal:
                                                                        15,
                                                                    vertical:
                                                                        10,
                                                                  ),
                                                              child: Icon(
                                                                Icons.remove,
                                                                size: 18,
                                                                color: Color(
                                                                  0xFF111827,
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                          Text(
                                                            '$qty',
                                                            style:
                                                                const TextStyle(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                              fontSize: 15,
                                                              color: Color(
                                                                0xFF111827,
                                                              ),
                                                            ),
                                                          ),
                                                          InkWell(
                                                            onTap: () => widget
                                                                .cartStore
                                                                .increment(
                                                                  item.id,
                                                                ),
                                                            child:
                                                                const Padding(
                                                              padding:
                                                                  EdgeInsets.symmetric(
                                                                    horizontal:
                                                                        15,
                                                                    vertical:
                                                                        10,
                                                                  ),
                                                              child: Icon(
                                                                Icons.add,
                                                                size: 18,
                                                                color: Color(
                                                                  0xFF111827,
                                                                ),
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
                              },
                            ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}
