import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

class VegNonVegIndicator extends StatelessWidget {
  final bool isVeg;
  final double size;

  const VegNonVegIndicator({
    super.key,
    required this.isVeg,
    this.size = 16,
  });

  @override
  Widget build(BuildContext context) {
    final color = isVeg ? EatsquadColors.veg : EatsquadColors.nonVeg;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.18),
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 1.5),
        borderRadius: BorderRadius.circular(4),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class NetworkThumb extends StatelessWidget {
  final String? url;
  final double width;
  final double height;
  final IconData fallbackIcon;
  final double borderRadius;

  const NetworkThumb({
    super.key,
    required this.url,
    this.width = 72,
    this.height = 72,
    this.fallbackIcon = Icons.restaurant_menu,
    this.borderRadius = 12,
  });

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.trim().isEmpty) {
      return _fallback();
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.network(
        url!,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallback(),
      ),
    );
  }

  Widget _fallback() {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E222B), Color(0xFF14171E)],
        ),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: const Color(0xFF282E3A)),
      ),
      child: Icon(
        fallbackIcon,
        color: const Color(0x99FACC15),
        size: width * 0.34,
      ),
    );
  }
}

class OrderStatusPill extends StatelessWidget {
  final String status;

  const OrderStatusPill({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    String label;

    switch (status) {
      case 'PLACED':
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFF92400E);
        label = 'Order Placed';
        break;
      case 'CONFIRMED':
        bg = const Color(0xFFDBEAFE);
        fg = const Color(0xFF1E40AF);
        label = 'Confirmed';
        break;
      case 'PREPARING':
        bg = const Color(0xFFE0E7FF);
        fg = const Color(0xFF3730A3);
        label = 'Preparing';
        break;
      case 'READY_FOR_DELIVERY':
        bg = const Color(0xFFF3E8FF);
        fg = const Color(0xFF6B21A8);
        label = 'Ready';
        break;
      case 'OUT_FOR_DELIVERY':
        bg = const Color(0xFFCFFAFE);
        fg = const Color(0xFF155E75);
        label = 'Out for Delivery';
        break;
      case 'DELIVERED':
        bg = const Color(0xFFD1FAE5);
        fg = const Color(0xFF065F46);
        label = 'Delivered';
        break;
      case 'REJECTED':
        bg = const Color(0xFFFFE4E6);
        fg = const Color(0xFF9F1239);
        label = 'Rejected';
        break;
      case 'CANCELLED':
        bg = const Color(0xFFE2E8F0);
        fg = const Color(0xFF334155);
        label = 'Cancelled';
        break;
      default:
        bg = const Color(0xFFF1F5F9);
        fg = const Color(0xFF475569);
        label = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
