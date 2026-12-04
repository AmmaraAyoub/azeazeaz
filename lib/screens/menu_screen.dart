import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../format.dart';
import '../main.dart';
import '../models.dart';
import 'home_screen.dart';

/// Gestion du menu : prix, ruptures, ajout / suppression de produits.
class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const Text('Menu',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: () async {
                  if (await confirm(context,
                      title: 'Réinitialiser le menu ?',
                      message:
                          "Tous les prix et produits reviennent au menu d'origine. Les commandes ne sont pas touchées.",
                      confirmLabel: 'Réinitialiser',
                      destructive: true)) {
                    state.resetMenu();
                  }
                },
                icon: const Icon(Icons.restart_alt),
                label: const Text("Menu d'origine"),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) => ProductEditDialog(state: state),
                ),
                icon: const Icon(Icons.add),
                label: const Text('Ajouter un produit'),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              for (final cat in state.categories) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Text(cat.toUpperCase(),
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                          color: Theme.of(context).colorScheme.primary)),
                ),
                for (final p in state.productsIn(cat)) _ProductRow(product: p, state: state),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ProductRow extends StatelessWidget {
  final Product product;
  final AppState state;
  const _ProductRow({required this.product, required this.state});

  @override
  Widget build(BuildContext context) {
    final p = product;
    final subtitle = [
      if (p.description.isNotEmpty) p.description,
      if (p.optionGroups.isNotEmpty) 'Options : ${p.optionGroups.map((g) => g.name).join(', ')}',
    ].join('\n');

    return ListTile(
      title: Text(p.name,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            decoration: p.available ? null : TextDecoration.lineThrough,
          )),
      subtitle: subtitle.isEmpty ? null : Text(subtitle),
      onTap: () => showDialog(
        context: context,
        builder: (_) => ProductEditDialog(state: state, product: p),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 90,
            child: Text(formatPrice(p.price),
                textAlign: TextAlign.right,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 16),
          Text(p.available ? 'Dispo' : 'Rupture',
              style: TextStyle(color: p.available ? Colors.green : Colors.red)),
          Switch(
            value: p.available,
            onChanged: (v) => state.updateProduct(p, available: v),
          ),
          IconButton(
            tooltip: 'Supprimer',
            onPressed: () async {
              if (await confirm(context,
                  title: 'Supprimer ${p.name} ?',
                  message: 'Le produit sera retiré du menu.',
                  confirmLabel: 'Supprimer',
                  destructive: true)) {
                state.deleteProduct(p);
              }
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }
}

/// Création (product == null) ou modification d'un produit.
class ProductEditDialog extends StatefulWidget {
  final AppState state;
  final Product? product;
  const ProductEditDialog({super.key, required this.state, this.product});

  @override
  State<ProductEditDialog> createState() => _ProductEditDialogState();
}

class _ProductEditDialogState extends State<ProductEditDialog> {
  late final _name = TextEditingController(text: widget.product?.name ?? '');
  late final _category = TextEditingController(text: widget.product?.category ?? '');
  late final _desc = TextEditingController(text: widget.product?.description ?? '');
  late final _price = TextEditingController(
      text: widget.product == null
          ? ''
          : formatPrice(widget.product!.price).replaceAll(' €', ''));
  // Un champ par supplément d'option (groupe -> choix).
  late final List<List<TextEditingController>> _optCtrls = [
    for (final g in widget.product?.optionGroups ?? const <OptionGroup>[])
      [
        for (final c in g.choices)
          TextEditingController(text: formatPrice(c.priceDelta).replaceAll(' €', '')),
      ],
  ];
  String? _error;

  @override
  void dispose() {
    for (final row in _optCtrls) {
      for (final c in row) {
        c.dispose();
      }
    }
    _name.dispose();
    _category.dispose();
    _desc.dispose();
    _price.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    final category = _category.text.trim();
    final price = parsePrice(_price.text);
    if (name.isEmpty || category.isEmpty || price == null) {
      setState(() => _error = 'Nom, catégorie et prix valide obligatoires.');
      return;
    }
    final optionPrices = [
      for (final row in _optCtrls) [for (final c in row) parsePrice(c.text)],
    ];
    if (optionPrices.any((row) => row.any((v) => v == null))) {
      setState(() => _error = 'Un supplément est invalide (ex : 2 ou 1,50).');
      return;
    }
    final p = widget.product;
    if (p == null) {
      widget.state.addProduct(
          name: name, category: category, price: price, description: _desc.text.trim());
    } else {
      widget.state.updateProduct(p,
          name: name,
          category: category,
          price: price,
          description: _desc.text.trim(),
          optionPrices: [
            for (final row in optionPrices) [for (final v in row) v!],
          ]);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final hasOptions = widget.product?.optionGroups.isNotEmpty ?? false;
    return AlertDialog(
      title: Text(widget.product == null ? 'Nouveau produit' : 'Modifier le produit'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _name,
                autofocus: widget.product == null,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Nom'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Prix (€)',
                  hintText: 'ex : 5,50',
                  helperText: hasOptions
                      ? 'Prix de base (petite taille, sans option). Les suppléments sont ajoutés automatiquement.'
                      : null,
                  helperMaxLines: 2,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _category,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Catégorie'),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final c in widget.state.categories)
                    ActionChip(
                      label: Text(c),
                      onPressed: () => setState(() => _category.text = c),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _desc,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Description (facultatif)'),
              ),
              if (hasOptions) ...[
                const SizedBox(height: 20),
                const Text('Suppléments des options (€)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const Text('0 = pas de supplément', style: TextStyle(fontSize: 12)),
                for (var g = 0; g < _optCtrls.length; g++) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 4),
                    child: Text(widget.product!.optionGroups[g].name,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (var c = 0; c < _optCtrls[g].length; c++)
                        SizedBox(
                          width: 145,
                          child: TextField(
                            controller: _optCtrls[g][c],
                            keyboardType:
                                const TextInputType.numberWithOptions(decimal: true),
                            decoration: InputDecoration(
                              labelText: widget.product!.optionGroups[g].choices[c].name,
                              prefixText: '+ ',
                              suffixText: '€',
                              isDense: true,
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_error!, style: const TextStyle(color: Colors.red)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        FilledButton(onPressed: _save, child: const Text('Enregistrer')),
      ],
    );
  }
}
