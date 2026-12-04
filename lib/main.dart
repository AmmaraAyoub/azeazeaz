import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Tablette au comptoir : affichage paysage.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  final state = await AppState.create();
  runApp(CaisseApp(state: state));
}

/// Donne accès à l'état depuis n'importe quel écran
/// (et reconstruit l'écran quand l'état change).
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Accès sans abonnement aux changements (pour les callbacks).
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

const gold = Color(0xFFC9A227);

class CaisseApp extends StatelessWidget {
  final AppState state;
  const CaisseApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: MaterialApp(
        title: "L'Atelier 18th – Caisse",
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: gold),
          fontFamily: 'Roboto',
          visualDensity: VisualDensity.standard,
        ),
        home: const HomeScreen(),
        builder: kIsWeb ? (context, child) => PhonePreview(child: child!) : null,
      ),
    );
  }
}

/// Version web uniquement : l'appli est pensée pour une tablette en paysage.
/// Sur un petit écran (téléphone), on affiche la même interface réduite,
/// comme une tablette de 1280 px de large, et on demande le mode paysage.
class PhonePreview extends StatelessWidget {
  static const tabletWidth = 1280.0;
  final Widget child;
  const PhonePreview({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final size = mq.size;
    if (size.width >= 1000 && size.height >= 560) return child;

    if (size.height > size.width) {
      return const Material(
        color: Color(0xFF1E1A12),
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.screen_rotation, size: 72, color: gold),
                SizedBox(height: 20),
                Text(
                  'Tournez le téléphone en mode paysage',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  "L'appli est faite pour une tablette à l'horizontale.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 15),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final scale = size.width / tabletWidth;
    final virtual = Size(tabletWidth, size.height / scale);
    return FittedBox(
      fit: BoxFit.contain,
      alignment: Alignment.topLeft,
      child: SizedBox.fromSize(
        size: virtual,
        child: MediaQuery(
          data: mq.copyWith(size: virtual, padding: mq.padding / scale, viewPadding: mq.viewPadding / scale),
          child: child,
        ),
      ),
    );
  }
}
