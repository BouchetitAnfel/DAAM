import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/order.dart';
import 'models/product.dart';
import 'providers/auth_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/client_home.dart';
import 'screens/login_screen.dart';
import 'screens/map_screen.dart';
import 'screens/order_detail_screen.dart';
import 'screens/pharmacist_dashboard.dart';
import 'screens/product_detail_screen.dart';
import 'screens/product_form_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/register_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/welcomepage.dart';

void main() async {
  // Exercice 06 : on charge les préférences AVANT d'afficher l'app,
  // pour retrouver la langue et le mode sombre du dernier lancement.
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();

  // ProviderScope :  Riverpod
  runApp(const ProviderScope(child: PharmaApp()));
}

class PharmaApp extends ConsumerWidget {
  const PharmaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Exercice 06 : la langue et le mode choisis dans Paramètres
    final langue = ref.watch(langueProvider);
    final modeSombre = ref.watch(modeSombreProvider);

    return MaterialApp(
      title: 'Pharma',
      debugShowCheckedModeBanner: false,
      // Thème clair : bleu médical et turquoise
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: bleuMedical,
          primary: bleuMedical,
          secondary: turquoise,
        ),
      ),
      // Thème sombre : mêmes couleurs, fond foncé
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: bleuMedical,
          secondary: turquoise,
          brightness: Brightness.dark,
        ),
      ),
      themeMode: modeSombre ? ThemeMode.dark : ThemeMode.light,
      // Langue de l'app
      locale: Locale(langue),
      supportedLocales: const [Locale('fr'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // Première page : '/' (HomeSwitcher choisit Welcome ou l'accueil)
      initialRoute: '/',
      // Toutes les pages de l'app, chacune avec son nom
      routes: {
        '/': (context) => const HomeSwitcher(),
        '/welcome': (context) => const WelcomePage(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/client': (context) => const ClientHome(),
        '/pharmacien': (context) => const PharmacistDashboard(),
        '/produit': (context) => ProductDetailScreen(
              product: ModalRoute.of(context)!.settings.arguments as Product,
            ),
        '/produit-form': (context) => ProductFormScreen(
              product: ModalRoute.of(context)!.settings.arguments as Product?,
            ),
        '/commande': (context) => OrderDetailScreen(
              order: ModalRoute.of(context)!.settings.arguments as Order,
            ),
        // Exercices 06 et 07
        '/parametres': (context) => const SettingsScreen(),
        '/profil': (context) => const ProfileScreen(),
        '/carte': (context) => const MapScreen(),
      },
    );
  }
}

class HomeSwitcher extends ConsumerWidget {
  const HomeSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);

    if (user == null) {
      return const WelcomePage();
    }
    if (user.isPharmacist) {
      return const PharmacistDashboard();
    }
    return const ClientHome();
  }
}
