import 'dart:async';

import 'package:rxdart/subjects.dart' show BehaviorSubject;

import '../../../core/database/app_database.dart';
import '../../../core/services/app_lifecycle.dart';
import '../../../core/services/network_connectivity.dart';
import 'visit_local_data_source.dart';
import 'visit_remote_data_source.dart';

final class SyncService {
  factory SyncService({
    required VisitLocalDataSource localDataSource,
    required AppLifecycle appLifecycle,
    required NetworkConnectivity connectivity,
    required VisitRemoteDataSource remoteDataSource,
  }) {
    if (_instance?._isClosed == true) {
      throw StateError('Wait for SyncService disposal before reopening it.');
    }
    return _instance ??= SyncService._(
      localDataSource,
      appLifecycle,
      connectivity,
      remoteDataSource,
    );
  }

  SyncService._(
    this._localDataSource,
    this._appLifecycle,
    this._connectivity,
    this._remoteDataSource,
  ) {
    _appLifecycle.observeVisibility(_onVisibilityChanged);
  }

  static SyncService? _instance;
  static const _serverRetrySeconds = [10, 20, 40, 60];
  static const _localRetryDelay = Duration(seconds: 10);

  final VisitLocalDataSource _localDataSource;
  final AppLifecycle _appLifecycle;
  final NetworkConnectivity _connectivity;
  final VisitRemoteDataSource _remoteDataSource;

  final _uploadingVisitIds = BehaviorSubject<Set<String>>.seeded(const {});
  Stream<Set<String>> get uploadingVisitIds => _uploadingVisitIds.stream;

  bool _isClosed = false;
  bool _isAppInForeground = false;
  bool _hasPendingSyncRequest = false;
  Future<void>? _activeSync;

  StreamSubscription<bool>? _networkSubscription;
  int _serverRetryAttempt = 0;
  Timer? _retryTimer;

  void _onVisibilityChanged(bool isVisible) {
    if (_isClosed || _isAppInForeground == isVisible) return;
    _isAppInForeground = isVisible;
    if (isVisible) {
      requestSync();
    } else {
      unawaited(_stopNetworkMonitoring());
    }
  }

  void requestSync() {
    // Saves and foreground events share the same pending retry.
    if (!_isAppInForeground || _retryTimer?.isActive == true) return;
    _hasPendingSyncRequest = true;
    _activeSync ??= _runSyncLoop();
  }

  Future<void> _runSyncLoop() async {
    try {
      while (_isAppInForeground && _hasPendingSyncRequest) {
        _hasPendingSyncRequest = false;
        await _runSyncAttempt();
      }
    } finally {
      _activeSync = null;
    }
  }

  Future<void> _runSyncAttempt() async {
    try {
      final visits = await _localDataSource.loadPendingVisits();
      if (!_isAppInForeground) return;
      if (visits.isEmpty) {
        _serverRetryAttempt = 0;
        await _stopNetworkMonitoring();
        return;
      }

      if (!await _hasNetworkForUpload() || !_isAppInForeground) return;
      await _uploadVisits(visits);
    } on Exception {
      // Local reads, confirmations and platform checks don't increase backoff.
      _scheduleRetry(_localRetryDelay);
    }
  }

  Future<bool> _hasNetworkForUpload() async {
    var connected = await _connectivity.hasNetworkConnection();
    if (!_isAppInForeground) return false;
    if (!connected && _networkSubscription == null) {
      _listenForReconnection();
      // Catch a reconnect between the first check and attaching the listener.
      connected = await _connectivity.hasNetworkConnection();
    }
    // Detach immediately without waiting for platform cleanup.
    if (connected && _networkSubscription != null) {
      unawaited(_stopNetworkMonitoring());
    }
    return connected;
  }

  Future<void> _uploadVisits(List<Visit> visits) async {
    final submittedIds = Set<String>.unmodifiable(
      visits.map((visit) => visit.id),
    );
    _uploadingVisitIds.add(submittedIds);
    try {
      final acknowledgedIds = await _requestAcknowledgements(visits);
      // A valid reply still counts if the app was hidden during the upload.
      final confirmedIds = submittedIds.intersection(acknowledgedIds);
      if (confirmedIds.isNotEmpty) {
        await _localDataSource.markVisitsSynced(confirmedIds);
      }
      if (confirmedIds.length == submittedIds.length) {
        _serverRetryAttempt = 0;
      } else {
        _scheduleServerRetry();
      }
    } finally {
      _uploadingVisitIds.add(const {});
    }
  }

  Future<Set<String>> _requestAcknowledgements(List<Visit> visits) async {
    try {
      return await _remoteDataSource.uploadVisits(visits);
    } on Exception {
      // A lost response leaves every submitted visit pending.
      return const {};
    }
  }

  void _scheduleServerRetry() {
    final seconds = _serverRetrySeconds[_serverRetryAttempt];
    if (_serverRetryAttempt < _serverRetrySeconds.length - 1) {
      _serverRetryAttempt++;
    }
    _scheduleRetry(Duration(seconds: seconds));
  }

  void _scheduleRetry(Duration delay) {
    if (_isClosed) return;
    _hasPendingSyncRequest = false;
    // If the timer fires while hidden, the next foreground event requests sync.
    _retryTimer = Timer(delay, requestSync);
  }

  void _listenForReconnection() {
    _networkSubscription = _connectivity.networkChanges.listen(
      (connected) {
        if (connected) requestSync();
      },
      onError: (Object _) {
        // A new save or resume also checks connectivity.
      },
      onDone: () => _networkSubscription = null,
    );
  }

  Future<void> _stopNetworkMonitoring() async {
    final subscription = _networkSubscription;
    _networkSubscription = null;
    try {
      await subscription?.cancel();
    } on Exception {
      // The listener is detached even if platform cleanup fails.
    }
  }

  Future<void> dispose() async {
    if (_isClosed) return;
    _isClosed = true;
    _isAppInForeground = false;
    _appLifecycle.dispose();
    _retryTimer?.cancel();
    try {
      await _stopNetworkMonitoring();
      await _activeSync;
    } finally {
      await _uploadingVisitIds.close();
      _instance = null;
    }
  }
}
