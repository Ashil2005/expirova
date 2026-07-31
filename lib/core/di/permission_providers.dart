import 'package:expiro/core/permissions/app_permission_gateway.dart';
import 'package:expiro/core/permissions/permission_handler_app_permission_gateway.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Supplies permission access through a provider-scoped adapter for widget tests.
final Provider<AppPermissionGateway> appPermissionGatewayProvider =
    Provider<AppPermissionGateway>((Ref ref) {
      return const PermissionHandlerAppPermissionGateway();
    });
