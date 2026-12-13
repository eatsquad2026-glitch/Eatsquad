import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';

class OrderDetailScreen extends StatefulWidget {
  final ApiClient api;
  final OrderModel initialOrder;
  final PlatformSettingsModel settings;

  const OrderDetailScreen({
    super.key,
    required this.api,
    required this.initialOrder,
    required this.settings,
  });

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late OrderModel _order;
  Timer? _pollTimer;
  bool _cancelling = false;

  static const List<(String key, String title, String subtitle)> _stages = [
    (
      'PLACED',
      'Order placed',
      'Waiting for restaurant branch to confirm your order',
    ),
    (
      'CONFIRMED',
      'Order confirmed',
      'Restaurant has accepted your order',
    ),
    (
      'PREPARING',
      'Preparing food',
      'Kitchen is freshly preparing your items',
    ),
    (
      'READY_FOR_DELIVERY',
      'Ready for delivery',
      'Your food is packed and ready for dispatch',
    ),
    (
      'OUT_FOR_DELIVERY',
      'Out for delivery',
      'On the way to your delivery address',
    ),
    (
      'DELIVERED',
      'Delivered',
      'Order delivered â€” enjoy your meal!',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _order = widget.initialOrder;
    _startPollingIfActive();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  void _startPollingIfActive() {
    _pollTimer?.cancel();
    if (_order.isActive) {
      _pollTimer = Timer.periodic(
        const Duration(seconds: 10),
        (_) => _refreshOrder(),
      );
    }
  }

  Future<void> _refreshOrder() async {
    try {
      final data = await widget.api.get('/api/customer/orders/${_order.id}');
      final updated = OrderModel.fromJson(
        data['order'] as Map<String, dynamic>,
      );
      if (!mounted) return;
      setState(() => _order = updated);
      if (!updated.isActive) {
        _pollTimer?.cancel();
      }
    } catch (_) {
      // Keep last known order state on transient polling failure
    }
  }

  Future<void> _cancelOrder() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Order?'),
        content: Text(
          'Are you sure you want to cancel order ${_order.orderCode}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: EatsquadColors.nonVeg),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );

    if (confirm != true) return;
    setState(() => _cancelling = true);
    try {
      await widget.api.post('/api/customer/orders/${_order.id}/cancel');
      await _refreshOrder();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Order cancelled.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  Future<void> _contactSupport() async {
    final wa = widget.settings.supportWhatsapp.replaceAll(RegExp(r'\D'), '');
    if (wa.isNotEmpty) {
      final msg =
          'Hi Eatsquad Support, I need assistance with Order ${_order.orderCode}.';
      final uri = Uri.parse(
        'https://wa.me/$wa?text=${Uri.encodeComponent(msg)}',
      );
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }

    final phone = widget.settings.supportPhone.trim().isNotEmpty
        ? widget.settings.supportPhone.trim()
        : (_order.branchPhone ?? '');
    if (phone.isNotEmpty) {
      await launchUrl(Uri.parse('tel:$phone'));
      return;
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Support contact not configured yet.')),
      );
    }
  }

  int get _currentStageIndex {
    for (int i = 0; i < _stages.length; i++) {
      if (_stages[i].$1 == _order.status) return i;
    }
    return -1;
  }

  @override
  Widget build(BuildContext context) {
    final stageIdx = _currentStageIndex;
    final isTerminalCancelled =
        _order.status == 'CANCELLED' || _order.status == 'REJECTED';

    return Scaffold(
      appBar: AppBar(title: Text('Order ${_order.orderCode}')),
      body: RefreshIndicator(
        color: EatsquadColors.amberDark,
        onRefresh: _refreshOrder,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Status Timeline Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            _order.branchName,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        OrderStatusPill(status: _order.status),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (isTerminalCancelled)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF1F2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFECDD3)),
                        ),
                        child: Text(
                          _order.status == 'REJECTED'
                              ? 'Order Rejected${_order.rejectReason != null ? ': ${_order.rejectReason}' : ''}'
                              : 'Order Cancelled${_order.cancelReason != null ? ': ${_order.cancelReason}' : ''}',
                          style: const TextStyle(
                            color: Color(0xFF9F1239),
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      )
                    else
                      Column(
                        children: List.generate(_stages.length, (i) {
                          final stage = _stages[i];
                          final reached = stageIdx >= i;
                          final isCurrent = stageIdx == i;
                          final isLast = i == _stages.length - 1;

                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Column(
                                children: [
                                  Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: reached
                                          ? (isCurrent
                                                ? EatsquadColors.amber
                                                : EatsquadColors.veg)
                                          : const Color(0xFFE2E8F0),
                                    ),
                                    child: Icon(
                                      reached ? Icons.check : Icons.circle,
                                      size: reached ? 14 : 8,
                                      color: reached
                                          ? (isCurrent
                                                ? EatsquadColors.textPrimary
                                                : Colors.white)
                                          : const Color(0xFF94A3B8),
                                    ),
                                  ),
                                  if (!isLast)
                                    Container(
                                      width: 2,
                                      height: 30,
                                      color: stageIdx > i
                                          ? EatsquadColors.veg
                                          : const Color(0xFFE2E8F0),
                                    ),
                                ],
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        stage.$2,
                                        style: TextStyle(
                                          fontWeight: isCurrent
                                              ? FontWeight.w800
                                              : FontWeight.w700,
                                          fontSize: 14,
                                          color: reached
                                              ? EatsquadColors.textPrimary
                                              : EatsquadColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        stage.$3,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: EatsquadColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          );
                        }),
                      ),
                    if (_order.canCancel) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: _cancelling ? null : _cancelOrder,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: EatsquadColors.nonVeg,
                            side: const BorderSide(color: Color(0xFFFECDD3)),
                          ),
                          child: Text(
                            _cancelling
                                ? 'Cancelling...'
                                : 'Cancel Order (Before Confirmation)',
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Items & Bill Summary
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Order Items',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ..._order.items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            VegNonVegIndicator(isVeg: item.isVeg, size: 14),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${item.itemName} Ã— ${item.quantity}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                            Text(
                              'â‚¹${item.lineTotal}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 18),
                    _row('Subtotal', 'â‚¹${_order.subtotal}'),
                    const SizedBox(height: 6),
                    _row('Delivery', 'â‚¹${_order.deliveryCharge}'),
                    const SizedBox(height: 8),
                    _row(
                      'Total (${_order.paymentMethod})',
                      'â‚¹${_order.totalAmount}',
                      bold: true,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Delivery Details
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Delivery Details',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _order.deliveryAddress,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: EatsquadColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Contact: ${_order.contactPhone}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: EatsquadColors.textSecondary,
                      ),
                    ),
                    if (_order.deliveryInstructions != null &&
                        _order.deliveryInstructions!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Instructions: ${_order.deliveryInstructions}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: EatsquadColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            ElevatedButton.icon(
              onPressed: _contactSupport,
              icon: const Icon(Icons.support_agent_rounded, size: 19),
              label: const Text('Contact Support'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
            fontSize: bold ? 15 : 13,
            color: bold
                ? EatsquadColors.textPrimary
                : EatsquadColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: bold ? 16 : 13.5,
          ),
        ),
      ],
    );
  }
}
