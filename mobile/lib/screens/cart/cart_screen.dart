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
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Icon(
                      Icons.shopping_bag_outlined,
                      size: 34,
                      color: EatsquadColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Your cart is empty',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Browse local restaurants and add your favourite dishes.',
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
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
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
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: cartStore.clear,
                            style: TextButton.styleFrom(
                              foregroundColor: EatsquadColors.nonVeg,
                            ),
                            child: const Text('Clear Cart'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Cart Line Items
                  Card(
                    child: Column(
                      children: [
                        for (int i = 0; i < cartStore.items.length; i++) ...[
                          if (i > 0) const Divider(height: 1),
                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                VegNonVegIndicator(
                                  isVeg: cartStore.items[i].item.isVeg,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        cartStore.items[i].item.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'â‚¹${cartStore.items[i].item.price} each',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: EatsquadColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(8),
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
                                            horizontal: 8,
                                          ),
                                          child: Icon(Icons.remove, size: 15),
                                        ),
                                      ),
                                      Text(
                                        '${cartStore.items[i].quantity}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                        ),
                                      ),
                                      InkWell(
                                        onTap: () => cartStore.increment(
                                          cartStore.items[i].item.id,
                                        ),
                                        child: const Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                          child: Icon(Icons.add, size: 15),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                SizedBox(
                                  width: 58,
                                  child: Text(
                                    'â‚¹${cartStore.items[i].lineTotal}',
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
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
                  const SizedBox(height: 12),

                  // Bill Summary
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Bill Summary',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _billRow('Item Subtotal', 'â‚¹${cartStore.subtotal}'),
                          const SizedBox(height: 8),
                          _billRow(
                            'Delivery Fee',
                            'â‚¹${cartStore.cityDeliveryCharge}',
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Divider(height: 1),
                          ),
                          _billRow(
                            'Total (Cash on Delivery)',
                            'â‚¹${cartStore.totalAmount}',
                            bold: true,
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (belowMin) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Minimum order amount is â‚¹$minOrder. Add â‚¹${minOrder - cartStore.subtotal} more to checkout.',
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
            SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: EatsquadColors.border)),
                ),
                child: SizedBox(
                  width: double.infinity,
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
                    child: Text(
                      'Proceed to Checkout Â· â‚¹${cartStore.totalAmount}',
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _billRow(String label, String value, {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: bold ? 15 : 13.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
            color: bold
                ? EatsquadColors.textPrimary
                : EatsquadColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: bold ? 16 : 14,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
            color: EatsquadColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
