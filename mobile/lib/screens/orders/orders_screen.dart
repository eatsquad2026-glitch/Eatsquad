import 'package:material_ui/material_ui.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import 'order_detail_screen.dart';

class OrdersScreen extends StatefulWidget {
  final ApiClient api;
  final PlatformSettingsModel settings;

  const OrdersScreen({
    super.key,
    required this.api,
    required this.settings,
  });

  @override
  State<OrdersScreen> createState() => OrdersScreenState();
}

class OrdersScreenState extends State<OrdersScreen> {
  bool _loading = true;
  String? _error;
  List<OrderModel> _orders = [];

  @override
  void initState() {
    super.initState();
    loadOrders();
  }

  Future<void> loadOrders() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.api.get('/api/customer/orders');
      final list = ((data['orders'] as List<dynamic>?) ?? [])
          .map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
          .toList();
      if (!mounted) return;
      setState(() {
        _orders = list;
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

  void _openDetail(OrderModel order) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrderDetailScreen(
          api: widget.api,
          initialOrder: order,
          settings: widget.settings,
        ),
      ),
    );
    loadOrders();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: EatsquadColors.amberDark),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: loadOrders,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_orders.isEmpty) {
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
                  Icons.receipt_long_outlined,
                  size: 34,
                  color: EatsquadColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'No orders yet',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Your active and past food orders will appear here.',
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

    final activeOrders = _orders.where((o) => o.isActive).toList();
    final pastOrders = _orders.where((o) => !o.isActive).toList();

    return RefreshIndicator(
      color: EatsquadColors.amberDark,
      onRefresh: loadOrders,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (activeOrders.isNotEmpty) ...[
            const Text(
              'ACTIVE ORDERS',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: EatsquadColors.textSecondary,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 10),
            ...activeOrders.map(_buildOrderCard),
            const SizedBox(height: 16),
          ],
          if (pastOrders.isNotEmpty) ...[
            const Text(
              'ORDER HISTORY',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: EatsquadColors.textSecondary,
                letterSpacing: 0.7,
              ),
            ),
            const SizedBox(height: 10),
            ...pastOrders.map(_buildOrderCard),
          ],
        ],
      ),
    );
  }

  Widget _buildOrderCard(OrderModel order) {
    final summary = order.items
        .map((i) => '${i.itemName} Ã— ${i.quantity}')
        .join(', ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openDetail(order),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      order.orderCode,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    OrderStatusPill(status: order.status),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  order.branchName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: EatsquadColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  summary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: EatsquadColors.textSecondary,
                  ),
                ),
                const Divider(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'â‚¹${order.totalAmount} Â· COD',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    const Text(
                      'View Status â†’',
                      style: TextStyle(
                        color: EatsquadColors.amberDark,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
