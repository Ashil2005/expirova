import 'package:expiro/core/di/firebase_providers.dart';
import 'package:expiro/core/errors/failure.dart';
import 'package:expiro/core/result/result.dart';
import 'package:expiro/core/router/routes/scanner_route.dart';
import 'package:expiro/features/auth/domain/auth_repository.dart';
import 'package:expiro/features/auth/domain/auth_user.dart';
import 'package:expiro/features/auth/presentation/auth_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Presents email, Google, and anonymous access through the configured authentication adapters.
class AuthScreen extends ConsumerStatefulWidget {
  /// Creates the authentication entry screen.
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _createAccount = false;
  bool _isBusy = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<Result<AuthUser?, AuthenticationFailure>> authUser = ref
        .watch(authUserProvider);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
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
                      'Sign in to sync inventory, or continue privately on this device.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    authUser.when(
                      data: (Result<AuthUser?, AuthenticationFailure> result) {
                        return result.fold(
                          onSuccess: (AuthUser? user) => user == null
                              ? const SizedBox.shrink()
                              : _ActiveUserBanner(user: user),
                          onFailure: (AuthenticationFailure failure) => Text(
                            failure.message,
                            textAlign: TextAlign.center,
                          ),
                        );
                      },
                      error: (Object error, StackTrace stackTrace) =>
                          const SizedBox.shrink(),
                      loading: () => const LinearProgressIndicator(),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const <String>[AutofillHints.email],
                      decoration: const InputDecoration(labelText: 'Email'),
                      validator: _validateEmail,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: true,
                      autofillHints: const <String>[AutofillHints.password],
                      decoration: const InputDecoration(labelText: 'Password'),
                      validator: _validatePassword,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _isBusy ? null : _submitEmail,
                      icon: const Icon(Icons.email_outlined),
                      label: Text(
                        _isBusy
                            ? 'Please wait...'
                            : _createAccount
                            ? 'Create account'
                            : 'Sign in with email',
                      ),
                    ),
                    TextButton(
                      onPressed: _isBusy
                          ? null
                          : () {
                              setState(() {
                                _createAccount = !_createAccount;
                              });
                            },
                      child: Text(
                        _createAccount
                            ? 'Already have an account? Sign in'
                            : 'New here? Create an account',
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _isBusy ? null : _signInWithGoogle,
                      icon: const Icon(Icons.g_mobiledata),
                      label: const Text('Continue with Google'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _isBusy ? null : _continueAnonymously,
                      child: const Text('Continue anonymously'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submitEmail() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final AuthRepository repository = ref.read(authRepositoryProvider);
    setState(() {
      _isBusy = true;
    });
    final Result<AuthUser, AuthenticationFailure> outcome = _createAccount
        ? await repository.createAccountWithEmail(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          )
        : await repository.signInWithEmail(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
    _completeAuthentication(outcome);
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _isBusy = true;
    });
    final Result<AuthUser, AuthenticationFailure> outcome = await ref
        .read(authRepositoryProvider)
        .signInWithGoogle();
    _completeAuthentication(outcome);
  }

  Future<void> _continueAnonymously() async {
    setState(() {
      _isBusy = true;
    });
    final Result<AuthUser, AuthenticationFailure> outcome = await ref
        .read(authRepositoryProvider)
        .continueAnonymously();
    _completeAuthentication(outcome);
  }

  void _completeAuthentication(
    Result<AuthUser, AuthenticationFailure> outcome,
  ) {
    if (!mounted) {
      return;
    }
    setState(() {
      _isBusy = false;
    });
    outcome.fold(
      onSuccess: (AuthUser _) => const ScannerRoute().go(context),
      onFailure: (AuthenticationFailure failure) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(failure.message)));
      },
    );
  }

  String? _validateEmail(String? value) {
    final String email = value?.trim() ?? '';
    if (email.isEmpty || !email.contains('@')) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if ((value?.length ?? 0) < 6) {
      return 'Use at least 6 characters.';
    }
    return null;
  }
}

class _ActiveUserBanner extends StatelessWidget {
  const _ActiveUserBanner({required this.user});

  final AuthUser user;

  @override
  Widget build(BuildContext context) {
    final String label = user.isAnonymous
        ? 'Anonymous mode active on this device'
        : 'Signed in as ${user.email ?? user.displayName ?? 'your account'}';
    return Card(
      child: Padding(padding: const EdgeInsets.all(12), child: Text(label)),
    );
  }
}
