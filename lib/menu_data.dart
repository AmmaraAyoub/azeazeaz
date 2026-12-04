import 'models.dart';

/// Ordre d'affichage des catégories.
const List<String> defaultCategories = [
  'Poulet',
  'Barquettes',
  'Plats',
  'Pizzas',
  'Croosty',
  'Sandwiches',
  'Boissons',
  'Desserts',
];

// Menu "+1 € avec boisson" : sandwiches et Croosty.
const OptionGroup _menuBoisson = OptionGroup(
  name: 'En menu avec boisson (+1 €)',
  required: false,
  prefix: 'Menu + ',
  choices: [
    OptionChoice('Canette', 100),
    OptionChoice('Eau', 100),
    OptionChoice('Cristaline aromatisée', 100),
    OptionChoice('Bissap', 100),
    OptionChoice('Gingembre', 100),
    OptionChoice('Capri-Sun', 100),
  ],
);

const OptionGroup _taillePizza = OptionGroup(
  name: 'Taille',
  choices: [OptionChoice('Petite'), OptionChoice('Grande', 200)],
);

Product _pizza(String id, String name, String base, String desc) => Product(
      id: id,
      name: name,
      category: 'Pizzas',
      price: 600,
      description: '$base · $desc',
      optionGroups: const [_taillePizza],
    );

Product _sandwich(String id, String name, int price, String desc) => Product(
      id: id,
      name: name,
      category: 'Sandwiches',
      price: price,
      description: desc,
      optionGroups: const [_menuBoisson],
    );

/// Menu de L'Atelier 18th (d'après les cartes du restaurant).
List<Product> buildDefaultMenu() => [
      // --- Poulet ---
      Product(id: 'brochette', name: 'Brochette de poulet', category: 'Poulet', price: 150),
      Product(id: 'pilon', name: 'Pilon de poulet x3', category: 'Poulet', price: 280),
      Product(id: 'cuisse', name: 'Cuisse de poulet', category: 'Poulet', price: 300),
      Product(id: 'tenders', name: 'Tenders 3 pièces', category: 'Poulet', price: 500),

      // --- Barquettes ---
      Product(
        id: 'riz_oignons',
        name: 'Riz sauce oignons poulet',
        category: 'Barquettes',
        price: 400,
      ),
      Product(
        id: 'pates_creme',
        name: 'Pâtes à la crème poulet',
        category: 'Barquettes',
        price: 400,
        optionGroups: const [
          OptionGroup(
            name: 'Option gratinée',
            required: false,
            choices: [OptionChoice('Gratinée au fromage', 200)],
          ),
        ],
      ),

      // --- Plats ---
      Product(id: 'yassa', name: 'Yassa poulet', category: 'Plats', price: 400),
      Product(id: 'mafe', name: 'Mafé', category: 'Plats', price: 700),
      Product(id: 'thieb', name: 'Thiéb poisson', category: 'Plats', price: 800),

      // --- Pizzas (petite 6 € / grande 8 €) ---
      _pizza('pz_margherita', 'Margherita', 'Base tomate', 'Sauce tomate, fromage'),
      _pizza('pz_vege', 'Végé', 'Base tomate', 'Fromage, poivron, oignon, olive'),
      _pizza('pz_pecheur', 'Pêcheur', 'Base tomate', 'Fromage, thon, œuf'),
      _pizza('pz_4fromages', 'Quatre fromages', 'Base tomate',
          'Emmental, mozza, chèvre, raclette'),
      _pizza('pz_chef', 'Chef', 'Base tomate', 'Fromage, viande hachée, merguez'),
      _pizza('pz_boursin', 'Boursin', 'Base crème fraîche',
          'Fromage, viande hachée, pommes de terre, Boursin'),
      _pizza('pz_milano', 'Milano', 'Base crème fraîche',
          'Fromage, lardons, œuf, pommes de terre'),
      _pizza('pz_chicken', 'Chicken', 'Base crème fraîche',
          'Fromage, poulet, poivron, oignon'),
      _pizza('pz_chevre_miel', 'Chèvre miel', 'Base crème fraîche',
          'Fromage, miel, fromage de chèvre'),
      _pizza('pz_chicago', 'Chicago', 'Base crème fraîche',
          'Fromage, viande hachée, œuf, cheddar'),

      // --- Croosty (petit 6 € / grand 8 €) ---
      Product(
        id: 'croosty',
        name: 'Croosty',
        category: 'Croosty',
        price: 600,
        description: 'Riz, poulet, oignons crispy',
        optionGroups: const [
          OptionGroup(
            name: 'Taille',
            choices: [OptionChoice('Petit'), OptionChoice('Grand', 200)],
          ),
          OptionGroup(
            name: 'Base',
            prefix: 'Base ',
            choices: [OptionChoice('Originale'), OptionChoice('Boursin')],
          ),
          OptionGroup(
            name: 'Sauce',
            prefix: 'Sauce ',
            choices: [
              OptionChoice('Sucré'),
              OptionChoice('Piquant'),
              OptionChoice('Sucré-piquant'),
            ],
          ),
          OptionGroup(
            name: 'Option gratinée (+2 €)',
            required: false,
            prefix: 'Gratiné ',
            choices: [
              OptionChoice('Cheddar', 200),
              OptionChoice('Raclette', 200),
              OptionChoice('Mozza', 200),
            ],
          ),
          _menuBoisson,
        ],
      ),

      // --- Sandwiches ---
      _sandwich('sw_dakarois', 'Le Dakarois', 500, 'Thon cuisiné, œuf, mayo'),
      _sandwich('sw_tunisien', 'Le Tunisien', 550,
          'Thon, œuf, pomme de terre, mayo, harissa'),
      _sandwich('sw_oriental', "L'Oriental", 650,
          'Poulet rôti, oignon rouge, poivron, sauce verte, mayo'),
      _sandwich('sw_brooklyn', 'Le Brooklyn', 700,
          'Poulet rôti, oignon rouge, carotte, chou, mayo'),
      _sandwich('sw_cesar', 'Le César', 900,
          'Poulet rôti, salade, copeaux de parmesan, mayo, sauce César, oignon crispy'),

      // --- Boissons ---
      Product(id: 'canette', name: 'Canette', category: 'Boissons', price: 150),
      Product(id: 'cristaline', name: 'Cristaline aromatisée', category: 'Boissons', price: 200),
      Product(id: 'bissap', name: 'Bissap', category: 'Boissons', price: 250),
      Product(id: 'gingembre', name: 'Gingembre', category: 'Boissons', price: 250),
      Product(id: 'eau', name: 'Eau', category: 'Boissons', price: 100),
      Product(id: 'caprisun', name: 'Capri-Sun', category: 'Boissons', price: 80),
      Product(id: 'cafe', name: 'Café', category: 'Boissons', price: 100),
      Product(id: 'the', name: 'Thé', category: 'Boissons', price: 100),

      // --- Desserts ---
      Product(id: 'fondant', name: 'Fondant au chocolat', category: 'Desserts', price: 300),
      Product(id: 'tarte_daim', name: 'Tarte au Daim', category: 'Desserts', price: 250),
      Product(id: 'tiramisu', name: 'Tiramisu', category: 'Desserts', price: 300),
      Product(id: 'thiakry', name: 'Thiakry', category: 'Desserts', price: 350),
    ];
