import 'package:expiro/core/config/app_environment.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_environment_provider.g.dart';

/// Supplies immutable build-time configuration through Riverpod rather than a singleton.
@Riverpod(keepAlive: true)
AppEnvironment appEnvironment(Ref ref) {
  return AppEnvironment.fromDartDefines();
}
