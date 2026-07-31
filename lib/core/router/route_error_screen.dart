import 'package:expiro/core/router/routes/scanner_route.dart';
import 'package:flutter/material.dart';

/// Explains invalid deep links and guides users back to the primary scan flow.
class RouteErrorScreen extends StatelessWidget {
  /// Creates an error page for the requested location.
  const RouteErrorScreen({super.key, required Uri location})
    : _location = location;

  final Uri _location;

  /// Renders an accessible recovery action instead of a blank navigation failure.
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
                children: <Widget>[
                  const Icon(Icons.wrong_location_outlined, size: 56),
                  const SizedBox(height: 16),
                  Text(
                    'That screen is unavailable',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(_location.toString(), textAlign: TextAlign.center),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => const ScannerRoute().go(context),
                    child: const Text('Start a scan'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
