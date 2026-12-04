import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../main.dart';
import '../models.dart';

/// Commandes terminées / annulées du jour, avec possibilité de revenir
/// en arrière (remettre une commande en cours).
class HistoryScreen extends StatelessWidget {
  final VoidCallback onReopened;
  const HistoryScreen({super.key, required this.onReopened});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final orders = state.todayClosedOrders;
    final cancelled = orders.where((o) => o.status == OrderStatus.cancelled).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _StatCard(label: 'Commandes terminées', value: '${state.todayDoneCount}'),
              const SizedBox(width: 12),
              _StatCard(label: 'Total encaissé du jour', value: formatPrice(state.todayRevenue)),
              const SizedBox(width: 12),
              _StatCard(label: 'Annulées', value: '$cancelled'),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: orders.isEmpty
              ? const Center(
                  child: Text("Aucune commande terminée aujourd'hui",
                      style: TextStyle(fontSize: 18)))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: orders.length,
                  itemBuilder: (context, i) {
                    final o = orders[i];
                    final cancelledOrder = o.status == OrderStatus.cancelled;
                    return Card(
                      child: ExpansionTile(
                        leading: Icon(
                          cancelledOrder ? Icons.cancel : Icons.check_circle,
                          color: cancelledOrder ? Colors.red : Colors.green,
                          size: 32,
                        ),
                        title: Text(
                          o.label,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            decoration: cancelledOrder ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        subtitle: Text(
                          '${cancelledOrder ? 'Annulée' : 'Terminée'}'
                          ' à ${formatTime(o.closedAt ?? o.createdAt)}'
                          ' · passée à ${formatTime(o.createdAt)}'
                          ' · ${o.takeaway ? 'À emporter' : 'Sur place'}'
                          ' · ${o.lines.fold(0, (s, l) => s + l.quantity)} article(s)',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(formatPrice(o.total),
                                style: const TextStyle(
                                    fontSize: 20, fontWeight: FontWeight.w800)),
                            const SizedBox(width: 12),
                            OutlinedButton.icon(
                              onPressed: () {
                                state.reopenOrder(o);
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(SnackBar(
                                    content: Text('${o.label} remise en cours'),
                                    duration: const Duration(seconds: 2),
                                  ));
                                onReopened();
                              },
                              icon: const Icon(Icons.undo),
                              label: const Text('Remettre en cours'),
                            ),
                          ],
                        ),
                        children: [
                          for (final l in o.lines)
                            ListTile(
                              dense: true,
                              title: Text('${l.quantity} × ${l.productName}'),
                              subtitle: l.options.isEmpty && l.note.isEmpty
                                  ? null
                                  : Text([
                                      ...l.options,
                                      if (l.note.isNotEmpty) '» ${l.note}',
                                    ].join(' · ')),
                              trailing: Text(formatPrice(l.total)),
                            ),
                          if (o.note.isNotEmpty)
                            ListTile(dense: true, title: Text('Note : ${o.note}')),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  const _StatCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Card(
        color: scheme.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 15)),
              Text(value, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
            ],
          ),
        ),
      ),
    );
  }
}
