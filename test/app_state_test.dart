import 'package:atelier18_caisse/app_state.dart';
import 'package:atelier18_caisse/format.dart';
import 'package:atelier18_caisse/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> newState({DateTime Function()? now}) async {
  final prefs = await SharedPreferences.getInstance();
  return AppState(prefs, now: now);
}

Product byId(AppState s, String id) => s.products.firstWhere((p) => p.id == id);

OptionChoice choice(Product p, int group, String name) =>
    p.optionGroups[group].choices.firstWhere((c) => c.name == name);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('format des prix', () {
    expect(formatPrice(150), '1,50 €');
    expect(formatPrice(800), '8 €');
    expect(formatPrice(80), '0,80 €');
    expect(parsePrice('5,50'), 550);
    expect(parsePrice('2.8'), 280);
    expect(parsePrice('7 €'), 700);
    expect(parsePrice('abc'), isNull);
  });

  test('prix du menu', () async {
    final s = await newState();
    expect(byId(s, 'brochette').price, 150);
    expect(byId(s, 'sw_cesar').price, 900);
    expect(byId(s, 'caprisun').price, 80);
    expect(byId(s, 'yassa').price, 400);
  });

  test('calcul du total avec options', () async {
    final s = await newState();
    final croosty = byId(s, 'croosty');
    // Grand (+2) + Boursin + Piquant + gratiné Raclette (+2) + menu Canette (+1) = 11 €
    s.addToCart(croosty, choices: [
      choice(croosty, 0, 'Grand'),
      choice(croosty, 1, 'Boursin'),
      choice(croosty, 2, 'Piquant'),
      choice(croosty, 3, 'Raclette'),
      choice(croosty, 4, 'Canette'),
    ]);
    expect(s.cart.single.unitPrice, 1100);
    expect(s.cart.single.options,
        ['Grand', 'Base Boursin', 'Sauce Piquant', 'Gratiné Raclette', 'Menu + Canette']);

    final pizza = byId(s, 'pz_chicken');
    s.addToCart(pizza, choices: [choice(pizza, 0, 'Grande')], quantity: 2); // 2 × 8
    final cesar = byId(s, 'sw_cesar');
    s.addToCart(cesar, choices: [choice(cesar, 0, 'Bissap')]); // 9 + 1
    s.addToCart(byId(s, 'brochette'));
    s.addToCart(byId(s, 'brochette')); // fusionné : 2 × 1,50

    expect(s.cart.length, 4);
    expect(s.cartTotal, 1100 + 1600 + 1000 + 300);

    final line = s.cart.last;
    s.changeQuantity(line, -1);
    expect(s.cartTotal, 1100 + 1600 + 1000 + 150);
    s.changeQuantity(line, -1);
    expect(s.cart.length, 3);
  });

  test('cycle de vie d\'une commande et retour arrière', () async {
    final s = await newState();
    s.addToCart(byId(s, 'mafe'));
    s.addToCart(byId(s, 'canette'));
    s.setCartInfo(customerName: 'Moussa', takeaway: true);
    final o1 = s.submitCart()!;
    expect(o1.number, 1);
    expect(o1.total, 850);
    expect(o1.label, '#1 · Moussa');
    expect(s.cart, isEmpty);
    expect(s.cartCustomerName, '');

    s.addToCart(byId(s, 'thieb'));
    final o2 = s.submitCart()!;
    expect(o2.number, 2);
    expect(s.inProgressOrders.map((o) => o.number), [1, 2]);

    // Cocher / décocher
    s.toggleLineDone(o1, o1.lines.first);
    expect(o1.doneCount, 1);
    s.toggleLineDone(o1, o1.lines.first);
    expect(o1.doneCount, 0);
    s.toggleLineDone(o1, o1.lines[0]);
    s.toggleLineDone(o1, o1.lines[1]);
    expect(o1.allDone, isTrue);

    s.completeOrder(o1);
    expect(s.inProgressOrders.single, o2);
    expect(s.todayRevenue, 850);
    expect(s.todayDoneCount, 1);

    // Retour arrière : la commande revient avec ses cases cochées.
    s.reopenOrder(o1);
    expect(s.inProgressOrders.length, 2);
    expect(o1.allDone, isTrue);
    expect(s.todayRevenue, 0);

    s.cancelOrder(o2);
    expect(s.todayClosedOrders.single, o2);
    expect(s.todayRevenue, 0);
  });

  test('modification d\'une commande', () async {
    final s = await newState();
    s.addToCart(byId(s, 'mafe'));
    s.addToCart(byId(s, 'canette'));
    final o = s.submitCart()!;
    s.toggleLineDone(o, o.lines[0]); // mafé prêt
    s.toggleLineDone(o, o.lines[1]); // canette prête

    s.startEditing(o);
    expect(s.cart.length, 2);
    s.changeQuantity(s.cart[1], 1); // 2 canettes
    s.addToCart(byId(s, 'tiramisu'));
    final edited = s.submitCart()!;

    expect(identical(edited, o), isTrue);
    expect(s.orders.length, 1);
    expect(o.number, 1);
    expect(o.total, 700 + 300 + 300);
    expect(o.lines[0].done, isTrue); // inchangé
    expect(o.lines[1].done, isFalse); // quantité augmentée
    expect(o.lines[2].done, isFalse); // nouveau
    expect(s.editingOrderId, isNull);
  });

  test('sauvegarde et numérotation par jour', () async {
    var now = DateTime(2026, 12, 4, 12);
    final s = await newState(now: () => now);
    s.addToCart(byId(s, 'eau'));
    s.submitCart();
    s.updateProduct(byId(s, 'eau'), price: 120, available: false);

    // Rechargement (redémarrage de l'appli)
    final s2 = await newState(now: () => now);
    expect(s2.orders.length, 1);
    expect(byId(s2, 'eau').price, 120);
    expect(byId(s2, 'eau').available, isFalse);
    expect(s2.nextOrderNumber, 2);

    // Le lendemain, la numérotation repart à 1.
    now = DateTime(2026, 12, 5, 9);
    expect(s2.nextOrderNumber, 1);
  });

  test('menu : ajout, suppression, réinitialisation', () async {
    final s = await newState();
    final n = s.products.length;
    s.addProduct(name: 'Jus de bouye', category: 'Boissons', price: 250);
    expect(s.products.length, n + 1);
    s.addProduct(name: 'Frites', category: 'Accompagnements', price: 250);
    expect(s.categories.last, 'Accompagnements');
    s.deleteProduct(byId(s, 'mafe'));
    expect(s.products.any((p) => p.id == 'mafe'), isFalse);
    s.resetMenu();
    expect(s.products.length, n);
  });

  test('modifier les suppléments des options', () async {
    final s = await newState();
    final pizza = byId(s, 'pz_chicken');
    s.updateProduct(pizza, price: 650, optionPrices: [
      [0, 250]
    ]);
    s.addToCart(pizza, choices: [pizza.optionGroups[0].choices[1]]);
    expect(s.cart.single.unitPrice, 900);
    // Les autres pizzas ne changent pas.
    expect(byId(s, 'pz_chef').optionGroups[0].choices[1].priceDelta, 200);
    final s2 = await newState();
    expect(byId(s2, 'pz_chicken').optionGroups[0].choices[1].priceDelta, 250);
  });

  test('nouveau produit avec options', () async {
    final s = await newState();
    s.addProduct(
      name: 'Pizza Kebab',
      category: 'Pizzas',
      price: 700,
      optionGroups: const [
        OptionGroup(name: 'Taille', choices: [OptionChoice('Petite'), OptionChoice('Grande', 250)]),
        OptionGroup(
            name: 'Supplément', required: false, choices: [OptionChoice('Œuf', 50)]),
      ],
    );
    final p = s.products.last;
    s.addToCart(p, choices: [p.optionGroups[0].choices[1], p.optionGroups[1].choices[0]]);
    expect(s.cart.single.unitPrice, 1000);
    expect(s.cart.single.options, ['Grande', 'Œuf']);

    // Suppression d'un groupe d'options
    s.updateProduct(p, optionGroups: [p.optionGroups[0]]);
    final s2 = await newState();
    expect(s2.products.last.optionGroups.single.name, 'Taille');
  });
}
