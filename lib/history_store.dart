import 'models.dart';

export 'history_store_open_io.dart'
    if (dart.library.js_interop) 'history_store_open_web.dart';

/// "2026-12-04"
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Archive des commandes des jours passés, rangées par jour.
abstract class HistoryStore {
  Future<List<Order>> load(DateTime day);

  /// Ajoute (ou remplace, à id égal) des commandes dans le jour donné.
  Future<void> append(DateTime day, List<Order> orders);

  /// Jours archivés, du plus récent au plus ancien.
  Future<List<DateTime>> days();

  Future<void> purgeBefore(DateTime limit);
}
