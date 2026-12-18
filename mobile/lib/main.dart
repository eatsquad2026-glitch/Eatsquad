import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'screens/auth/login_screen.dart';
import 'screens/location/location_permission_screen.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';
import 'screens/splash_screen.dart';
import 'services/api_client.dart';
import 'state/auth_store.dart';
import 'state/cart_store.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final api = ApiClient();
  final authStore = AuthStore(api: api);
  final cartStore = CartStore();
  authStore.init();

  runApp(
    EatsquadCustomerApp(
      api: api,
      authStore: authStore,
      cartStore: cartStore,
    ),
  );
}

class EatsquadCustomerApp extends StatefulWidget {
  final ApiClient api;
  final AuthStore authStore;
  final CartStore cartStore;

  const EatsquadCustomerApp({
    super.key,
    required this.api,
    required this.authStore,
    required this.cartStore,
  });

  @override
  State<EatsquadCustomerApp> createState() => _EatsquadCustomerAppState();
}

class _EatsquadCustomerAppState extends State<EatsquadCustomerApp> {
  bool _splashDone = false;
  Timer? _splashTimer;

  @override
  void initState() {
    super.initState();
    _splashTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) {
        setState(() => _splashDone = true);
      }
    });
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Eatsquad',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: ListenableBuilder(
        listenable: widget.authStore,
        builder: (context, _) {
          Widget screen;
          if (!widget.authStore.initialized || !_splashDone) {
            screen = const SplashScreen(key: ValueKey('splash'));
          } else if (!widget.authStore.onboardingSeen) {
            screen = OnboardingScreen(
              key: const ValueKey('onboarding'),
              authStore: widget.authStore,
            );
          } else if (!widget.authStore.isAuthenticated) {
            screen = LoginScreen(
              key: const ValueKey('login'),
              authStore: widget.authStore,
            );
          } else if (!widget.authStore.locationResolved) {
            screen = LocationPermissionScreen(
              key: const ValueKey('location'),
              authStore: widget.authStore,
            );
          } else {
            screen = MainShell(
              key: const ValueKey('main'),
              api: widget.api,
              authStore: widget.authStore,
              cartStore: widget.cartStore,
            );
          }

          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: screen,
          );
        },
      ),
    );
  }
}
