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
        child: CircularProgressIndicator(color: EatsquadColors.amber),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: EatsquadColors.textSecondary),
              ),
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
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: EatsquadColors.darkSurface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: EatsquadColors.border),
                ),
                child: const Icon(
                  Icons.receipt_long_outlined,
                  size: 36,
                  color: EatsquadColors.amber,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'No orders yet',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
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
      color: EatsquadColors.amber,
      backgroundColor: EatsquadColors.darkSurface,
      onRefresh: loadOrders,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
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
            const SizedBox(height: 18),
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
    final previewItems = order.items.take(3).toList();
    final remainingCount = order.items.length - previewItems.length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: EatsquadColors.darkSurface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _openDetail(order),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: EatsquadColors.border),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF171B23), Color(0xFF12151B)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header: Shop Logo + Name + Order Code + Status Pill
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A0B0E),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: EatsquadColors.amber.withValues(alpha: 0.3),
                        ),
                      ),
                      padding: const EdgeInsets.all(5),
                      clipBehavior: Clip.antiAlias,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: (order.branchImageUrl != null &&
                                order.branchImageUrl!.trim().isNotEmpty)
                            ? Image.network(
                                order.branchImageUrl!,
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
                          Text(
                            order.branchName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            order.orderCode,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: EatsquadColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    OrderStatusPill(status: order.status),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(height: 1, color: EatsquadColors.border),
                const SizedBox(height: 14),

                // Item Rows with Photos
                ...previewItems.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        NetworkThumb(
                          url: item.imageUrl,
                          width: 48,
                          height: 48,
                          borderRadius: 10,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '${item.itemName} × ${item.quantity}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFFE5E7EB),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '₹${item.lineTotal}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (remainingCount > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      '+ $remainingCount more ${remainingCount == 1 ? 'item' : 'items'}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: EatsquadColors.textSecondary,
                      ),
                    ),
                  ),

                const Divider(height: 16, color: EatsquadColors.border),

                // Footer: Total + Track / View Details
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '₹${order.totalAmount} • ${order.paymentMethod}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                        color: Colors.white,
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          order.isActive ? 'Track Order' : 'View Details',
                          style: const TextStyle(
                            color: EatsquadColors.amber,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 16,
                          color: EatsquadColors.amber,
                        ),
                      ],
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
