import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taraz/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('dashboard loads with Persian interface', (tester) async {
    await tester.pumpWidget(const TarazApp());
    await tester.pumpAndSettle();

    expect(find.text('سلام، خوش آمدید'), findsOneWidget);
    expect(find.text('موجودی کل'), findsOneWidget);
  });
}
