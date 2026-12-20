import 'package:material_ui/material_ui.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../state/auth_store.dart';
import '../../state/cart_store.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'checkout_screen.dart';

class CartScreen extends StatelessWidget {
  final ApiClient api;
  final AuthStore authStore;
  final CartStore cartStore;
  final PlatformSettingsModel settings;
  final void Function(List<OrderModel> placedOrders) onOrdersPlaced;

  const CartScreen({
    super.key,
    required this.api,
    required this.authStore,
    required this.cartStore,
    required this.settings,
    required this.onOrdersPlaced,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: cartStore,
      builder: (context, _) {
        if (cartStore.isEmpty || cartStore.branch == null) {
          return Container(
            color: const Color(0xFFF4F5F7),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.shopping_cart_outlined,
                      size: 60,
                      color: Color(0xFF9CA3AF),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Your cart is empty',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Browse restaurants and add your favourite dishes.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final groups = cartStore.groups;
        final isMultiBranch = groups.length > 1;
        final minOrder = settings.minimumOrderAmount;
        final belowMinGroup = minOrder > 0
            ? groups.where((g) => g.subtotal < minOrder).toList()
            : <BranchCartGroup>[];
        final belowMin = belowMinGroup.isNotEmpty;

        return Container(
          color: const Color(0xFFF4F5F7),
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                  children: [
                    if (isMultiBranch)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Ordering from ${groups.length} restaurants',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF111827),
                              ),
                            ),
                            TextButton(
                              onPressed: cartStore.clear,
                              style: TextButton.styleFrom(
                                foregroundColor: const Color(0xFFDC2626),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                              ),
                              child: const Text(
                                'Clear All',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Per-Restaurant Grouped Cards
                    for (final group in groups) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 14),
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
                        child: Column(
                          children: [
                            // Shop Header
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF9FAFB),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color(0xFFE5E7EB),
                                      ),
                                    ),
                                    padding: const EdgeInsets.all(4),
                                    clipBehavior: Clip.antiAlias,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: (group.branch.imageUrl != null &&
                                              group.branch.imageUrl!
                                                  .trim()
                                                  .isNotEmpty)
                                          ? Image.network(
                                              optimizeImageUrl(
                                                group.branch.imageUrl!,
                                                maxWidth: 160,
                                              ),
                                              cacheWidth: 160,
                                              gaplessPlayback: true,
                                              fit: BoxFit.contain,
                                              errorBuilder: (_, _, _) =>
                                                  Image.asset(
                                                'assets/home/hero_biryani.jpg',
                                                cacheWidth: 160,
                                                fit: BoxFit.cover,
                                              ),
                                            )
                                          : Image.asset(
                                              'assets/home/hero_biryani.jpg',
                                              cacheWidth: 160,
                                              fit: BoxFit.cover,
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'ORDERING FROM',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF6B7280),
                                            letterSpacing: 0.6,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          group.branch.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF111827),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        cartStore.clearBranch(group.branch.id),
                                    style: TextButton.styleFrom(
                                      foregroundColor: const Color(0xFFDC2626),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                    ),
                                    child: const Text(
                                      'Clear',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(height: 1, color: Color(0xFFE5E7EB)),

                            // Shop Line Items
                            for (int i = 0; i < group.items.length; i++) ...[
                              if (i > 0)
                                const Divider(
                                  height: 1,
                                  color: Color(0xFFE5E7EB),
                                ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 14,
                                ),
                                child: Row(
                                  children: [
                                    NetworkThumb(
                                      url: group.items[i].item.imageUrl,
                                      width: 54,
                                      height: 54,
                                      borderRadius: 12,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            group.items[i].item.name,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14.5,
                                              color: Color(0xFF111827),
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '₹${group.items[i].item.price} each',
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              color: Color(0xFF6B7280),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF3F4F6),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: const Color(0xFFE5E7EB),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          InkWell(
                                            onTap: () => cartStore.decrement(
                                              group.items[i].item.id,
                                            ),
                                            child: const Padding(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: 9,
                                                vertical: 7,
                                              ),
                                              child: Icon(
                                                Icons.remove,
                                                size: 16,
                                                color: Color(0xFF111827),
                                              ),
                                            ),
                                          ),
                                          Text(
                                            '${group.items[i].quantity}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 14,
                                              color: Color(0xFF111827),
                                            ),
                                          ),
                                          InkWell(
                                            onTap: () => cartStore.increment(
                                              group.items[i].item.id,
                                            ),
                                            child: const Padding(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: 9,
                                                vertical: 7,
                                              ),
                                              child: Icon(
                                                Icons.add,
                                                size: 16,
                                                color: Color(0xFF111827),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    SizedBox(
                                      width: 58,
                                      child: Text(
                                        '₹${group.items[i].lineTotal}',
                                        textAlign: TextAlign.right,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                          color: Color(0xFF111827),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            if (isMultiBranch) ...[
                              const Divider(
                                height: 1,
                                color: Color(0xFFE5E7EB),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Subtotal ₹${group.subtotal} + Delivery ₹${group.deliveryCharge}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: Color(0xFF6B7280),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      '₹${group.totalAmount}',
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF111827),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],

                    // Combined Bill Summary
                    Container(
                      padding: const EdgeInsets.all(16),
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Bill Summary',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF111827),
                            ),
                          ),
                          const SizedBox(height: 14),
                          _billRow('Item Subtotal', '₹${cartStore.subtotal}'),
                          const SizedBox(height: 10),
                          _billRow(
                            isMultiBranch
                                ? 'Delivery Fees (${groups.length} hotels)'
                                : 'Delivery Fee',
                            '₹${cartStore.cityDeliveryCharge}',
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Divider(
                              height: 1,
                              color: Color(0xFFE5E7EB),
                            ),
                          ),
                          _billRow(
                            'Total (Cash on Delivery)',
                            '₹${cartStore.totalAmount}',
                            bold: true,
                            highlightValue: true,
                          ),
                        ],
                      ),
                    ),

                    if (belowMin) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFF59E0B),
                          ),
                        ),
                        child: Text(
                          'Minimum order amount is ₹$minOrder per hotel (${belowMinGroup.first.branch.name} needs ₹${minOrder - belowMinGroup.first.subtotal} more).',
                          style: const TextStyle(
                            color: Color(0xFF92400E),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Clean Docked Checkout Bar
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(
                    top: BorderSide(color: Color(0xFFE5E7EB), width: 1),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Material(
                    color: belowMin
                        ? const Color(0xFFE5E7EB)
                        : EatsquadColors.amber,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      onTap: belowMin
                          ? null
                          : () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => CheckoutScreen(
                                    api: api,
                                    authStore: authStore,
                                    cartStore: cartStore,
                                    onOrdersPlaced: onOrdersPlaced,
                                  ),
                                ),
                              );
                            },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        height: 56,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${cartStore.totalQuantity} ${cartStore.totalQuantity == 1 ? 'Item' : 'Items'}  •  ₹${cartStore.totalAmount}',
                                style: TextStyle(
                                  color: belowMin
                                      ? const Color(0xFF6B7280)
                                      : const Color(0xFF0A0B0E),
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              'Checkout',
                              style: TextStyle(
                                color: belowMin
                                    ? const Color(0xFF6B7280)
                                    : const Color(0xFF0A0B0E),
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.arrow_forward_rounded,
                              color: belowMin
                                  ? const Color(0xFF6B7280)
                                  : const Color(0xFF0A0B0E),
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _billRow(
    String label,
    String value, {
    bool bold = false,
    bool highlightValue = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: bold ? 15 : 13.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
            color: bold ? const Color(0xFF111827) : const Color(0xFF6B7280),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: bold ? 17 : 14,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
            color: highlightValue
                ? const Color(0xFFB45309)
                : const Color(0xFF111827),
          ),
        ),
      ],
    );
  }
}
