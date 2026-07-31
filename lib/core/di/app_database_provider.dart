import 'dart:async';

import 'package:expiro/core/database/app_database.dart';
import 'package:expiro/core/database/app_database_factory.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opens the durable local authority once per provider scope and closes it predictably.
final FutureProvider<AppDatabase> appDatabaseProvider =
    FutureProvider<AppDatabase>((Ref ref) async {
      final AppDatabase database = await AppDatabaseFactory.open();
      ref.onDispose(() {
        unawaited(database.dispose());
      });
      return database;
    });
