import 'package:connectivity_plus/connectivity_plus.dart';

class NetworkConnectivity {
  NetworkConnectivity(this._connectivity);

  final Connectivity _connectivity;

  Stream<bool> get networkChanges => _connectivity.onConnectivityChanged.map(_hasNetwork);

  Future<bool> hasNetworkConnection() async => _hasNetwork(await _connectivity.checkConnectivity());

  bool _hasNetwork(List<ConnectivityResult> networks) => networks.any(
    (network) => network != ConnectivityResult.none,
  );
}
