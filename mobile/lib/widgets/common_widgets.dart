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

String optimizeImageUrl(String url, {int maxWidth = 360}) {
  if (url.contains('res.cloudinary.com') &&
      url.contains('/upload/') &&
      !url.contains('/upload/f_auto')) {
    return url.replaceFirst(
      '/upload/',
      '/upload/f_auto,q_auto:eco,w_$maxWidth,c_limit/',
    );
  }
  return url;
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
    final decodeW = (width * 2).round().clamp(96, 480);
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.network(
        optimizeImageUrl(url!, maxWidth: decodeW),
        width: width,
        height: height,
        cacheWidth: decodeW,
        gaplessPlayback: true,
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
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Icon(
        fallbackIcon,
        color: const Color(0xFF9CA3AF),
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
        fg = const Color(0xFFB45309);
        label = 'Pending Confirmation';
        break;
      case 'CONFIRMED':
        bg = const Color(0xFFDBEAFE);
        fg = const Color(0xFF1D4ED8);
        label = 'Confirmed';
        break;
      case 'PREPARING':
        bg = const Color(0xFFEDE9FE);
        fg = const Color(0xFF6D28D9);
        label = 'Preparing';
        break;
      case 'READY_FOR_DELIVERY':
        bg = const Color(0xFFF3E8FF);
        fg = const Color(0xFF7E22CE);
        label = 'Ready';
        break;
      case 'OUT_FOR_DELIVERY':
        bg = const Color(0xFFCFFAFE);
        fg = const Color(0xFF0E7490);
        label = 'Out for Delivery';
        break;
      case 'DELIVERED':
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF15803D);
        label = 'Delivered';
        break;
      case 'REJECTED':
        bg = const Color(0xFFFEE2E2);
        fg = const Color(0xFFB91C1C);
        label = 'Rejected';
        break;
      case 'CANCELLED':
        bg = const Color(0xFFF1F5F9);
        fg = const Color(0xFF475569);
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
