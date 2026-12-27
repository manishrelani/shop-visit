import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:uuid/uuid.dart';

part 'app_database.g.dart';

class Visits extends Table {
  TextColumn get id => text().clientDefault(const Uuid().v4)();
  TextColumn get shopName => text()();
  TextColumn get outcome => text()();
  TextColumn get note => text()();
  TextColumn get visitDay => text()();
  BoolColumn get synced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [Visits])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _connect());

  static DatabaseConnection _connect() => driftDatabase(
    name: 'visits',
    native: const DriftNativeOptions(shareAcrossIsolates: true),
  );

  static Future<AppDatabase> open() {
    final ready = Completer<AppDatabase>();
    Object? startupError;

    // Drift's delayed executor and stream store can report the same opening
    // failure separately. Route that failure to the startup UI only once.
    runZonedGuarded(
      () async {
        final connection = _connect();
        // Wait for the shared connection before registering a database instance.
        await connection.connectionData;
        final database = AppDatabase(connection);
        try {
          await database.customSelect('SELECT 1').get();
        } catch (_) {
          await database.close();
          rethrow;
        }
        ready.complete(database);
      },
      (error, stack) {
        if (!ready.isCompleted) {
          startupError = error;
          ready.completeError(error, stack);
        } else if (!identical(error, startupError)) {
          Zone.current.handleUncaughtError(error, stack);
        }
      },
    );

    return ready.future;
  }

  @override
  int get schemaVersion => 1;
}
