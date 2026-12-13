import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fireguardfrontend/main.dart';
import 'package:fireguardfrontend/Home.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as flutter_material;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('Local startup reaches login without Firebase or font downloads', (tester) async {
    await tester.pumpWidget(EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('ar')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      child: const MyApp(),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byIcon(Icons.feedback));
    await tester.pumpAndSettle();
    expect(find.text('Give your opinion'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Disposing splash before its timer fires does not navigate', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Arabic dashboard has Flutter Material localizations', (tester) async {
    SharedPreferences.setMockInitialValues({'system_code': 'abc123'});
    await tester.pumpWidget(EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('ar')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: const Locale('ar'),
      child: const MyApp(),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();
    final dashboard = find.byType(Home);
    expect(dashboard, findsOneWidget);
    expect(flutter_material.MaterialLocalizations.of(tester.element(dashboard)), isNotNull);
    expect(tester.takeException(), isNull);
  });
}
