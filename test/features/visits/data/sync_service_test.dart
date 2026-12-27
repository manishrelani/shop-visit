import 'dart:async';

import 'package:drift/native.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shop_visit/core/database/app_database.dart';
import 'package:shop_visit/core/services/app_lifecycle.dart';
import 'package:shop_visit/core/services/network_connectivity.dart';
import 'package:shop_visit/features/visits/data/sync_service.dart';
import 'package:shop_visit/features/visits/data/visit_local_data_source.dart';
import 'package:shop_visit/features/visits/data/visit_remote_data_source.dart';
import 'package:shop_visit/features/visits/presentation/add/add_visit_cubit.dart';

class _StubRemote implements VisitRemoteDataSource {
  final requests = <Set<String>>[];
  int failuresRemaining = 0;

  @override
  Future<Set<String>> uploadVisits(List<Visit> visits) async {
    final ids = visits.map((visit) => visit.id).toSet();
    expect(ids, hasLength(visits.length));
    requests.add(ids);
    if (failuresRemaining > 0) {
      failuresRemaining--;
      throw Exception('Temporary upload failure');
    }
    return ids;
  }
}

class _FakeAppLifecycle implements AppLifecycle {
  void Function(bool)? _observer;

  @override
  void observeVisibility(void Function(bool) onChanged) {
    _observer = onChanged;
    onChanged(false);
  }

  void show() => _observer!(true);

  @override
  void dispose() => _observer = null;
}

class _FakeConnectivity implements NetworkConnectivity {
  final _changes = StreamController<bool>.broadcast();
  bool _connected = true;

  @override
  Stream<bool> get networkChanges => _changes.stream;

  @override
  Future<bool> hasNetworkConnection() async => _connected;

  void setConnected(bool connected) {
    _connected = connected;
    _changes.add(connected);
  }

  Future<void> close() => _changes.close();
}

void main() {
  group('Sync and retry', () {
    late AppDatabase database;
    late VisitLocalDataSource local;
    late _StubRemote remote;
    late _FakeAppLifecycle lifecycle;
    late _FakeConnectivity network;
    late SyncService sync;

    setUp(() {
      database = AppDatabase(NativeDatabase.memory());
      local = VisitLocalDataSource(database);
      remote = _StubRemote();
      lifecycle = _FakeAppLifecycle();
      network = _FakeConnectivity();
      sync = SyncService(
        localDataSource: local,
        appLifecycle: lifecycle,
        connectivity: network,
        remoteDataSource: remote,
      );
    });

    tearDown(() async {
      await sync.dispose();
      await network.close();
      await database.close();
    });

    test('an offline visit syncs once when the network returns', () async {
      network.setConnected(false);
      final form = AddVisitCubit(local, sync);
      addTearDown(form.close);

      fakeAsync((time) {
        lifecycle.show();
        time.flushMicrotasks();
        form.updateField(VisitField.shopName, 'Market');
        form.updateField(VisitField.outcome, 'Closed');
        form.saveVisit();
        time.elapse(const Duration(minutes: 5));
        expect(form.state, SaveStatus.saved);
        expect(remote.requests, isEmpty);

        network.setConnected(true);
        time.elapse(const Duration(minutes: 2));
      });

      final stored = await database.select(database.visits).getSingle();
      expect(remote.requests.single, {stored.id});
      expect(stored.synced, isTrue);
    });

    test(
      'failed uploads retry the same visits and stop after success',
      () async {
        await local.addVisit(shopName: 'Market', outcome: 'Closed', note: '');
        await local.addVisit(
          shopName: 'Cafe',
          outcome: 'Order placed',
          note: '',
        );
        final ids = (await local.loadPendingVisits()).map((v) => v.id).toSet();
        expect(ids, hasLength(2));
        const delays = [10, 20, 40, 60, 60];
        remote.failuresRemaining = delays.length;

        fakeAsync((time) {
          lifecycle.show();
          time.flushMicrotasks();
          var attempts = 1;
          for (final seconds in delays) {
            time.elapse(Duration(seconds: seconds - 1));
            expect(remote.requests, hasLength(attempts));
            time.elapse(const Duration(seconds: 1));
            expect(remote.requests, hasLength(++attempts));
          }
          expect(remote.requests, everyElement(equals(ids)));
          time.elapse(const Duration(minutes: 2));
          expect(remote.requests, hasLength(attempts));
        });

        final stored = await database.select(database.visits).get();
        expect(stored.map((v) => v.id).toSet(), ids);
        expect(stored.every((v) => v.synced), isTrue);
      },
    );
  });
}
