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
  final void Function(OrderModel placedOrder) onOrderPlaced;

  const CartScreen({
    super.key,
    required this.api,
    required this.authStore,
    required this.cartStore,
    required this.settings,
    required this.onOrderPlaced,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: cartStore,
      builder: (context, _) {
        if (cartStore.isEmpty || cartStore.branch == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: EatsquadColors.darkSurface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: EatsquadColors.border),
                    ),
                    child: const Icon(
                      Icons.shopping_bag_outlined,
                      size: 36,
                      color: EatsquadColors.amber,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Your cart is empty',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Browse restaurants and add your favourite dishes.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: EatsquadColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final branch = cartStore.branch!;
        final minOrder = settings.minimumOrderAmount;
        final belowMin = minOrder > 0 && cartStore.subtotal < minOrder;

        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                children: [
                  // Ordering From Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: EatsquadColors.darkSurface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: EatsquadColors.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: const Color(0xFF0A0B0E),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: EatsquadColors.amber.withValues(alpha: 0.35),
                            ),
                          ),
                          padding: const EdgeInsets.all(4),
                          clipBehavior: Clip.antiAlias,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(9),
                            child: (branch.imageUrl != null &&
                                    branch.imageUrl!.trim().isNotEmpty)
                                ? Image.network(
                                    branch.imageUrl!,
                                    fit: BoxFit.contain,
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
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'ORDERING FROM',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: EatsquadColors.textSecondary,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                branch.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: cartStore.clear,
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFFF87171),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                          ),
                          child: const Text(
                            'Clear',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Cart Line Items
                  Container(
                    decoration: BoxDecoration(
                      color: EatsquadColors.darkSurface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: EatsquadColors.border),
                    ),
                    child: Column(
                      children: [
                        for (int i = 0; i < cartStore.items.length; i++) ...[
                          if (i > 0)
                            const Divider(
                              height: 1,
                              color: EatsquadColors.border,
                            ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                NetworkThumb(
                                  url: cartStore.items[i].item.imageUrl,
                                  width: 56,
                                  height: 56,
                                  borderRadius: 12,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        cartStore.items[i].item.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '₹${cartStore.items[i].item.price} each',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: EatsquadColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Container(
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF222733),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: const Color(0xFF384052),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      InkWell(
                                        onTap: () => cartStore.decrement(
                                          cartStore.items[i].item.id,
                                        ),
                                        child: const Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 7,
                                          ),
                                          child: Icon(
                                            Icons.remove,
                                            size: 16,
                                            color: EatsquadColors.amber,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${cartStore.items[i].quantity}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                          color: Colors.white,
                                        ),
                                      ),
                                      InkWell(
                                        onTap: () => cartStore.increment(
                                          cartStore.items[i].item.id,
                                        ),
                                        child: const Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 7,
                                          ),
                                          child: Icon(
                                            Icons.add,
                                            size: 16,
                                            color: EatsquadColors.amber,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                SizedBox(
                                  width: 62,
                                  child: Text(
                                    '₹${cartStore.items[i].lineTotal}',
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Bill Summary
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: EatsquadColors.darkSurface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: EatsquadColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Bill Summary',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _billRow('Item Subtotal', '₹${cartStore.subtotal}'),
                        const SizedBox(height: 10),
                        _billRow(
                          'Delivery Fee',
                          '₹${cartStore.cityDeliveryCharge}',
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Divider(
                            height: 1,
                            color: EatsquadColors.border,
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
                        color: EatsquadColors.amber.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: EatsquadColors.amber.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        'Minimum order amount is ₹$minOrder. Add ₹${minOrder - cartStore.subtotal} more to checkout.',
                        style: const TextStyle(
                          color: EatsquadColors.amber,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Floating Dark-Gold Checkout Bar
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Container(
                  height: 70,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF161A23),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: EatsquadColors.amber.withValues(alpha: 0.55),
                      width: 1.2,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x80000000),
                        blurRadius: 18,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${cartStore.totalQuantity} ${cartStore.totalQuantity == 1 ? 'ITEM' : 'ITEMS'}',
                              style: const TextStyle(
                                color: Color(0xFF9CA3AF),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              '₹${cartStore.totalAmount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: 44,
                        child: ElevatedButton(
                          onPressed: belowMin
                              ? null
                              : () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => CheckoutScreen(
                                        api: api,
                                        authStore: authStore,
                                        cartStore: cartStore,
                                        onOrderPlaced: onOrderPlaced,
                                      ),
                                    ),
                                  );
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: EatsquadColors.amber,
                            foregroundColor: const Color(0xFF0A0B0E),
                            disabledBackgroundColor: const Color(0xFF2B313F),
                            disabledForegroundColor: const Color(0xFF9CA3AF),
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Checkout',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(width: 6),
                              Icon(Icons.arrow_forward_rounded, size: 18),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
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
            color: bold ? Colors.white : EatsquadColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: bold ? 17 : 14,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
            color: highlightValue ? EatsquadColors.amber : Colors.white,
          ),
        ),
      ],
    );
  }
}
