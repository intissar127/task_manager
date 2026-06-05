import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_first_app/features/tasks/application/providers/auth_provider.dart';
import 'package:my_first_app/features/tasks/presentation/screens/login_screen.dart';
import 'package:my_first_app/features/tasks/presentation/screens/dashboard_screen.dart';

void main() async {
  // Essential initialization hooks for platform bindings and asynchronous service wrappers
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const ProviderScope(child: App()));
}

class App extends ConsumerWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watches the StreamProvider; whenever authentication states mutate, this recalculates completely
    final authState = ref.watch(authStateProvider);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: authState.when(
        data: (user) {
          // If a valid session token is found, pass straight into main application views
          if (user != null) return const DashboardScreen();
          // If no authenticated user exists, remain gracefully on the access portal layout
          return const LoginScreen();
        },
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (error, stackTrace) => Scaffold(
          body: Center(child: Text("Authentication Failure: $error")),
        ),
      ),
    );
  }
}
