import 'package:characters/characters.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/sync_service.dart';
import '../../data/visit_local_data_source.dart';

enum VisitField {
  shopName('Shop name', 100),
  outcome('Outcome', 120),
  note('Note', 500);

  const VisitField(this.label, this.limit);
  final String label;
  final int limit;

  String? validate(String input) {
    final value = input.trim();
    if (this != note && value.isEmpty) return '$label is required.';
    if (value.characters.length > limit) {
      return 'Use at most $limit characters.';
    }
    return null;
  }
}

enum SaveStatus { idle, invalid, saving, saved, failed }

class AddVisitCubit extends Cubit<SaveStatus> {
  AddVisitCubit(this._localDataSource, this._syncService)
    : super(SaveStatus.idle);

  final VisitLocalDataSource _localDataSource;
  final SyncService _syncService;
  final _fieldValues = {for (final field in VisitField.values) field: ''};

  void updateField(VisitField field, String value) =>
      _fieldValues[field] = value.trim();

  Future<void> saveVisit() async {
    if (state == SaveStatus.saving || state == SaveStatus.saved) return;
    if (VisitField.values.any(
      (field) => field.validate(_fieldValues[field]!) != null,
    )) {
      emit(SaveStatus.invalid);
      return;
    }
    emit(SaveStatus.saving);
    try {
      await _localDataSource.addVisit(
        shopName: _fieldValues[VisitField.shopName]!,
        outcome: _fieldValues[VisitField.outcome]!,
        note: _fieldValues[VisitField.note]!,
      );
    } on Exception {
      if (!isClosed) emit(SaveStatus.failed);
      return;
    }
    if (!isClosed) emit(SaveStatus.saved);
    _syncService.requestSync();
  }
}
