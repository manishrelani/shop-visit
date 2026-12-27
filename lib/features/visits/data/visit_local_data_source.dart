import 'package:clock/clock.dart';
import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';

class VisitLocalDataSource {
  VisitLocalDataSource(this._database);

  final AppDatabase _database;

  // Preserve the calendar day at the shop even if the phone changes time zone.
  String _visitDayKey(DateTime date) => date.toIso8601String().split('T').first;

  Future<void> addVisit({
    required String shopName,
    required String outcome,
    required String note,
  }) async {
    final visit = VisitsCompanion.insert(
      shopName: shopName,
      outcome: outcome,
      note: note,
      visitDay: _visitDayKey(clock.now()),
    );
    await _database.into(_database.visits).insert(visit);
  }

  Stream<List<Visit>> watchVisitsForDay(DateTime day) {
    final query = _database.select(_database.visits)
      ..where((visit) => visit.visitDay.equals(_visitDayKey(day)))
      ..orderBy([(visit) => OrderingTerm.desc(visit.rowId)]);
    return query.watch();
  }

  Future<List<Visit>> loadPendingVisits() {
    final query = _database.select(_database.visits)
      ..where((visit) => visit.synced.not());
    return query.get();
  }

  Future<void> markVisitsSynced(Set<String> visitIds) {
    // One transaction, without building an unbounded list of SQL parameters.
    return _database.batch((batch) {
      for (final id in visitIds) {
        batch.update(
          _database.visits,
          const VisitsCompanion(synced: Value(true)),
          where: (visit) => visit.id.equals(id),
        );
      }
    });
  }
}
