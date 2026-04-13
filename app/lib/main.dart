import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/todo_provider.dart';
import 'services/auth_service.dart';
import 'screens/login_screen.dart';
import 'screens/todo_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final auth = AuthService();
  await auth.init(); // restore saved token from secure storage

  runApp(
    ChangeNotifierProvider.value(
      value: auth,
      child: const TodoApp(),
    ),
  );
}

class TodoApp extends StatelessWidget {
  const TodoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Todo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      home: const _Root(),
    );
  }
}

/// Switches between LoginScreen and TodoScreen based on auth state.
/// Wraps TodoScreen in its own ChangeNotifierProvider so the provider
/// is recreated (and WS reconnects) whenever the user logs in/out.
class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();

    if (!auth.isLoggedIn) {
      return const LoginScreen();
    }

    return ChangeNotifierProvider(
      key: ValueKey(auth.token), // recreate if token changes
      create: (_) => TodoProvider(auth.token!),
      child: const TodoScreen(),
    );
  }
}
