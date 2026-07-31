import 'package:expiro/app/expiro_app.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Starts Expiro with a scoped dependency container for every application run.
void main() {
  runApp(const ProviderScope(child: ExpiroApp()));
}
