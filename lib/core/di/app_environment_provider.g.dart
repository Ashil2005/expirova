// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_environment_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$appEnvironmentHash() => r'0aebbd0800bcf3b528cd7dc312202d025324615c';

/// Supplies immutable build-time configuration through Riverpod rather than a singleton.
///
/// Copied from [appEnvironment].
@ProviderFor(appEnvironment)
final appEnvironmentProvider = Provider<AppEnvironment>.internal(
  appEnvironment,
  name: r'appEnvironmentProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$appEnvironmentHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef AppEnvironmentRef = ProviderRef<AppEnvironment>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
