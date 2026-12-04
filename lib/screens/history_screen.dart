import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../format.dart';
import '../history_store.dart';
import '../main.dart';
import '../models.dart';

/// Historique : commandes terminées / annulées d'un jour (aujourd'hui par
/// défaut, ou n'importe quel jour passé), avec le récapitulatif du jour.
/// Pour aujourd'hui, on peut remettre une commande en cours.
class HistoryScreen extends StatefulWidget {
  final VoidCallback onReopened;
  const HistoryScreen({super.key, required this.onReopened});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  /// null = aujourd'hui (suit le changement de jour automatiquement).
  DateTime? _day;

  void _goTo(AppState state, DateTime day) =>
      setState(() => _day = state.isToday(day) ? null : dateOnly(day));

  Future<void> _pickDay(AppState state) async {
    final picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => _DayPickerDialog(state: state),
    );
    if (picked != null) _goTo(state, picked);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final day = _day ?? state.today;
    final isToday = _day == null;
    final scheme = Theme.of(context).colorScheme;

    final header = Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Row(
        children: [
          IconButton.filledTonal(
            tooltip: 'Jour précédent',
            onPressed: () => _goTo(state, day.subtract(const Duration(days: 1))),
            icon: const Icon(Icons.chevron_left),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
              onPressed: () => _pickDay(state),
              icon: const Icon(Icons.calendar_month),
              label: Text(
                isToday ? "Aujourd'hui · ${formatDayLong(day)}" : formatDayLong(day),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            tooltip: 'Jour suivant',
            onPressed: isToday ? null : () => _goTo(state, day.add(const Duration(days: 1))),
            icon: const Icon(Icons.chevron_right),
          ),
          if (!isToday) ...[
            const SizedBox(width: 8),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
              onPressed: () => setState(() => _day = null),
              child: const Text("Aujourd'hui"),
            ),
          ],
        ],
      ),
    );

    final Widget body;
    if (isToday) {
      body = _DayView(
        orders: state.todayClosedOrders,
        canReopen: true,
        onReopened: widget.onReopened,
      );
    } else {
      body = FutureBuilder<List<Order>>(
        // Recalculé quand le jour ou l'état change.
        key: ValueKey('${dayKey(day)}-${state.orders.length}'),
        future: state.closedOrdersOn(day),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          return _DayView(orders: snap.data!, canReopen: false, onReopened: widget.onReopened);
        },
      );
    }

    return ColoredBox(
      color: scheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [header, Expanded(child: body)],
      ),
    );
  }
}

class _DayView extends StatelessWidget {
  final List<Order> orders;
  final bool canReopen;
  final VoidCallback onReopened;
  const _DayView({required this.orders, required this.canReopen, required this.onReopened});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.read(context);
    final summary = DaySummary.of(DateTime.now(), orders);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _StatCard(label: 'Commandes terminées', value: '${summary.doneCount}'),
              const SizedBox(width: 12),
              _StatCard(label: 'Total encaissé', value: formatPrice(summary.revenue)),
              const SizedBox(width: 12),
              _StatCard(label: 'Annulées', value: '${summary.cancelledCount}'),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: orders.isEmpty
              ? const Center(
                  child: Text('Aucune commande terminée ce jour-là',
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
                            if (canReopen) ...[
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

/// Liste des jours ayant de l'activité, avec le récap de chacun.
class _DayPickerDialog extends StatelessWidget {
  final AppState state;
  const _DayPickerDialog({required this.state});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Choisir un jour'),
      content: SizedBox(
        width: 560,
        height: 480,
        child: FutureBuilder<List<DateTime>>(
          future: state.historyDates(),
          builder: (context, snap) {
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final days = snap.data!;
            if (days.isEmpty) {
              return const Center(child: Text('Aucun historique pour le moment.'));
            }
            // Le récap de chaque jour n'est chargé que quand la ligne s'affiche.
            return ListView.separated(
              itemCount: days.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final day = days[i];
                final label = formatDayLong(day);
                return FutureBuilder<DaySummary>(
                  future: state.summaryOn(day),
                  builder: (context, s) {
                    final d = s.data;
                    return ListTile(
                      leading: const Icon(Icons.event),
                      title: Text(
                        state.isToday(day) ? "Aujourd'hui · $label" : label,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(d == null
                          ? '…'
                          : '${d.doneCount} commande(s)'
                              '${d.cancelledCount > 0 ? ' · ${d.cancelledCount} annulée(s)' : ''}'),
                      trailing: Text(d == null ? '' : formatPrice(d.revenue),
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      onTap: () => Navigator.pop(context, day),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer')),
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
