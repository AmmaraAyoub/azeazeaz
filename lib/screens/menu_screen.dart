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

/// Création (product == null) ou modification d'un produit,
/// y compris ses options (groupes de choix avec suppléments).
class ProductEditDialog extends StatefulWidget {
  final AppState state;
  final Product? product;
  const ProductEditDialog({super.key, required this.state, this.product});

  @override
  State<ProductEditDialog> createState() => _ProductEditDialogState();
}

String _priceText(int cents) => formatPrice(cents).replaceAll(' €', '');

class _ChoiceDraft {
  final TextEditingController name;
  final TextEditingController price;
  _ChoiceDraft(String n, int cents)
      : name = TextEditingController(text: n),
        price = TextEditingController(text: _priceText(cents));
  void dispose() {
    name.dispose();
    price.dispose();
  }
}

class _GroupDraft {
  final TextEditingController name;
  bool required;
  final String prefix;
  final List<_ChoiceDraft> choices;

  _GroupDraft(String n, {this.required = true, this.prefix = '', List<_ChoiceDraft>? choices})
      : name = TextEditingController(text: n),
        choices = choices ?? [];

  factory _GroupDraft.from(OptionGroup g) => _GroupDraft(
        g.name,
        required: g.required,
        prefix: g.prefix,
        choices: [for (final c in g.choices) _ChoiceDraft(c.name, c.priceDelta)],
      );

  void dispose() {
    name.dispose();
    for (final c in choices) {
      c.dispose();
    }
  }
}

class _ProductEditDialogState extends State<ProductEditDialog> {
  late final _name = TextEditingController(text: widget.product?.name ?? '');
  late final _category = TextEditingController(text: widget.product?.category ?? '');
  late final _desc = TextEditingController(text: widget.product?.description ?? '');
  late final _price = TextEditingController(
      text: widget.product == null ? '' : _priceText(widget.product!.price));
  late final List<_GroupDraft> _groups = [
    for (final g in widget.product?.optionGroups ?? const <OptionGroup>[]) _GroupDraft.from(g),
  ];
  String? _error;

  @override
  void dispose() {
    for (final g in _groups) {
      g.dispose();
    }
    _name.dispose();
    _category.dispose();
    _desc.dispose();
    _price.dispose();
    super.dispose();
  }

  void _addGroup() => setState(() => _groups.add(
      _GroupDraft('', choices: [_ChoiceDraft('', 0), _ChoiceDraft('', 0)])));

  void _copyFrom(Product source) => setState(() {
        for (final g in source.optionGroups) {
          _groups.add(_GroupDraft.from(g));
        }
      });

  void _save() {
    final name = _name.text.trim();
    final category = _category.text.trim();
    final price = parsePrice(_price.text);
    if (name.isEmpty || category.isEmpty || price == null) {
      setState(() => _error = 'Nom, catégorie et prix valide obligatoires.');
      return;
    }

    final groups = <OptionGroup>[];
    for (final g in _groups) {
      final gName = g.name.text.trim();
      if (gName.isEmpty) {
        setState(() => _error = 'Chaque groupe d\'options doit avoir un nom (ex : Taille).');
        return;
      }
      if (g.choices.isEmpty) {
        setState(() => _error = 'Le groupe « $gName » doit avoir au moins un choix.');
        return;
      }
      final choices = <OptionChoice>[];
      for (final c in g.choices) {
        final cName = c.name.text.trim();
        final cPrice = parsePrice(c.price.text.isEmpty ? '0' : c.price.text);
        if (cName.isEmpty || cPrice == null) {
          setState(() => _error =
              'Dans « $gName », chaque choix doit avoir un nom et un supplément valide (0 si aucun).');
          return;
        }
        choices.add(OptionChoice(cName, cPrice));
      }
      groups.add(OptionGroup(
          name: gName, required: g.required, prefix: g.prefix, choices: choices));
    }

    final p = widget.product;
    if (p == null) {
      widget.state.addProduct(
          name: name,
          category: category,
          price: price,
          description: _desc.text.trim(),
          optionGroups: groups);
    } else {
      widget.state.updateProduct(p,
          name: name,
          category: category,
          price: price,
          description: _desc.text.trim(),
          optionGroups: groups);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final sources = widget.state.products
        .where((p) => p.optionGroups.isNotEmpty && p != widget.product)
        .toList();

    return AlertDialog(
      title: Text(widget.product == null ? 'Nouveau produit' : 'Modifier le produit'),
      content: SizedBox(
        width: 640,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _name,
                      autofocus: widget.product == null,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Nom'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _price,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: _groups.isEmpty ? 'Prix' : 'Prix de base',
                        hintText: 'ex : 5,50',
                        suffixText: '€',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _category,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                    labelText: 'Catégorie', helperText: 'Touchez une catégorie ou écrivez-en une nouvelle'),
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
                minLines: 1,
                decoration: const InputDecoration(labelText: 'Description (facultatif)'),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Expanded(
                    child: Text('Options',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                  if (sources.isNotEmpty)
                    PopupMenuButton<Product>(
                      tooltip: 'Copier les options d\'un autre produit',
                      onSelected: _copyFrom,
                      itemBuilder: (_) => [
                        for (final p in sources)
                          PopupMenuItem(
                            value: p,
                            child: Text(
                                '${p.name} (${p.optionGroups.map((g) => g.name).join(', ')})'),
                          ),
                      ],
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.copy_all, size: 20, color: scheme.primary),
                            const SizedBox(width: 6),
                            Text('Copier d\'un produit',
                                style: TextStyle(
                                    color: scheme.primary, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    onPressed: _addGroup,
                    icon: const Icon(Icons.add),
                    label: const Text('Ajouter un groupe'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _groups.isEmpty
                    ? 'Aucune option : le produit s\'ajoute directement au panier.\n'
                        'Ajoutez un groupe pour proposer un choix (Taille, Sauce, Supplément…).'
                    : 'Le prix final = prix de base + suppléments des choix sélectionnés.',
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
              ),
              for (var gi = 0; gi < _groups.length; gi++) _groupCard(gi, scheme),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_error!,
                      style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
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

  Widget _groupCard(int gi, ColorScheme scheme) {
    final g = _groups[gi];
    return Card(
      margin: const EdgeInsets.only(top: 12),
      color: scheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: g.name,
                    textCapitalization: TextCapitalization.sentences,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    decoration: const InputDecoration(
                      labelText: 'Nom du groupe',
                      hintText: 'ex : Taille, Sauce, Supplément',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: true, label: Text('Obligatoire')),
                    ButtonSegment(value: false, label: Text('Facultatif')),
                  ],
                  selected: {g.required},
                  onSelectionChanged: (s) => setState(() => g.required = s.first),
                ),
                IconButton(
                  tooltip: 'Supprimer le groupe',
                  color: scheme.error,
                  onPressed: () => setState(() => _groups.removeAt(gi).dispose()),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (var ci = 0; ci < g.choices.length; ci++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const Icon(Icons.subdirectory_arrow_right, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: g.choices[ci].name,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          labelText: 'Choix ${ci + 1}',
                          hintText: 'ex : Grande',
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 130,
                      child: TextField(
                        controller: g.choices[ci].price,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'Supplément',
                          prefixText: '+ ',
                          suffixText: '€',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Retirer ce choix',
                      onPressed: () => setState(() => g.choices.removeAt(ci).dispose()),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => setState(() => g.choices.add(_ChoiceDraft('', 0))),
                icon: const Icon(Icons.add),
                label: const Text('Ajouter un choix'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
