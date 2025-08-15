import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/transaction_form_screen.dart';
import 'screens/categories_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/settings_screen.dart';

void main() {
  runApp(const Gasto360App());
}

class Gasto360App extends StatefulWidget {
  const Gasto360App({super.key});

  @override
  State<Gasto360App> createState() => _Gasto360AppState();
}

class _Gasto360AppState extends State<Gasto360App> {
  bool? _logged;

  @override
  void initState() {
    super.initState();
    _checkToken();
  }

  Future<void> _checkToken() async {
    final sp = await SharedPreferences.getInstance();
    setState(() => _logged = sp.getString('token') != null);
  }

  @override
  Widget build(BuildContext context) {
    if (_logged == null) return const MaterialApp(home: Scaffold(body: Center(child: CircularProgressIndicator())));
    final _router = GoRouter(
      initialLocation: _logged! ? '/dashboard' : '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => LoginScreen(onLoggedIn: () => setState(() => _logged = true)),
        ),
        GoRoute(path: '/dashboard', builder: (_, __) => const DashboardScreen()),
        GoRoute(path: '/new', builder: (_, __) => const TransactionFormScreen()),
        GoRoute(path: '/categories', builder: (_, __) => const CategoriesScreen()),
        GoRoute(path: '/reports', builder: (_, __) => const ReportsScreen()),
        GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
      ],
    );

    return MaterialApp.router(
      title: 'Gasto360',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.teal),
      darkTheme: ThemeData.dark(useMaterial3: true),
      routerConfig: _router,
    );
  }
}
