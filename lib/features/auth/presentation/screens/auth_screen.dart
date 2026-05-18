import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import '../../../home/presentation/screens/home_screen.dart';

class AuthScreen extends ConsumerWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(authNotifierProvider, (previous, next) {
      next.whenData((isAuthenticated) {
        if (isAuthenticated) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const HomeScreen()),
          );
        }
      });
    });

    final authState = ref.watch(authNotifierProvider);

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline, size: 80, color: Colors.deepPurpleAccent),
            const SizedBox(height: 20),
            Text(
              'Ubi Vault Locked',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 40),
            authState.when(
              data: (isAuthenticated) {
                // If authenticated, we are navigating away, so show a loader or nothing
                if (isAuthenticated) {
                   return const CircularProgressIndicator(); 
                }
                return ElevatedButton.icon(
                  onPressed: () => ref.read(authNotifierProvider.notifier).authenticate(),
                  icon: const Icon(Icons.fingerprint),
                  label: const Text('Unlock with Biometrics'),
                );
              },
              error: (error, _) => Column(
                children: [
                   Text('Error: ${error.toString()}', style: const TextStyle(color: Colors.red)),
                   const SizedBox(height: 10),
                   ElevatedButton(
                     onPressed: () => ref.read(authNotifierProvider.notifier).authenticate(),
                     child: const Text('Retry'),
                   ),
                ],
              ),
              loading: () => const CircularProgressIndicator(),
            ),
          ],
        ),
      ),
    );
  }
}
