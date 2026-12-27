import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';

import '../core/database/app_database.dart';
import '../core/services/app_lifecycle.dart';
import '../core/services/network_connectivity.dart';
import '../features/visits/data/fake_visit_remote_data_source.dart';
import '../features/visits/data/sync_service.dart';
import '../features/visits/data/visit_local_data_source.dart';

final class AppDependencies {
  AppDependencies._(this._database, this.localDataSource, this.syncService);

  final AppDatabase _database;
  final VisitLocalDataSource localDataSource;
  final SyncService syncService;

  static Future<AppDependencies?> initialize({
    required bool Function() isCancelled,
  }) async {
    final database = await AppDatabase.open();
    if (isCancelled()) {
      await database.close();
      return null;
    }

    try {
      final localDataSource = VisitLocalDataSource(database);
      final syncService = SyncService(
        localDataSource: localDataSource,
        appLifecycle: AppLifecycle(WidgetsBinding.instance),
        connectivity: NetworkConnectivity(Connectivity()),
        remoteDataSource: FakeVisitRemoteDataSource(),
      );
      return AppDependencies._(database, localDataSource, syncService);
    } catch (_) {
      await database.close();
      rethrow;
    }
  }

  Future<void> dispose() async {
    try {
      await syncService.dispose();
    } finally {
      await _database.close();
    }
  }
}
