import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'history_store.dart';
import 'models.dart';

/// Archive des commandes des jours passés : un fichier JSON par jour
/// (historique/2026-12-04.json) dans le stockage de l'application.
class FileHistoryStore implements HistoryStore {
  final Directory dir;
  FileHistoryStore(this.dir);

  static Future<FileHistoryStore> open() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/historique');
    await dir.create(recursive: true);
    return FileHistoryStore(dir);
  }

  File _file(DateTime day) => File('${dir.path}/${dayKey(day)}.json');

  @override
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
  @override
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
  @override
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

  @override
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
