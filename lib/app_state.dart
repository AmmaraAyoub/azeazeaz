import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'history_store.dart';
import 'menu_data.dart';
import 'models.dart';

/// État global de l'application : menu, panier, commandes.
/// Tout est enregistré sur la tablette (fonctionne sans internet).
class AppState extends ChangeNotifier {
  static const _menuKey = 'menu_v1';
  static const _ordersKey = 'orders_v1';

  /// Durée de conservation de l'historique.
  static const historyRetention = Duration(days: 366);

  final SharedPreferences _prefs;
  final DateTime Function() _now;

  /// Archive des jours passés (null dans certains tests : tout reste en mémoire).
  final HistoryStore? history;

  List<Product> products = [];
  List<Order> orders = [];

  // --- Panier (commande en cours de saisie) ---
  final List<OrderLine> cart = [];
  String cartCustomerName = '';
  bool cartTakeaway = false;
  String cartNote = '';

  /// Id de la commande en cours de modification (null = nouvelle commande).
  String? editingOrderId;

  int _idCounter = 0;

  AppState(this._prefs, {DateTime Function()? now, this.history})
    : _now = now ?? DateTime.now {
    _load();
  }

  static Future<AppState> create() async {
    SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      // Navigateur sans stockage disponible (version web) : données en mémoire.
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    }
    final state = AppState(prefs, history: await openHistoryStore());
    await state.archiveOldOrders();
    return state;
  }

  // ------------------------------------------------------------------
  // Chargement / sauvegarde
  // ------------------------------------------------------------------

  void _load() {
    final menuJson = _prefs.getString(_menuKey);
    if (menuJson != null) {
      try {
        products = (jsonDecode(menuJson) as List)
            .map((p) => Product.fromJson(p as Map<String, dynamic>))
            .toList();
      } catch (_) {
        products = buildDefaultMenu();
      }
    } else {
      products = buildDefaultMenu();
    }

    final ordersJson = _prefs.getString(_ordersKey);
    if (ordersJson != null) {
      try {
        orders = (jsonDecode(ordersJson) as List)
            .map((o) => Order.fromJson(o as Map<String, dynamic>))
            .toList();
      } catch (_) {
        orders = [];
      }
    }
    if (history == null) {
      final limit = _now().subtract(historyRetention);
      orders.removeWhere(
        (o) =>
            o.status != OrderStatus.inProgress && o.createdAt.isBefore(limit),
      );
    }
  }

  Future<void>? _archiving;

  /// Déplace les commandes terminées/annulées des jours passés dans l'archive
  /// (un fichier par jour). Les commandes du jour et celles en cours restent
  /// en mémoire.
  /// Si un archivage est déjà en cours, attend sa fin.
  Future<void> archiveOldOrders() {
    if (history == null) return Future.value();
    return _archiving ??= _archive().whenComplete(() => _archiving = null);
  }

  Future<void> _archive() async {
    final store = history!;
    {
      final old = orders
          .where(
            (o) => o.status != OrderStatus.inProgress && !_isToday(o.createdAt),
          )
          .toList();
      if (old.isNotEmpty) {
        final byDay = <String, List<Order>>{};
        for (final o in old) {
          byDay.putIfAbsent(dayKey(o.createdAt), () => []).add(o);
        }
        for (final list in byDay.values) {
          await store.append(list.first.createdAt, list);
        }
        // Une commande remise en cours pendant l'écriture reste en mémoire.
        orders.removeWhere(
          (o) => old.contains(o) && o.status != OrderStatus.inProgress,
        );
        _saveOrders();
        notifyListeners();
      }
      await store.purgeBefore(_now().subtract(historyRetention));
    }
  }

  void _saveMenu() => _prefs.setString(
    _menuKey,
    jsonEncode(products.map((p) => p.toJson()).toList()),
  );

  void _saveOrders() => _prefs.setString(
    _ordersKey,
    jsonEncode(orders.map((o) => o.toJson()).toList()),
  );

  String _newId() =>
      '${_now().microsecondsSinceEpoch.toRadixString(36)}_${_idCounter++}';

  // ------------------------------------------------------------------
  // Menu
  // ------------------------------------------------------------------

  List<String> get categories {
    final present = products.map((p) => p.category).toSet();
    return [
      ...defaultCategories.where(present.contains),
      ...present.where((c) => !defaultCategories.contains(c)).toList()..sort(),
    ];
  }

  List<Product> productsIn(String category) =>
      products.where((p) => p.category == category).toList();

  void updateProduct(
    Product p, {
    String? name,
    String? category,
    String? description,
    int? price,
    bool? available,
    List<List<int>>? optionPrices,
    List<OptionGroup>? optionGroups,
  }) {
    if (name != null) p.name = name;
    if (category != null) p.category = category;
    if (description != null) p.description = description;
    if (price != null) p.price = price;
    if (available != null) p.available = available;
    if (optionGroups != null) p.optionGroups = List.of(optionGroups);
    if (optionPrices != null) {
      p.optionGroups = [
        for (var i = 0; i < p.optionGroups.length; i++)
          i < optionPrices.length
              ? p.optionGroups[i].withPrices(optionPrices[i])
              : p.optionGroups[i],
      ];
    }
    _saveMenu();
    notifyListeners();
  }

  void addProduct({
    required String name,
    required String category,
    required int price,
    String description = '',
    List<OptionGroup> optionGroups = const [],
  }) {
    products.add(
      Product(
        id: 'custom_${_newId()}',
        name: name,
        category: category,
        price: price,
        description: description,
        optionGroups: List.of(optionGroups),
      ),
    );
    _saveMenu();
    notifyListeners();
  }

  void deleteProduct(Product p) {
    products.remove(p);
    _saveMenu();
    notifyListeners();
  }

  void resetMenu() {
    products = buildDefaultMenu();
    _saveMenu();
    notifyListeners();
  }

  // ------------------------------------------------------------------
  // Panier
  // ------------------------------------------------------------------

  /// Prix unitaire d'un produit avec les options choisies (une par groupe,
  /// null = pas de choix pour ce groupe).
  static int unitPrice(Product p, List<OptionChoice?> choices) =>
      p.price + choices.fold<int>(0, (s, c) => s + (c?.priceDelta ?? 0));

  void addToCart(
    Product p, {
    List<OptionChoice?> choices = const [],
    int quantity = 1,
    String note = '',
  }) {
    final labels = <String>[];
    for (var i = 0; i < choices.length && i < p.optionGroups.length; i++) {
      final c = choices[i];
      if (c != null) labels.add(p.optionGroups[i].labelFor(c));
    }
    final price = unitPrice(p, choices);

    // Même produit, mêmes options, sans note : on augmente la quantité.
    if (note.isEmpty) {
      for (final l in cart) {
        if (l.productName == p.name &&
            l.unitPrice == price &&
            l.note.isEmpty &&
            listEquals(l.options, labels)) {
          l.quantity += quantity;
          notifyListeners();
          return;
        }
      }
    }
    cart.add(
      OrderLine(
        id: _newId(),
        productName: p.name,
        unitPrice: price,
        options: labels,
        quantity: quantity,
        note: note,
      ),
    );
    notifyListeners();
  }

  void changeQuantity(OrderLine line, int delta) {
    line.quantity += delta;
    if (line.quantity <= 0) cart.remove(line);
    notifyListeners();
  }

  void removeLine(OrderLine line) {
    cart.remove(line);
    notifyListeners();
  }

  void setLineNote(OrderLine line, String note) {
    line.note = note.trim();
    notifyListeners();
  }

  void setCartInfo({String? customerName, bool? takeaway, String? note}) {
    if (customerName != null) cartCustomerName = customerName;
    if (takeaway != null) cartTakeaway = takeaway;
    if (note != null) cartNote = note;
    notifyListeners();
  }

  int get cartTotal => cart.fold(0, (s, l) => s + l.total);
  int get cartItemCount => cart.fold(0, (s, l) => s + l.quantity);

  void clearCart() {
    cart.clear();
    cartCustomerName = '';
    cartTakeaway = false;
    cartNote = '';
    editingOrderId = null;
    notifyListeners();
  }

  /// Charge une commande existante dans le panier pour la modifier.
  void startEditing(Order o) {
    cart
      ..clear()
      ..addAll(o.lines.map((l) => l.copy()));
    cartCustomerName = o.customerName;
    cartTakeaway = o.takeaway;
    cartNote = o.note;
    editingOrderId = o.id;
    notifyListeners();
  }

  Order? get editingOrder =>
      orders.where((o) => o.id == editingOrderId).firstOrNull;

  /// Valide le panier : crée une commande, ou enregistre les modifications.
  /// Retourne la commande concernée, ou null si le panier est vide.
  Order? submitCart() {
    if (cart.isEmpty) return null;
    final lines = cart.map((l) => l.copy()).toList();
    Order? result;

    final editing = editingOrder;
    if (editing != null) {
      // Une ligne dont la quantité a augmenté n'est plus "faite".
      final before = {for (final l in editing.lines) l.id: l};
      for (final l in lines) {
        final old = before[l.id];
        if (old != null && l.quantity > old.quantity) l.done = false;
      }
      editing
        ..lines = lines
        ..customerName = cartCustomerName.trim()
        ..takeaway = cartTakeaway
        ..note = cartNote.trim();
      result = editing;
    } else {
      result = Order(
        id: _newId(),
        number: nextOrderNumber,
        createdAt: _now(),
        lines: lines,
        customerName: cartCustomerName.trim(),
        takeaway: cartTakeaway,
        note: cartNote.trim(),
      );
      orders.add(result);
      archiveOldOrders(); // utile si la tablette reste allumée plusieurs jours
    }
    _saveOrders();
    clearCart();
    return result;
  }

  // ------------------------------------------------------------------
  // Commandes
  // ------------------------------------------------------------------

  bool _isToday(DateTime d) {
    final n = _now();
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }

  /// Numérotation remise à 1 chaque jour.
  int get nextOrderNumber {
    final today = orders.where((o) => _isToday(o.createdAt));
    if (today.isEmpty) return 1;
    return today.map((o) => o.number).reduce((a, b) => a > b ? a : b) + 1;
  }

  List<Order> get inProgressOrders =>
      orders.where((o) => o.status == OrderStatus.inProgress).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  /// Commandes terminées ou annulées du jour, les plus récentes d'abord.
  List<Order> get todayClosedOrders =>
      orders
          .where(
            (o) => o.status != OrderStatus.inProgress && _isToday(o.createdAt),
          )
          .toList()
        ..sort(
          (a, b) =>
              (b.closedAt ?? b.createdAt).compareTo(a.closedAt ?? a.createdAt),
        );

  int get todayDoneCount => orders
      .where((o) => o.status == OrderStatus.done && _isToday(o.createdAt))
      .length;

  int get todayRevenue => orders
      .where((o) => o.status == OrderStatus.done && _isToday(o.createdAt))
      .fold(0, (s, o) => s + o.total);

  void toggleLineDone(Order o, OrderLine l) {
    l.done = !l.done;
    _saveOrders();
    notifyListeners();
  }

  void completeOrder(Order o) => _setStatus(o, OrderStatus.done);
  void cancelOrder(Order o) => _setStatus(o, OrderStatus.cancelled);

  /// Remet une commande terminée/annulée dans les commandes en cours
  /// (les cases déjà cochées sont conservées).
  void reopenOrder(Order o) => _setStatus(o, OrderStatus.inProgress);

  void _setStatus(Order o, OrderStatus s) {
    o.status = s;
    o.closedAt = s == OrderStatus.inProgress ? null : _now();
    if (editingOrderId == o.id && s != OrderStatus.inProgress) clearCart();
    _saveOrders();
    notifyListeners();
  }

  // ------------------------------------------------------------------
  // Historique par date
  // ------------------------------------------------------------------

  DateTime get today => dateOnly(_now());

  bool isToday(DateTime d) => _isToday(d);

  /// Commandes terminées/annulées passées un jour donné (les plus récentes d'abord).
  Future<List<Order>> closedOrdersOn(DateTime day) async {
    final key = dayKey(day);
    final fromMemory = orders.where(
      (o) => o.status != OrderStatus.inProgress && dayKey(o.createdAt) == key,
    );
    final byId = <String, Order>{};
    if (history != null && !_isToday(day)) {
      for (final o in await history!.load(day)) {
        byId[o.id] = o;
      }
    }
    for (final o in fromMemory) {
      byId[o.id] = o;
    }
    // Une commande archivée puis remise en cours n'apparaît pas deux fois.
    final inProgressIds = orders
        .where((o) => o.status == OrderStatus.inProgress)
        .map((o) => o.id)
        .toSet();
    byId.removeWhere((id, _) => inProgressIds.contains(id));
    return byId.values.toList()..sort(
      (a, b) =>
          (b.closedAt ?? b.createdAt).compareTo(a.closedAt ?? a.createdAt),
    );
  }

  /// Jours ayant de l'activité, du plus récent au plus ancien, avec leur récap.
  /// Jours ayant de l'activité (sans charger leur contenu).
  Future<List<DateTime>> historyDates() async {
    final keys = <String, DateTime>{};
    for (final o in orders.where((o) => o.status != OrderStatus.inProgress)) {
      keys[dayKey(o.createdAt)] = dateOnly(o.createdAt);
    }
    if (history != null) {
      for (final d in await history!.days()) {
        keys[dayKey(d)] = d;
      }
    }
    return keys.values.toList()..sort((a, b) => b.compareTo(a));
  }

  Future<DaySummary> summaryOn(DateTime day) async =>
      DaySummary.of(day, await closedOrdersOn(day));

  /// Tous les jours avec leur récap (charge tout : réservé aux tests / petits volumes).
  Future<List<DaySummary>> historyDays() async =>
      [for (final d in await historyDates()) await summaryOn(d)];
}

/// Récapitulatif d'une journée.
class DaySummary {
  final DateTime day;
  final int doneCount;
  final int cancelledCount;
  final int revenue;

  const DaySummary(this.day, this.doneCount, this.cancelledCount, this.revenue);

  factory DaySummary.of(DateTime day, List<Order> closed) {
    final done = closed.where((o) => o.status == OrderStatus.done);
    return DaySummary(
      day,
      done.length,
      closed.where((o) => o.status == OrderStatus.cancelled).length,
      done.fold(0, (s, o) => s + o.total),
    );
  }
}
