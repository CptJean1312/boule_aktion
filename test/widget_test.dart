import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:boule_aktion/main.dart';

void main() {
  testWidgets('App boots into the Boule tracker shell', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const BouleAktionApp());
    await tester.pumpAndSettle();

    expect(find.text('Antifaschistische Boule Aktion'), findsOneWidget);
    expect(find.text('Auf Schweine Werfen'), findsOneWidget);
  });
}
