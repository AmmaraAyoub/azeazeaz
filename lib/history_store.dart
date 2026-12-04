import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'models.dart';

/// "2026-12-04"
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Archive des commandes des jours passés : un fichier JSON par jour
/// (historique/2026-12-04.json) dans le stockage de l'application.
class HistoryStore {
  final Directory dir;
  HistoryStore(this.dir);

  static Future<HistoryStore> open() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/historique');
    await dir.create(recursive: true);
    return HistoryStore(dir);
  }

  File _file(DateTime day) => File('${dir.path}/${dayKey(day)}.json');

  Future<List<Order>> load(DateTime day) async {
    final f = _file(day);
    if (!await f.exists()) return [];
    try {
      return (jsonDecode(await f.readAsString()) as List)
          .map((o) => Order.fromJson(o as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Ajoute (ou remplace, à id égal) des commandes dans le fichier du jour.
  Future<void> append(DateTime day, List<Order> orders) async {
    final existing = await load(day);
    final byId = {for (final o in existing) o.id: o};
    for (final o in orders) {
      byId[o.id] = o;
    }
    final list = byId.values.toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final f = _file(day);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(jsonEncode(list.map((o) => o.toJson()).toList()), flush: true);
    await tmp.rename(f.path);
  }

  /// Jours archivés, du plus récent au plus ancien.
  Future<List<DateTime>> days() async {
    if (!await dir.exists()) return [];
    final re = RegExp(r'^(\d{4})-(\d{2})-(\d{2})\.json$');
    final result = <DateTime>[];
    await for (final e in dir.list()) {
      final m = re.firstMatch(e.uri.pathSegments.last);
      if (m != null) {
        result.add(DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!)));
      }
    }
    result.sort((a, b) => b.compareTo(a));
    return result;
  }

  Future<void> purgeBefore(DateTime limit) async {
    for (final d in await days()) {
      if (d.isBefore(dateOnly(limit))) {
        try {
          await _file(d).delete();
        } catch (_) {}
      }
    }
  }
}
