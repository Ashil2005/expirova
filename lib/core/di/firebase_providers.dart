import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expiro/core/config/app_environment.dart';
import 'package:expiro/core/di/app_environment_provider.dart';
import 'package:expiro/core/firebase/fake_firebase_bootstrap.dart';
import 'package:expiro/core/firebase/firebase_bootstrap.dart';
import 'package:expiro/core/firebase/firebase_core_bootstrap.dart';
import 'package:expiro/core/push/fake_push_token_gateway.dart';
import 'package:expiro/core/push/firebase_push_token_gateway.dart';
import 'package:expiro/core/push/push_token_gateway.dart';
import 'package:expiro/features/auth/data/gateways/authentication_gateway.dart';
import 'package:expiro/features/auth/data/gateways/fake_authentication_gateway.dart';
import 'package:expiro/features/auth/data/gateways/firebase_authentication_gateway.dart';
import 'package:expiro/features/auth/data/repositories/gateway_auth_repository.dart';
import 'package:expiro/features/auth/domain/auth_repository.dart';
import 'package:expiro/features/inventory/data/sync/fake_inventory_sync_gateway.dart';
import 'package:expiro/features/inventory/data/sync/firestore_inventory_sync_gateway.dart';
import 'package:expiro/features/inventory/data/sync/inventory_sync_gateway.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Selects real Firebase initialization only when a flavor explicitly opts into it.
final Provider<FirebaseBootstrap> firebaseBootstrapProvider =
    Provider<FirebaseBootstrap>((Ref ref) {
      final AppEnvironment environment = ref.watch(appEnvironmentProvider);
      return environment.enableFirebase
          ? FirebaseCoreBootstrap()
          : const FakeFirebaseBootstrap();
    });

/// Selects the configured identity provider while keeping local development usable offline.
final Provider<AuthenticationGateway> authenticationGatewayProvider =
    Provider<AuthenticationGateway>((Ref ref) {
      final AppEnvironment environment = ref.watch(appEnvironmentProvider);
      if (environment.enableFirebase) {
        return FirebaseAuthenticationGateway(
          firebaseAuth: FirebaseAuth.instance,
          googleSignIn: GoogleSignIn(),
        );
      }
      final FakeAuthenticationGateway gateway = FakeAuthenticationGateway();
      ref.onDispose(() {
        unawaited(gateway.dispose());
      });
      return gateway;
    });

/// Supplies the domain authentication repository instead of exposing gateway types to UI.
final Provider<AuthRepository> authRepositoryProvider =
    Provider<AuthRepository>(
      (Ref ref) =>
          GatewayAuthRepository(ref.watch(authenticationGatewayProvider)),
    );

/// Selects Firestore synchronization only after Firebase is configured and initialized.
final Provider<InventorySyncGateway> inventorySyncGatewayProvider =
    Provider<InventorySyncGateway>((Ref ref) {
      final AppEnvironment environment = ref.watch(appEnvironmentProvider);
      if (environment.enableFirebase) {
        return FirestoreInventorySyncGateway(FirebaseFirestore.instance);
      }
      final FakeInventorySyncGateway gateway = FakeInventorySyncGateway();
      ref.onDispose(() {
        unawaited(gateway.dispose());
      });
      return gateway;
    });

/// Selects FCM delivery behind a typed gateway so no feature depends on Firebase Messaging.
final Provider<PushTokenGateway> pushTokenGatewayProvider =
    Provider<PushTokenGateway>((Ref ref) {
      final AppEnvironment environment = ref.watch(appEnvironmentProvider);
      if (environment.enableFirebase) {
        return FirebasePushTokenGateway(FirebaseMessaging.instance);
      }
      final FakePushTokenGateway gateway = FakePushTokenGateway();
      ref.onDispose(() {
        unawaited(gateway.dispose());
      });
      return gateway;
    });
