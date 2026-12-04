import 'package:atelier18_caisse/app_state.dart';
import 'package:atelier18_caisse/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('parcours complet : commande, préparation, retour arrière',
      (tester) async {
    tester.view.physicalSize = const Size(1340, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final state = AppState(await SharedPreferences.getInstance());
    await tester.pumpWidget(CaisseApp(state: state));

    // Ajout d'un pilon (catégorie par défaut : Poulet)
    await tester.tap(find.text('Pilon de poulet x3'));
    await tester.pump();

    // Pizza grande via la fenêtre d'options
    await tester.tap(find.widgetWithText(ChoiceChip, 'Pizzas'));
    await tester.pump();
    await tester.tap(find.text('Chicken'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grande (+2 €)'));
    await tester.pump();
    expect(find.text('Ajouter · 8 €'), findsOneWidget);
    await tester.tap(find.text('Ajouter · 8 €'));
    await tester.pumpAndSettle();

    expect(find.text('10,80 €'), findsOneWidget); // 2,80 + 8
    await tester.tap(find.text('Valider'));
    await tester.pump();
    expect(state.inProgressOrders.length, 1);

    // Écran des commandes en cours
    await tester.tap(find.text('En cours'));
    await tester.pumpAndSettle();
    expect(find.text('#1'), findsOneWidget);
    expect(find.text('0/2 prêt(s)'), findsOneWidget);
    await tester.tap(find.text('1 × Pilon de poulet x3'));
    await tester.pump();
    expect(find.text('1/2 prêt(s)'), findsOneWidget);
    await tester.tap(find.text('1 × Chicken'));
    await tester.pump();
    await tester.tap(find.text('Terminée'));
    await tester.pumpAndSettle();
    expect(find.text('Aucune commande en cours'), findsOneWidget);

    // Historique puis retour arrière
    await tester.tap(find.text('Historique'));
    await tester.pumpAndSettle();
    expect(find.text('10,80 €'), findsWidgets);
    await tester.tap(find.text('Remettre en cours'));
    await tester.pumpAndSettle();
    expect(state.inProgressOrders.length, 1);
    expect(find.text('2/2 prêt(s)'), findsOneWidget);
  });
}
