// Modèles de données de l'application. Les prix sont stockés en centimes
// (int) pour éviter les erreurs d'arrondi.

class OptionChoice {
  final String name;
  final int priceDelta; // supplément en centimes

  const OptionChoice(this.name, [this.priceDelta = 0]);

  Map<String, dynamic> toJson() => {'name': name, 'priceDelta': priceDelta};

  factory OptionChoice.fromJson(Map<String, dynamic> j) =>
      OptionChoice(j['name'] as String, j['priceDelta'] as int? ?? 0);
}

/// Groupe d'options d'un produit (taille, base, sauce, gratiné, menu…).
/// Un seul choix possible par groupe.
class OptionGroup {
  final String name;
  final bool required;
  final List<OptionChoice> choices;

  /// Préfixe affiché sur le ticket de préparation (ex. "Sauce " -> "Sauce Piquant").
  final String prefix;

  const OptionGroup({
    required this.name,
    required this.choices,
    this.required = true,
    this.prefix = '',
  });

  String labelFor(OptionChoice c) => '$prefix${c.name}';

  /// Copie du groupe avec de nouveaux suppléments (un par choix, en centimes).
  OptionGroup withPrices(List<int> deltas) => OptionGroup(
        name: name,
        required: required,
        prefix: prefix,
        choices: [
          for (var i = 0; i < choices.length; i++)
            OptionChoice(choices[i].name, i < deltas.length ? deltas[i] : choices[i].priceDelta),
        ],
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'required': required,
        'prefix': prefix,
        'choices': choices.map((c) => c.toJson()).toList(),
      };

  factory OptionGroup.fromJson(Map<String, dynamic> j) => OptionGroup(
        name: j['name'] as String,
        required: j['required'] as bool? ?? true,
        prefix: j['prefix'] as String? ?? '',
        choices: (j['choices'] as List)
            .map((c) => OptionChoice.fromJson(c as Map<String, dynamic>))
            .toList(),
      );
}

class Product {
  final String id;
  String name;
  String category;
  String description;
  int price; // prix de base en centimes
  bool available;
  List<OptionGroup> optionGroups;

  Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    this.description = '',
    this.available = true,
    this.optionGroups = const [],
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'description': description,
        'price': price,
        'available': available,
        'optionGroups': optionGroups.map((g) => g.toJson()).toList(),
      };

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: j['id'] as String,
        name: j['name'] as String,
        category: j['category'] as String,
        description: j['description'] as String? ?? '',
        price: j['price'] as int,
        available: j['available'] as bool? ?? true,
        optionGroups: ((j['optionGroups'] as List?) ?? [])
            .map((g) => OptionGroup.fromJson(g as Map<String, dynamic>))
            .toList(),
      );
}

/// Une ligne de commande. Le nom et le prix sont copiés au moment de la
/// commande : modifier le menu ensuite ne change pas les commandes passées.
class OrderLine {
  final String id;
  final String productName;
  final int unitPrice; // prix unitaire options comprises, en centimes
  final List<String> options; // libellés des options choisies
  int quantity;
  String note;
  bool done;

  OrderLine({
    required this.id,
    required this.productName,
    required this.unitPrice,
    this.options = const [],
    this.quantity = 1,
    this.note = '',
    this.done = false,
  });

  int get total => unitPrice * quantity;

  OrderLine copy() => OrderLine(
        id: id,
        productName: productName,
        unitPrice: unitPrice,
        options: List.of(options),
        quantity: quantity,
        note: note,
        done: done,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'productName': productName,
        'unitPrice': unitPrice,
        'options': options,
        'quantity': quantity,
        'note': note,
        'done': done,
      };

  factory OrderLine.fromJson(Map<String, dynamic> j) => OrderLine(
        id: j['id'] as String,
        productName: j['productName'] as String,
        unitPrice: j['unitPrice'] as int,
        options: List<String>.from(j['options'] as List? ?? const []),
        quantity: j['quantity'] as int? ?? 1,
        note: j['note'] as String? ?? '',
        done: j['done'] as bool? ?? false,
      );
}

enum OrderStatus { inProgress, done, cancelled }

class Order {
  final String id;
  final int number; // numéro du jour (#1, #2…)
  final DateTime createdAt;
  String customerName;
  bool takeaway;
  String note;
  OrderStatus status;
  DateTime? closedAt;
  List<OrderLine> lines;

  Order({
    required this.id,
    required this.number,
    required this.createdAt,
    required this.lines,
    this.customerName = '',
    this.takeaway = false,
    this.note = '',
    this.status = OrderStatus.inProgress,
    this.closedAt,
  });

  int get total => lines.fold(0, (s, l) => s + l.total);
  int get doneCount => lines.where((l) => l.done).length;
  bool get allDone => lines.isNotEmpty && lines.every((l) => l.done);

  String get label =>
      customerName.trim().isEmpty ? '#$number' : '#$number · ${customerName.trim()}';

  Map<String, dynamic> toJson() => {
        'id': id,
        'number': number,
        'createdAt': createdAt.toIso8601String(),
        'customerName': customerName,
        'takeaway': takeaway,
        'note': note,
        'status': status.name,
        'closedAt': closedAt?.toIso8601String(),
        'lines': lines.map((l) => l.toJson()).toList(),
      };

  factory Order.fromJson(Map<String, dynamic> j) => Order(
        id: j['id'] as String,
        number: j['number'] as int,
        createdAt: DateTime.parse(j['createdAt'] as String),
        customerName: j['customerName'] as String? ?? '',
        takeaway: j['takeaway'] as bool? ?? false,
        note: j['note'] as String? ?? '',
        status: OrderStatus.values.byName(j['status'] as String),
        closedAt: j['closedAt'] == null
            ? null
            : DateTime.parse(j['closedAt'] as String),
        lines: (j['lines'] as List)
            .map((l) => OrderLine.fromJson(l as Map<String, dynamic>))
            .toList(),
      );
}
