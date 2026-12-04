import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../models.dart';
import 'history_screen.dart';
import 'menu_screen.dart';
import 'new_order_screen.dart';
import 'orders_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  Future<void> _editOrder(Order order) async {
    final state = AppScope.read(context);
    if (state.cart.isNotEmpty && state.editingOrderId != order.id) {
      final ok = await confirm(
        context,
        title: 'Remplacer le panier ?',
        message:
            'Une commande est en cours de saisie. Elle sera effacée pour modifier ${order.label}.',
        confirmLabel: 'Remplacer',
      );
      if (!ok) return;
    }
    state.startEditing(order);
    setState(() => _tab = 0);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final inProgress = state.inProgressOrders.length;

    final pages = [
      const NewOrderScreen(),
      OrdersScreen(onEdit: _editOrder),
      HistoryScreen(onReopened: () => setState(() => _tab = 1)),
      const MenuScreen(),
    ];

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            NavigationRail(
              selectedIndex: _tab,
              onDestinationSelected: (i) => setState(() => _tab = i),
              labelType: NavigationRailLabelType.all,
              leading: const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  children: [
                    Text("L'ATELIER",
                        style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
                    Text('18TH',
                        style: TextStyle(color: gold, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
              destinations: [
                const NavigationRailDestination(
                  icon: Icon(Icons.add_shopping_cart_outlined),
                  selectedIcon: Icon(Icons.add_shopping_cart),
                  label: Text('Commande'),
                ),
                NavigationRailDestination(
                  icon: Badge(
                    isLabelVisible: inProgress > 0,
                    label: Text('$inProgress'),
                    child: const Icon(Icons.soup_kitchen_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: inProgress > 0,
                    label: Text('$inProgress'),
                    child: const Icon(Icons.soup_kitchen),
                  ),
                  label: const Text('En cours'),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.history),
                  label: Text('Historique'),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.restaurant_menu_outlined),
                  selectedIcon: Icon(Icons.restaurant_menu),
                  label: Text('Menu'),
                ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: IndexedStack(index: _tab, children: pages)),
          ],
        ),
      ),
    );
  }
}

/// Boîte de confirmation simple. Retourne true si l'utilisateur confirme.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirmer',
  bool destructive = false,
}) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Retour'),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error)
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return res ?? false;
}
