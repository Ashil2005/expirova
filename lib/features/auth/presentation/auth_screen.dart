import 'package:expiro/core/router/routes/scanner_route.dart';
import 'package:flutter/material.dart';

/// Presents authentication choices while ensuring anonymous scan access remains available.
class AuthScreen extends StatelessWidget {
  /// Creates the authentication entry screen.
  const AuthScreen({super.key});

  /// Renders privacy-preserving sign-in choices and an anonymous continuation.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Icon(
                    Icons.event_available_outlined,
                    color: Theme.of(context).colorScheme.primary,
                    size: 64,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Welcome to Expiro',
                    style: Theme.of(context).textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Sign in to sync inventory, or scan anonymously on this device.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  FilledButton.icon(
                    onPressed: () => _showAdapterMessage(context),
                    icon: const Icon(Icons.email_outlined),
                    label: const Text('Continue with email'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => _showAdapterMessage(context),
                    icon: const Icon(Icons.g_mobiledata),
                    label: const Text('Continue with Google'),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => const ScannerRoute().go(context),
                    child: const Text('Continue anonymously'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showAdapterMessage(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Authentication adapters are configured in Phase 3.'),
      ),
    );
  }
}
