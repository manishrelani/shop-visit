import 'package:flutter/widgets.dart';

class AppLifecycle {
  AppLifecycle(this._binding);

  final WidgetsBinding _binding;
  AppLifecycleListener? _listener;

  /// Reports current visibility immediately and replaces any previous observer.
  void observeVisibility(ValueChanged<bool> onChanged) {
    void reportVisibility(AppLifecycleState? state) {
      // A visible app can be inactive while a system overlay has focus.
      onChanged(
        state == AppLifecycleState.resumed || state == AppLifecycleState.inactive,
      );
    }

    _listener?.dispose();
    _listener = AppLifecycleListener(
      binding: _binding,
      onStateChange: reportVisibility,
    );
    reportVisibility(_binding.lifecycleState);
  }

  void dispose() {
    _listener?.dispose();
    _listener = null;
  }
}
