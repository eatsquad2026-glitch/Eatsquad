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
  bool _loading = true;
  String? _error;

  BranchModel? _fullBranch;
  List<MenuItemModel> _items = [];
  bool _applyCategoryFilter = true;

  @override
  void initState() {
    super.initState();
    _fullBranch = widget.branch;
    _applyCategoryFilter = widget.initialCategoryKeywords != null &&
        widget.initialCategoryKeywords!.isNotEmpty;
    _loadMenu();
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
      final items = ((data['menuItems'] as List<dynamic>?) ?? [])
          .map((e) => MenuItemModel.fromJson(e as Map<String, dynamic>))
          .toList();

      if (!mounted) return;
      setState(() {
        _fullBranch = branch;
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
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                    decoration: const BoxDecoration(
                      color: Color(0xFF0E1015),
                      border: Border(
                        top: BorderSide(color: Color(0xFF1E222B), width: 1),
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
                  child: CircularProgressIndicator(color: EatsquadColors.amberDark),
                )
              : _error != null
              ? Center(child: Text(_error!))
              : Column(
                  children: [
                    if (_applyCategoryFilter &&
                        widget.initialCategoryLabel != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: EatsquadColors.amber.withValues(
                                  alpha: 0.14,
                                ),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: EatsquadColors.amber.withValues(
                                    alpha: 0.45,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Filtered: ${widget.initialCategoryLabel}',
                                    style: const TextStyle(
                                      color: EatsquadColors.amber,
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
                                      color: EatsquadColors.amber,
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
                                  color: EatsquadColors.amber,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    // Food Items List
                    Expanded(
                      child: filtered.isEmpty
                          ? const Center(
                              child: Text(
                                'No menu items available.',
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
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: Card(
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
                                                          color: EatsquadColors
                                                              .textPrimary,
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
                                                          color: EatsquadColors
                                                              .amber,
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
                                                            color: EatsquadColors
                                                                .textSecondary,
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
                                                      color: EatsquadColors
                                                          .darkElevated,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            10,
                                                          ),
                                                      border: Border.all(
                                                        color: EatsquadColors
                                                            .border,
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
                                                        color: EatsquadColors
                                                            .textSecondary,
                                                      ),
                                                    ),
                                                  )
                                                else if (qty == 0)
                                                  SizedBox(
                                                    width: double.infinity,
                                                    height: 46,
                                                    child: OutlinedButton.icon(
                                                      onPressed: () =>
                                                          _handleAddItem(item),
                                                      style: OutlinedButton
                                                          .styleFrom(
                                                        backgroundColor:
                                                            const Color(
                                                              0xFF222733,
                                                            ),
                                                        foregroundColor:
                                                            Colors.white,
                                                        side: const BorderSide(
                                                          color: Color(
                                                            0xFF384052,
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
                                                        color: EatsquadColors
                                                            .amber,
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
                                                    height: 46,
                                                    decoration: BoxDecoration(
                                                      color: const Color(
                                                        0xFF222733,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            12,
                                                          ),
                                                      border: Border.all(
                                                        color: EatsquadColors
                                                            .amber
                                                            .withValues(
                                                              alpha: 0.65,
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
                                                          child: const Padding(
                                                            padding:
                                                                EdgeInsets.symmetric(
                                                                  horizontal:
                                                                      15,
                                                                  vertical: 10,
                                                                ),
                                                            child: Icon(
                                                              Icons.remove,
                                                              size: 18,
                                                              color:
                                                                  EatsquadColors
                                                                      .amber,
                                                            ),
                                                          ),
                                                        ),
                                                        Text(
                                                          '$qty',
                                                          style:
                                                              const TextStyle(
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            fontSize: 15,
                                                            color: Colors.white,
                                                          ),
                                                        ),
                                                        InkWell(
                                                          onTap: () => widget
                                                              .cartStore
                                                              .increment(
                                                                item.id,
                                                              ),
                                                          child: const Padding(
                                                            padding:
                                                                EdgeInsets.symmetric(
                                                                  horizontal:
                                                                      15,
                                                                  vertical: 10,
                                                                ),
                                                            child: Icon(
                                                              Icons.add,
                                                              size: 18,
                                                              color:
                                                                  EatsquadColors
                                                                      .amber,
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
                                              width: 132,
                                              height: 132,
                                              borderRadius: 16,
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
