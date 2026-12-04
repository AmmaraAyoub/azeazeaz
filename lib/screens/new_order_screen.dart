import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../format.dart';
import '../main.dart';
import '../models.dart';
import 'home_screen.dart';
import 'product_dialog.dart';

/// Prise de commande : produits à gauche, panier à droite.
class NewOrderScreen extends StatefulWidget {
  const NewOrderScreen({super.key});

  @override
  State<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends State<NewOrderScreen> {
  String? _category;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final cats = state.categories;
    final category =
        (_category != null && cats.contains(_category)) ? _category! : cats.firstOrNull;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 64,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  children: [
                    for (final c in cats)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(c, style: const TextStyle(fontSize: 16)),
                          selected: c == category,
                          onSelected: (_) => setState(() => _category = c),
                        ),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: category == null
                    ? const Center(child: Text('Aucun produit dans le menu.'))
                    : GridView.extent(
                        maxCrossAxisExtent: 220,
                        childAspectRatio: 1.25,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        padding: const EdgeInsets.all(12),
                        children: [
                          for (final p in state.productsIn(category))
                            _ProductCard(product: p, onTap: () => _addProduct(p)),
                        ],
                      ),
              ),
            ],
          ),
        ),
        const VerticalDivider(width: 1),
        const SizedBox(width: 400, child: _CartPanel()),
      ],
    );
  }

  Future<void> _addProduct(Product p) async {
    final state = AppScope.read(context);
    if (p.optionGroups.isEmpty) {
      state.addToCart(p);
      return;
    }
    final res = await showDialog<ProductChoice>(
      context: context,
      builder: (_) => ProductDialog(product: p),
    );
    if (res != null) {
      state.addToCart(p, choices: res.choices, quantity: res.quantity, note: res.note);
    }
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;
  const _ProductCard({required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final p = product;
    final hasVariablePrice = p.optionGroups
        .any((g) => g.required && g.choices.any((c) => c.priceDelta > 0));
    final priceText = hasVariablePrice ? 'dès ${formatPrice(p.price)}' : formatPrice(p.price);

    return Opacity(
      opacity: p.available ? 1 : 0.4,
      child: Card(
        clipBehavior: Clip.antiAlias,
        color: scheme.surfaceContainerLow,
        child: InkWell(
          onTap: p.available ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Expanded(
                  child: Text(
                    p.description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                  ),
                ),
                Row(
                  children: [
                    Text(priceText,
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: scheme.primary)),
                    const Spacer(),
                    if (!p.available)
                      const Text('RUPTURE',
                          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red))
                    else if (p.optionGroups.isNotEmpty)
                      Icon(Icons.tune, size: 18, color: scheme.onSurfaceVariant),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CartPanel extends StatefulWidget {
  const _CartPanel();

  @override
  State<_CartPanel> createState() => _CartPanelState();
}

class _CartPanelState extends State<_CartPanel> {
  final _nameCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _sync(TextEditingController c, String value) {
    if (c.text != value) c.text = value;
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    _sync(_nameCtrl, state.cartCustomerName);
    _sync(_noteCtrl, state.cartNote);

    final editing = state.editingOrder;
    final title = editing != null
        ? 'Modification ${editing.label}'
        : 'Nouvelle commande #${state.nextOrderNumber}';

    return Container(
      color: scheme.surfaceContainerLowest,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: editing != null ? Colors.orange.shade100 : scheme.primaryContainer,
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(title,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                ),
                if (editing != null)
                  TextButton(
                    onPressed: state.clearCart,
                    child: const Text('Abandonner'),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nom du client (facultatif)',
                prefixIcon: Icon(Icons.person_outline),
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => state.setCartInfo(customerName: v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                    value: false, label: Text('Sur place'), icon: Icon(Icons.restaurant)),
                ButtonSegment(
                    value: true, label: Text('À emporter'), icon: Icon(Icons.shopping_bag)),
              ],
              selected: {state.cartTakeaway},
              onSelectionChanged: (s) => state.setCartInfo(takeaway: s.first),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: state.cart.isEmpty
                ? Center(
                    child: Text('Touchez un produit pour l\'ajouter',
                        style: TextStyle(color: scheme.onSurfaceVariant)),
                  )
                : ListView.separated(
                    itemCount: state.cart.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) => _CartLineTile(line: state.cart[i], state: state),
                  ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(
                labelText: 'Note sur la commande',
                prefixIcon: Icon(Icons.sticky_note_2_outlined),
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => state.setCartInfo(note: v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text('TOTAL (${state.cartItemCount} art.)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ),
                Text(formatPrice(state.cartTotal),
                    style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: Row(
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 56)),
                  onPressed: state.cart.isEmpty && editing == null
                      ? null
                      : () async {
                          if (await confirm(context,
                              title: 'Vider le panier ?',
                              message: 'Tous les articles seront retirés.',
                              confirmLabel: 'Vider',
                              destructive: true)) {
                            state.clearCart();
                          }
                        },
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Vider'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 56)),
                    onPressed: state.cart.isEmpty ? null : () => _submit(state),
                    icon: const Icon(Icons.check),
                    label: Text(editing != null ? 'Enregistrer' : 'Valider',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _submit(AppState state) {
    final wasEditing = state.editingOrderId != null;
    final order = state.submitCart();
    if (order == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(wasEditing
            ? 'Commande ${order.label} modifiée · ${formatPrice(order.total)}'
            : 'Commande ${order.label} envoyée · ${formatPrice(order.total)}'),
        duration: const Duration(seconds: 2),
      ));
  }
}

class _CartLineTile extends StatelessWidget {
  final OrderLine line;
  final AppState state;
  const _CartLineTile({required this.line, required this.state});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line.productName,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                if (line.options.isNotEmpty)
                  Text(line.options.join(' · '),
                      style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
                if (line.note.isNotEmpty)
                  Text('» ${line.note}',
                      style: const TextStyle(
                          fontSize: 13, fontStyle: FontStyle.italic, color: Colors.red)),
                const SizedBox(height: 4),
                Text(
                  line.quantity > 1
                      ? '${line.quantity} × ${formatPrice(line.unitPrice)} = ${formatPrice(line.total)}'
                      : formatPrice(line.total),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Moins',
            onPressed: () => state.changeQuantity(line, -1),
            icon: const Icon(Icons.remove_circle_outline),
          ),
          Text('${line.quantity}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          IconButton(
            tooltip: 'Plus',
            onPressed: () => state.changeQuantity(line, 1),
            icon: const Icon(Icons.add_circle_outline),
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'note') {
                final note = await editText(context,
                    title: 'Note pour ${line.productName}',
                    initial: line.note,
                    hint: 'ex : sans oignon, bien cuit…');
                if (note != null) state.setLineNote(line, note);
              } else if (v == 'delete') {
                state.removeLine(line);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'note',
                child: ListTile(leading: Icon(Icons.edit_note), title: Text('Note')),
              ),
              PopupMenuItem(
                value: 'delete',
                child: ListTile(leading: Icon(Icons.delete_outline), title: Text('Supprimer')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Petite boîte de saisie de texte. Retourne null si annulé.
Future<String?> editText(BuildContext context,
    {required String title, String initial = '', String? hint}) {
  final ctrl = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        decoration: InputDecoration(hintText: hint),
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
        FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const Text('OK')),
      ],
    ),
  );
}
