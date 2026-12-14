import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How the phone is connected, as far as sync cares.
enum NetworkKind {
  none,

  /// Wi-Fi or Ethernet.
  wifi,

  /// Online some other way (mobile data, VPN only, ...).
  mobile,
}

/// The phone's connection. Wraps `connectivity_plus` so tests can fake it.
abstract interface class NetworkStatus {
  Future<NetworkKind> current();
  Stream<NetworkKind> get changes;
}

class ConnectivityNetworkStatus implements NetworkStatus {
  ConnectivityNetworkStatus([Connectivity? connectivity])
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  static NetworkKind kindOf(List<ConnectivityResult> results) {
    if (results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet)) {
      return NetworkKind.wifi;
    }
    if (results.every((r) => r == ConnectivityResult.none)) {
      return NetworkKind.none;
    }
    return NetworkKind.mobile;
  }

  /// When the platform can't say, reports [NetworkKind.mobile]: "Photos on
  /// Wi-Fi only" then waits rather than spending mobile data.
  @override
  Future<NetworkKind> current() async {
    try {
      return kindOf(await _connectivity.checkConnectivity());
    } on Object {
      return NetworkKind.mobile;
    }
  }

  @override
  Stream<NetworkKind> get changes => _connectivity.onConnectivityChanged
      .map(kindOf)
      .handleError((Object _) {});
}

final networkStatusProvider = Provider<NetworkStatus>(
  (ref) => ConnectivityNetworkStatus(),
);
