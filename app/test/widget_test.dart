import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ortak_hesap/app/settings.dart';
import 'package:ortak_hesap/data/repositories/local_repository.dart';
import 'package:ortak_hesap/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpApp(WidgetTester tester, {bool signedIn = true}) async {
  SharedPreferences.setMockInitialValues({});
  final settings = await SettingsController.load();
  await tester.pumpWidget(OrtakHesapApp(
    repository: LocalRepository(signedIn: signedIn),
    settings: settings,
  ));
  await tester.pumpAndSettle();
}

/// The big "Save expense" button sits at the bottom of a long form, so scroll
/// to it before tapping.
Future<void> _tapSave(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.text('Save expense'),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(find.text('Save expense'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('signed-out users start at onboarding (decision D1)', (tester) async {
    await _pumpApp(tester, signedIn: false);
    expect(find.text('Split expenses, not friendships'), findsOneWidget);
  });

  testWidgets('home lists the groups with balances computed from expenses',
      (tester) async {
    await _pumpApp(tester);
    expect(find.text('My Groups'), findsOneWidget);
    expect(find.text('Flat 4B'), findsOneWidget);
    expect(find.text('Eskişehir Trip'), findsOneWidget);
    expect(find.textContaining('120.00'), findsOneWidget); // Flat 4B: owed
    expect(find.textContaining('50.00'), findsWidgets); // Trip: you owe
  });

  testWidgets('add an expense and see it in the group', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Flat 4B'));
    await tester.pumpAndSettle();
    expect(find.text('Groceries'), findsOneWidget);

    await tester.tap(find.text('Add expense'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '100,00');
    await tester.enterText(find.byType(TextField).at(1), 'Detergent');
    await _tapSave(tester);

    expect(find.text('Detergent'), findsOneWidget);
  });

  testWidgets('empty description shows an inline error', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Flat 4B'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add expense'));
    await tester.pumpAndSettle();
    await _tapSave(tester);
    await tester.scrollUntilVisible(
      find.text('Add a short description'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Add a short description'), findsOneWidget);
    expect(find.text('Enter an amount greater than zero'), findsOneWidget);
  });

  testWidgets('balances screen suggests the PDF example payments', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('Flat 4B'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Balances'));
    await tester.pumpAndSettle();
    expect(find.text('Ayşe pays you'), findsOneWidget);
    expect(find.text('Mert pays you'), findsOneWidget);
  });
}
