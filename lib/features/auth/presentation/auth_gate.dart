import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:couple_mt/features/auth/presentation/access_denied_screen.dart';
import 'package:couple_mt/features/auth/presentation/login_screen.dart';
import 'package:couple_mt/features/auth/providers/auth_providers.dart';
import 'package:couple_mt/features/navigation/presentation/main_navigation_shell.dart';

/// Root auth & role whitelist gate.
/// Ensures unauthenticated users see LoginScreen and unauthorized Gmail accounts
/// are blocked immediately on AccessDeniedScreen.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return authState.when(
      loading: () => const _SplashStatusScreen(
        message: 'Preparing your private space...',
      ),
      error: (_, __) => const LoginScreen(),
      data: (firebaseUser) {
        if (firebaseUser == null) {
          return const LoginScreen();
        }

        final appUserAsync = ref.watch(currentAppUserProvider);
        return appUserAsync.when(
          loading: () => const _SplashStatusScreen(
            message: 'Verifying couple access...',
          ),
          error: (_, __) => AccessDeniedScreen(email: firebaseUser.email),
          data: (appUser) {
            if (appUser == null) {
              return AccessDeniedScreen(email: firebaseUser.email);
            }
            return MainNavigationShell(currentUser: appUser);
          },
        );
      },
    );
  }
}

class _SplashStatusScreen extends StatelessWidget {
  const _SplashStatusScreen({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.favorite_rounded,
              size: 48,
              color: colors.primary,
            ),
            const SizedBox(height: 16),
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
