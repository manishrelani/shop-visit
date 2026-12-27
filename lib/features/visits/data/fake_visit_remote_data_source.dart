import 'dart:io';
import 'dart:math';

import '../../../core/database/app_database.dart';
import 'visit_remote_data_source.dart';

class FakeVisitRemoteDataSource implements VisitRemoteDataSource {
  final _random = Random();

  @override
  Future<Set<String>> uploadVisits(List<Visit> visits) async {
    await Future<void>.delayed(const Duration(milliseconds: 1200));

    // Decide once per request whether to fail, partially accept or accept all.
    switch (_random.nextInt(6)) {
      case 0:
        throw const HttpException('Visit upload failed');
      case 1:
        return {
          for (final visit in visits)
            if (_random.nextBool()) visit.id,
        };
      default:
        return {for (final visit in visits) visit.id};
    }
  }
}
