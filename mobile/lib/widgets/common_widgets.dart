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
    if (url == null ||
        url!.trim().isEmpty ||
        url!.contains('default_image.png')) {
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
        bg = const Color(0x24FACC15);
        fg = const Color(0xFFFACC15);
        label = 'Order Placed';
        break;
      case 'CONFIRMED':
        bg = const Color(0x243B82F6);
        fg = const Color(0xFF93C5FD);
        label = 'Confirmed';
        break;
      case 'PREPARING':
        bg = const Color(0x248B5CF6);
        fg = const Color(0xFFC4B5FD);
        label = 'Preparing';
        break;
      case 'READY_FOR_DELIVERY':
        bg = const Color(0x24A855F7);
        fg = const Color(0xFFD8B4FE);
        label = 'Ready';
        break;
      case 'OUT_FOR_DELIVERY':
        bg = const Color(0x2406B6D4);
        fg = const Color(0xFF67E8F9);
        label = 'Out for Delivery';
        break;
      case 'DELIVERED':
        bg = const Color(0x2422C55E);
        fg = const Color(0xFF4ADE80);
        label = 'Delivered';
        break;
      case 'REJECTED':
        bg = const Color(0x24EF4444);
        fg = const Color(0xFFFCA5A5);
        label = 'Rejected';
        break;
      case 'CANCELLED':
        bg = const Color(0x2494A3B8);
        fg = const Color(0xFFCBD5E1);
        label = 'Cancelled';
        break;
      default:
        bg = const Color(0x2494A3B8);
        fg = const Color(0xFFCBD5E1);
        label = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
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
