import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/database/app_database.dart';
import '../../data/sync_service.dart';
import '../../data/visit_local_data_source.dart';

enum VisitSyncStatus { pending, syncing, synced }

typedef VisitCardData = ({Visit visit, VisitSyncStatus status});

class VisitsState {
  const VisitsState(
    this.selectedDay, {
    this.visitsById,
    this.loadFailed = false,
    this.uploadingVisitIds = const {},
  });

  final DateTime selectedDay;
  final Map<String, Visit>? visitsById;
  final bool loadFailed;
  final Set<String> uploadingVisitIds;

  VisitCardData? cardFor(String visitId) {
    final visit = visitsById?[visitId];
    if (visit == null) return null;

    final status = switch (visit.synced) {
      true => VisitSyncStatus.synced,
      false when uploadingVisitIds.contains(visitId) => VisitSyncStatus.syncing,
      false => VisitSyncStatus.pending,
    };
    return (visit: visit, status: status);
  }
}

DateTime _today() {
  final now = clock.now();
  return DateTime(now.year, now.month, now.day);
}

class VisitsCubit extends Cubit<VisitsState> {
  VisitsCubit(this._localDataSource, SyncService syncService)
    : super(VisitsState(_today())) {
    _uploadProgressSubscription = syncService.uploadingVisitIds.listen(
      _updateUploadProgress,
    );
    selectDay(state.selectedDay);
    refreshToday();
  }

  final VisitLocalDataSource _localDataSource;
  late final StreamSubscription<Set<String>> _uploadProgressSubscription;
  StreamSubscription<List<Visit>>? _visitsSubscription;
  Timer? _midnightTimer;
  DateTime _currentDay = _today();
  DateTime get today => _currentDay;

  void _updateUploadProgress(Set<String> visitIds) {
    emit(
      VisitsState(
        state.selectedDay,
        visitsById: state.visitsById,
        loadFailed: state.loadFailed,
        uploadingVisitIds: visitIds,
      ),
    );
  }

  void showToday() {
    refreshToday();
    if (state.selectedDay != today || state.loadFailed) selectDay(today);
  }

  void refreshToday() {
    final wasViewingToday = state.selectedDay == _currentDay;
    _currentDay = _today();
    if (state.selectedDay != today &&
        (wasViewingToday || state.selectedDay.isAfter(today))) {
      selectDay(today);
    }
    _scheduleMidnightRefresh();
  }

  void _scheduleMidnightRefresh() {
    _midnightTimer?.cancel();
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    _midnightTimer = Timer(tomorrow.difference(clock.now()), refreshToday);
  }

  void selectDay(DateTime day) {
    unawaited(_visitsSubscription?.cancel());
    emit(VisitsState(day, uploadingVisitIds: state.uploadingVisitIds));
    _visitsSubscription = _localDataSource
        .watchVisitsForDay(day)
        .listen(
          (visits) => emit(
            VisitsState(
              day,
              visitsById: Map<String, Visit>.unmodifiable({
                for (final visit in visits) visit.id: visit,
              }),
              uploadingVisitIds: state.uploadingVisitIds,
            ),
          ),
          onError: (Object _) => emit(
            VisitsState(
              day,
              loadFailed: true,
              uploadingVisitIds: state.uploadingVisitIds,
            ),
          ),
        );
  }

  @override
  Future<void> close() async {
    _midnightTimer?.cancel();
    await _visitsSubscription?.cancel();
    await _uploadProgressSubscription.cancel();
    return super.close();
  }
}
