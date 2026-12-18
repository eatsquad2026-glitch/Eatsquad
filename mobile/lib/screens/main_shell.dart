import 'package:material_ui/material_ui.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../state/auth_store.dart';
import '../state/cart_store.dart';
import 'cart/cart_screen.dart';
import 'home/home_screen.dart';
import 'orders/order_detail_screen.dart';
import 'orders/orders_screen.dart';
import 'profile/profile_screen.dart';

class MainShell extends StatefulWidget {
  final ApiClient api;
  final AuthStore authStore;
  final CartStore cartStore;

  const MainShell({
    super.key,
    required this.api,
    required this.authStore,
    required this.cartStore,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;
  final GlobalKey<OrdersScreenState> _ordersKey =
      GlobalKey<OrdersScreenState>();

  PlatformSettingsModel _settings = const PlatformSettingsModel();
  LegalDocModel _privacy = const LegalDocModel(
    title: 'Privacy Policy',
    lastUpdated: '',
    sections: [],
  );
  LegalDocModel _terms = const LegalDocModel(
    title: 'Terms & Conditions',
    lastUpdated: '',
    sections: [],
  );

  void _handleOrderPlaced(OrderModel order) {
    setState(() => _tabIndex = 2);
    _ordersKey.currentState?.loadOrders();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrderDetailScreen(
          api: widget.api,
          initialOrder: order,
          settings: _settings,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['', 'Your Cart', 'My Orders', 'Account'];

    return ListenableBuilder(
      listenable: widget.cartStore,
      builder: (context, _) {
        final cartCount = widget.cartStore.totalQuantity;

        return PopScope(
          canPop: _tabIndex == 0,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && _tabIndex != 0) {
              setState(() => _tabIndex = 0);
            }
          },
          child: Scaffold(
            appBar: (_tabIndex == 0 || _tabIndex == 3)
                ? null
                : AppBar(
                    leading: IconButton(
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: () => setState(() => _tabIndex = 0),
                    ),
                    title: Text(titles[_tabIndex]),
                  ),
          body: IndexedStack(
            index: _tabIndex,
            children: [
              HomeScreen(
                api: widget.api,
                authStore: widget.authStore,
                cartStore: widget.cartStore,
                onMetadataLoaded: (settings, privacy, terms) {
                  setState(() {
                    _settings = settings;
                    _privacy = privacy;
                    _terms = terms;
                  });
                },
                onOpenCartTab: () => setState(() => _tabIndex = 1),
              ),
              CartScreen(
                api: widget.api,
                authStore: widget.authStore,
                cartStore: widget.cartStore,
                settings: _settings,
                onOrderPlaced: _handleOrderPlaced,
              ),
              OrdersScreen(
                key: _ordersKey,
                api: widget.api,
                settings: _settings,
              ),
              ProfileScreen(
                authStore: widget.authStore,
                cartStore: widget.cartStore,
                settings: _settings,
                privacyPolicy: _privacy,
                terms: _terms,
              ),
            ],
          ),
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              color: Color(0xFF0D0F14),
              border: Border(
                top: BorderSide(color: Color(0x1AFFFFFF), width: 1),
              ),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                height: 66,
                child: Row(
                  children: [
                    _BottomNavItem(
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home_rounded,
                      label: 'Home',
                      selected: _tabIndex == 0,
                      onTap: () => setState(() => _tabIndex = 0),
                    ),
                    _BottomNavItem(
                      icon: Icons.shopping_cart_outlined,
                      activeIcon: Icons.shopping_cart_rounded,
                      label: 'Cart',
                      badgeCount: cartCount,
                      selected: _tabIndex == 1,
                      onTap: () => setState(() => _tabIndex = 1),
                    ),
                    _BottomNavItem(
                      icon: Icons.receipt_long_outlined,
                      activeIcon: Icons.receipt_long_rounded,
                      label: 'Orders',
                      selected: _tabIndex == 2,
                      onTap: () {
                        setState(() => _tabIndex = 2);
                        _ordersKey.currentState?.loadOrders();
                      },
                    ),
                    _BottomNavItem(
                      icon: Icons.person_outline_rounded,
                      activeIcon: Icons.person_rounded,
                      label: 'Profile',
                      selected: _tabIndex == 3,
                      onTap: () => setState(() => _tabIndex = 3),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        );
      },
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final int badgeCount;
  final VoidCallback onTap;

  const _BottomNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFFACC15);
    final color = selected ? gold : const Color(0xFFD1D5DB);

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Badge(
              isLabelVisible: badgeCount > 0,
              backgroundColor: gold,
              textColor: const Color(0xFF0A0B0E),
              label: Text(
                '$badgeCount',
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 10),
              ),
              child: Icon(selected ? activeIcon : icon, color: color, size: 24),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: selected ? 26 : 0,
              height: 3,
              decoration: BoxDecoration(
                color: selected ? gold : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
