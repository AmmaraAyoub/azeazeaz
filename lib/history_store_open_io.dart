import 'file_history_store.dart';
import 'history_store.dart';

/// Android : un fichier JSON par jour dans le stockage de l'application.
Future<HistoryStore?> openHistoryStore() async => FileHistoryStore.open();
