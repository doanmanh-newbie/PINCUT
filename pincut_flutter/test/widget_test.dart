import 'package:flutter_test/flutter_test.dart';
import 'package:pincut/app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Ứng dụng khởi chạy với 3 tab chính', (tester) async {
    await tester.pumpWidget(const PincutApp());
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('PINCUT'), findsOneWidget);
    expect(find.text('Tường tôi'), findsOneWidget);
    expect(find.text('Chụp'), findsOneWidget);
    expect(find.text('Bạn bè'), findsOneWidget);
  });
}
