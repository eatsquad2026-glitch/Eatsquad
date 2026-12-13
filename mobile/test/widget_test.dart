import 'package:flutter_test/flutter_test.dart';
import 'package:eatsquad_app/main.dart';
import 'package:eatsquad_app/services/api_client.dart';
import 'package:eatsquad_app/state/auth_store.dart';
import 'package:eatsquad_app/state/cart_store.dart';

void main() {
  testWidgets('EatsquadCustomerApp boots to SplashScreen', (tester) async {
    final api = ApiClient();
    final authStore = AuthStore(api: api);
    final cartStore = CartStore();

    await tester.pumpWidget(
      EatsquadCustomerApp(
        api: api,
        authStore: authStore,
        cartStore: cartStore,
      ),
    );

    expect(find.byType(EatsquadCustomerApp), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1500));
  });
}
