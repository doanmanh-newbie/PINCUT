import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pincut/data/booth_presets.dart';
import 'package:pincut/data/mock_data.dart';
import 'package:pincut/modals/settings_modal.dart';
import 'package:pincut/models/booth.dart';
import 'package:pincut/theme/neo.dart';

Widget _host({VoidCallback? onDelete}) => MaterialApp(
      home: RetroTheme(
        preset: appRetroThemes.first,
        child: Scaffold(
          body: Stack(children: [
            SettingsModal(
              currentUser: initialUsers.first, // username: minhanh.cut
              retroTheme: AppRetroThemeId.yellow,
              onSelectRetroTheme: (_) {},
              onChangeWallTheme: (_) {},
              onOpenVip: () {},
              onClose: () {},
              onSignOut: onDelete == null ? null : () {},
              onChangeAvatar: () {},
              onDeleteAccount: onDelete,
            ),
          ]),
        ),
      ),
    );

void main() {
  testWidgets('Chế độ demo không hiện nút xoá tài khoản', (tester) async {
    await tester.pumpWidget(_host());
    await tester.pumpAndSettle();
    expect(find.text('Xoá tài khoản'), findsNothing);
  });

  testWidgets('Chỉ xoá được khi gõ đúng username', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    var deleted = 0;
    await tester.pumpWidget(_host(onDelete: () => deleted++));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Xoá tài khoản'));
    await tester.tap(find.text('Xoá tài khoản'));
    await tester.pumpAndSettle();
    expect(find.text('Xoá tài khoản vĩnh viễn?'), findsOneWidget);

    // Gõ sai → bấm xoá không có tác dụng
    await tester.enterText(find.byType(TextField).last, 'nguoi.khac');
    await tester.pump();
    await tester.tap(find.text('Xoá vĩnh viễn'));
    await tester.pumpAndSettle();
    expect(deleted, 0);
    expect(find.text('Xoá tài khoản vĩnh viễn?'), findsOneWidget);

    // Gõ đúng username → xoá
    await tester.enterText(find.byType(TextField).last, '@minhanh.cut');
    await tester.pump();
    await tester.tap(find.text('Xoá vĩnh viễn'));
    await tester.pumpAndSettle();
    expect(deleted, 1);
    expect(find.text('Xoá tài khoản vĩnh viễn?'), findsNothing);
  });

  testWidgets('Huỷ thì không xoá', (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    var deleted = 0;
    await tester.pumpWidget(_host(onDelete: () => deleted++));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Xoá tài khoản'));
    await tester.tap(find.text('Xoá tài khoản'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Huỷ'));
    await tester.pumpAndSettle();
    expect(deleted, 0);
    expect(find.text('Xoá tài khoản vĩnh viễn?'), findsNothing);
  });
}
