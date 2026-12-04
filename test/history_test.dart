import 'dart:io';

import 'package:atelier18_caisse/app_state.dart';
import 'package:atelier18_caisse/file_history_store.dart';
import 'package:atelier18_caisse/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tmp;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tmp = await Directory.systemTemp.createTemp('historique_');
  });
  tearDown(() => tmp.delete(recursive: true));

  Future<AppState> newState(DateTime Function() now) async =>
      AppState(await SharedPreferences.getInstance(), now: now, history: FileHistoryStore(tmp));

  Product byId(AppState s, String id) => s.products.firstWhere((p) => p.id == id);

  test('les jours passés sont archivés et consultables par date', () async {
    var now = DateTime(2026, 12, 4, 12);
    final s = await newState(() => now);

    s.addToCart(byId(s, 'mafe'));
    s.completeOrder(s.submitCart()!); // 7 €
    s.addToCart(byId(s, 'thieb'));
    s.completeOrder(s.submitCart()!); // 8 €
    s.addToCart(byId(s, 'eau'));
    s.cancelOrder(s.submitCart()!);
    s.addToCart(byId(s, 'yassa'));
    final pending = s.submitCart()!; // reste en cours le soir

    // Lendemain : redémarrage de l'appli
    now = DateTime(2026, 12, 5, 11);
    final s2 = await newState(() => now);
    await s2.archiveOldOrders();

    expect(s2.orders.length, 1, reason: 'seule la commande en cours reste en mémoire');
    expect(s2.inProgressOrders.single.id, pending.id);
    expect(s2.todayRevenue, 0);
    expect(s2.nextOrderNumber, 1);
    expect(File('${tmp.path}/2026-12-04.json').existsSync(), isTrue);

    final day1 = await s2.closedOrdersOn(DateTime(2026, 12, 4));
    expect(day1.length, 3);
    final sum = DaySummary.of(DateTime(2026, 12, 4), day1);
    expect(sum.doneCount, 2);
    expect(sum.cancelledCount, 1);
    expect(sum.revenue, 1500);

    // La commande d'hier terminée aujourd'hui compte pour hier.
    s2.completeOrder(s2.inProgressOrders.single);
    expect((await s2.closedOrdersOn(DateTime(2026, 12, 4))).length, 4);

    s2.addToCart(byId(s2, 'canette'));
    s2.completeOrder(s2.submitCart()!);
    await s2.archiveOldOrders(); // attend l'archivage lancé par submitCart
    expect(s2.orders.length, 1);
    final days = await s2.historyDays();
    expect(days.map((d) => d.day), [DateTime(2026, 12, 5), DateTime(2026, 12, 4)]);
    expect(days.first.revenue, 150);
    expect(days.last.revenue, 1500 + 400);
  });

  test("l'archive est purgée après un an", () async {
    final store = FileHistoryStore(tmp);
    final o = Order(id: 'x', number: 1, createdAt: DateTime(2025, 1, 1), lines: [], status: OrderStatus.done);
    await store.append(DateTime(2025, 1, 1), [o]);
    await store.append(DateTime(2026, 6, 1), [o]);
    await store.purgeBefore(DateTime(2026, 1, 1));
    expect(await store.days(), [DateTime(2026, 6, 1)]);
  });
}
