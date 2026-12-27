import '../../../core/database/app_database.dart';

abstract interface class VisitRemoteDataSource {
  /// Returns the IDs of the visits acknowledged by the server.
  Future<Set<String>> uploadVisits(List<Visit> visits);
}
