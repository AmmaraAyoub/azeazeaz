import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../format.dart';
import '../models.dart';

class ProductChoice {
  final List<OptionChoice?> choices;
  final int quantity;
  final String note;
  const ProductChoice(this.choices, this.quantity, this.note);
}

/// Choix des options d'un produit (taille, base, sauce, gratiné, menu…).
class ProductDialog extends StatefulWidget {
  final Product product;
  const ProductDialog({super.key, required this.product});

  @override
  State<ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends State<ProductDialog> {
  late final List<OptionChoice?> _choices;
  int _qty = 1;
  final _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Groupes obligatoires : premier choix présélectionné.
    _choices = [
      for (final g in widget.product.optionGroups) g.required ? g.choices.first : null,
    ];
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final scheme = Theme.of(context).colorScheme;
    final unit = AppState.unitPrice(p, _choices);

    return AlertDialog(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
          if (p.description.isNotEmpty)
            Text(p.description,
                style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant)),
        ],
      ),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < p.optionGroups.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 6),
                  child: Text(
                    p.optionGroups[i].name + (p.optionGroups[i].required ? '' : ' · facultatif'),
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in p.optionGroups[i].choices)
                      ChoiceChip(
                        label: Text(
                          c.priceDelta > 0 ? '${c.name} (+${formatPrice(c.priceDelta)})' : c.name,
                          style: const TextStyle(fontSize: 16),
                        ),
                        selected: _choices[i] == c,
                        onSelected: (sel) => setState(() {
                          if (sel) {
                            _choices[i] = c;
                          } else if (!p.optionGroups[i].required) {
                            _choices[i] = null; // re-toucher pour retirer l'option
                          }
                        }),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text('Quantité',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(width: 12),
                  IconButton.filledTonal(
                    onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                    icon: const Icon(Icons.remove),
                  ),
                  SizedBox(
                    width: 40,
                    child: Text('$_qty',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  ),
                  IconButton.filledTonal(
                    onPressed: () => setState(() => _qty++),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Note (facultatif)',
                  hintText: 'ex : sans oignon',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(180, 52)),
          onPressed: () => Navigator.pop(
              context, ProductChoice(List.of(_choices), _qty, _noteCtrl.text.trim())),
          icon: const Icon(Icons.add_shopping_cart),
          label: Text('Ajouter · ${formatPrice(unit * _qty)}',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
