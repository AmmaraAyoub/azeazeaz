import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../format.dart';
import '../main.dart';
import '../models.dart';
import 'home_screen.dart';

/// Commandes en cours : une colonne par commande, de la plus ancienne
/// (à gauche) à la plus récente.
class OrdersScreen extends StatefulWidget {
  final void Function(Order) onEdit;
  const OrdersScreen({super.key, required this.onEdit});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Rafraîchit le temps d'attente affiché.
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final orders = state.inProgressOrders;

    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_outline, size: 80, color: Colors.green.shade400),
            const SizedBox(height: 12),
            const Text('Aucune commande en cours', style: TextStyle(fontSize: 22)),
          ],
        ),
      );
    }

    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.all(12),
      itemCount: orders.length,
      separatorBuilder: (_, _) => const SizedBox(width: 12),
      itemBuilder: (_, i) => SizedBox(
        width: 330,
        child: OrderCard(order: orders[i], state: state, onEdit: widget.onEdit),
      ),
    );
  }
}

/// Couleurs du mode de service, pour les reconnaître d'un coup d'œil.
const takeawayColor = Color(0xFF6A1B9A); // violet
const dineInColor = Color(0xFF1565C0); // bleu

class OrderCard extends StatelessWidget {
  final Order order;
  final AppState state;
  final void Function(Order) onEdit;
  const OrderCard(
      {super.key, required this.order, required this.state, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final elapsed = DateTime.now().difference(order.createdAt);
    final Color headerColor;
    if (elapsed.inMinutes >= 25) {
      headerColor = Colors.red.shade200;
    } else if (elapsed.inMinutes >= 15) {
      headerColor = Colors.orange.shade200;
    } else {
      headerColor = scheme.primaryContainer;
    }
    final progress = order.lines.isEmpty ? 0.0 : order.doneCount / order.lines.length;

    final modeColor = order.takeaway ? takeawayColor : dineInColor;

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: modeColor, width: 3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Bande de couleur : à emporter (violet) / sur place (bleu).
          Container(
            color: modeColor,
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(order.takeaway ? Icons.shopping_bag : Icons.restaurant,
                    color: Colors.white, size: 22),
                const SizedBox(width: 8),
                Text(order.takeaway ? 'À EMPORTER' : 'SUR PLACE',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1)),
              ],
            ),
          ),
          Container(
            color: headerColor,
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(order.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                    ),
                  ],
                ),
                Text('${formatTime(order.createdAt)} · ${formatElapsed(elapsed)}',
                    style: const TextStyle(fontSize: 15)),
              ],
            ),
          ),
          LinearProgressIndicator(value: progress, minHeight: 6, color: Colors.green),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
            child: Text('${order.doneCount}/${order.lines.length} prêt(s)',
                style: TextStyle(color: scheme.onSurfaceVariant)),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 4),
              children: [
                for (final l in order.lines)
                  _LineCheckTile(line: l, onTap: () => state.toggleLineDone(order, l)),
                if (order.note.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.all(10),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.yellow.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('Note : ${order.note}',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
            child: Row(
              children: [
                const Text('Total', style: TextStyle(fontSize: 16)),
                const Spacer(),
                Text(formatPrice(order.total),
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Annuler la commande',
                  color: scheme.error,
                  onPressed: () async {
                    if (await confirm(context,
                        title: 'Annuler ${order.label} ?',
                        message:
                            'La commande ira dans l\'historique (vous pourrez la restaurer).',
                        confirmLabel: 'Annuler la commande',
                        destructive: true)) {
                      state.cancelOrder(order);
                    }
                  },
                  icon: const Icon(Icons.cancel_outlined),
                ),
                IconButton(
                  tooltip: 'Modifier',
                  onPressed: () => onEdit(order),
                  icon: const Icon(Icons.edit_outlined),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.green.shade700,
                      minimumSize: const Size(0, 52),
                    ),
                    onPressed: () async {
                      if (!order.allDone &&
                          !await confirm(context,
                              title: 'Terminer ${order.label} ?',
                              message:
                                  'Tous les articles ne sont pas cochés. Terminer quand même ?',
                              confirmLabel: 'Terminer')) {
                        return;
                      }
                      state.completeOrder(order);
                    },
                    icon: const Icon(Icons.done_all),
                    label: const Text('Terminée',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LineCheckTile extends StatelessWidget {
  final OrderLine line;
  final VoidCallback onTap;
  const _LineCheckTile({required this.line, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final done = line.done;
    final faded = Theme.of(context).colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 2, 12, 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(value: done, onChanged: (_) => onTap()),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${line.quantity} × ${line.productName}',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        decoration: done ? TextDecoration.lineThrough : null,
                        color: done ? faded : null,
                      ),
                    ),
                    if (line.options.isNotEmpty)
                      Text(line.options.join(' · '),
                          style: TextStyle(fontSize: 14, color: faded)),
                    if (line.note.isNotEmpty)
                      Text('» ${line.note}',
                          style: const TextStyle(
                              fontSize: 14,
                              fontStyle: FontStyle.italic,
                              color: Colors.red,
                              fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
