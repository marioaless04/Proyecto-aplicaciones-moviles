import 'package:flutter/material.dart';
import '../services/api.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback onLoggedIn;
  const LoginScreen({super.key, required this.onLoggedIn});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  bool loading = false;
  bool registerMode = false;

  Future<void> _submit() async {
    setState(() => loading = true);
    final ok = registerMode
        ? await Api.register(emailCtrl.text.trim(), passCtrl.text)
        : await Api.login(emailCtrl.text.trim(), passCtrl.text);
    
    // 🔍 DEBUGGING - LÍNEA CORREGIDA
    if (ok) {
      final token = await Api.getToken(); // ← CAMBIADO: getToken() en lugar de _token()
      print('✅ Login exitoso. Token guardado: ${token?.substring(0, 20)}...');
    } else {
      print('❌ Login falló');
    }
    
    setState(() => loading = false);
    if (ok) widget.onLoggedIn();
    else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Credenciales inválidas / Error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Gasto360', style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 16),
                TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email')),
                const SizedBox(height: 8),
                TextField(controller: passCtrl, decoration: const InputDecoration(labelText: 'Contraseña'), obscureText: true),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: loading ? null : _submit,
                  child: Text(loading ? '...' : (registerMode ? 'Registrarse' : 'Iniciar sesión')),
                ),
                TextButton(
                  onPressed: () => setState(() => registerMode = !registerMode),
                  child: Text(registerMode ? '¿Ya tienes cuenta? Inicia sesión' : '¿Sin cuenta? Regístrate'),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}