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
  bool _cancelling = false;

  @override
  void initState() {
    super.initState();
    _order = widget.initialOrder;
  }

  Future<void> _refreshOrder() async {
    try {
      final data = await widget.api.get('/api/customer/orders/${_order.id}');
      final updated = OrderModel.fromJson(
        data['order'] as Map<String, dynamic>,
      );
      if (!mounted) return;
      setState(() => _order = updated);
    } catch (_) {
      // Keep last known order state on transient refresh failure
    }
  }

  Future<void> _cancelOrder() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text(
          'Cancel Order?',
          style: TextStyle(
            color: Color(0xFF111827),
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          'Are you sure you want to cancel order ${_order.orderCode}?',
          style: const TextStyle(color: Color(0xFF4B5563)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'No',
              style: TextStyle(color: Color(0xFF6B7280)),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFDC2626),
            ),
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

  Widget _lightCard({required Widget child}) {
    return Container(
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
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTerminalCancelled =
        _order.status == 'CANCELLED' || _order.status == 'REJECTED';

    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF111827),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: Color(0xFFE5E7EB)),
        ),
        title: Text(
          'Order ${_order.orderCode}',
          style: const TextStyle(
            color: Color(0xFF111827),
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: RefreshIndicator(
        color: const Color(0xFFB45309),
        backgroundColor: Colors.white,
        onRefresh: _refreshOrder,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Order Summary Header Card (no live tracking timeline)
            _lightCard(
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
                            color: Color(0xFF111827),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OrderStatusPill(status: _order.status),
                    ],
                  ),
                  if (isTerminalCancelled) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFCA5A5)),
                      ),
                      child: Text(
                        _order.status == 'REJECTED'
                            ? 'Order Rejected${_order.rejectReason != null ? ': ${_order.rejectReason}' : ''}'
                            : 'Order Cancelled${_order.cancelReason != null ? ': ${_order.cancelReason}' : ''}',
                        style: const TextStyle(
                          color: Color(0xFFB91C1C),
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                  if (_order.status == 'PLACED') ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFCD34D)),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.hourglass_top_rounded,
                            size: 18,
                            color: Color(0xFFB45309),
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Request sent — waiting for confirmation. Final price may be updated after review. You can cancel anytime before it is confirmed.',
                              style: TextStyle(
                                color: Color(0xFF92400E),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: OutlinedButton(
                        onPressed: _cancelling ? null : _cancelOrder,
                        style: OutlinedButton.styleFrom(
                          backgroundColor: const Color(0xFFFEF2F2),
                          foregroundColor: const Color(0xFFDC2626),
                          side: const BorderSide(color: Color(0xFFFCA5A5)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          _cancelling ? 'Cancelling...' : 'Cancel Order',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                  if (_order.status == 'CONFIRMED') ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF86EFAC)),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            size: 18,
                            color: Color(0xFF16A34A),
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Order confirmed by EatSquad — final price locked.',
                              style: TextStyle(
                                color: Color(0xFF166534),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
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

            // Items & Bill Summary
            _lightCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Order Items',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._order.items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${item.itemName} × ${item.quantity}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13.5,
                                color: Color(0xFF374151),
                              ),
                            ),
                          ),
                          Text(
                            '₹${item.lineTotal}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                              color: Color(0xFF111827),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 18, color: Color(0xFFE5E7EB)),
                  _row('Subtotal', '₹${_order.subtotal}'),
                  const SizedBox(height: 6),
                  _row('Delivery', '₹${_order.deliveryCharge}'),
                  const SizedBox(height: 8),
                  _row(
                    'Total (${_order.paymentMethod})',
                    '₹${_order.totalAmount}',
                    bold: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Delivery Details
            _lightCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Delivery Details',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _order.deliveryAddress,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Contact: ${_order.contactPhone}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  if (_order.deliveryInstructions != null &&
                      _order.deliveryInstructions!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ..._buildInstructionWidgets(_order.deliveryInstructions!),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),

            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _contactSupport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: EatsquadColors.amber,
                  foregroundColor: const Color(0xFF0A0B0E),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.support_agent_rounded, size: 19),
                label: const Text(
                  'Contact Support',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildInstructionWidgets(String raw) {
    final parts = raw
        .split('|')
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();
    String? payMode;
    String? mapUrl;
    final notes = <String>[];

    for (final part in parts) {
      if (part.toLowerCase().startsWith('pay mode:')) {
        payMode = part.substring('pay mode:'.length).trim();
      } else if (part.toLowerCase().startsWith('map pin:')) {
        mapUrl = part.substring('map pin:'.length).trim();
      } else {
        notes.add(part);
      }
    }

    return [
      if (payMode != null && payMode.isNotEmpty) ...[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFFEEF2FF),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFC7D2FE)),
          ),
          child: Text(
            'Payment: $payMode',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF3730A3),
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
      if (notes.isNotEmpty)
        Text(
          'Notes: ${notes.join(' · ')}',
          style: const TextStyle(
            fontSize: 12.5,
            color: Color(0xFF6B7280),
          ),
        ),
      if (mapUrl != null && mapUrl.isNotEmpty) ...[
        if (notes.isNotEmpty) const SizedBox(height: 8),
        InkWell(
          onTap: () => launchUrl(
            Uri.parse(mapUrl!),
            mode: LaunchMode.externalApplication,
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 15,
                color: Color(0xFFB45309),
              ),
              SizedBox(width: 5),
              Text(
                'View Delivery Pin on Google Maps',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFB45309),
                ),
              ),
            ],
          ),
        ),
      ],
    ];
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
            color: bold ? const Color(0xFF111827) : const Color(0xFF6B7280),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: bold ? 17 : 13.5,
            color: bold ? const Color(0xFFB45309) : const Color(0xFF111827),
          ),
        ),
      ],
    );
  }
}
