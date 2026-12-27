import 'dart:async';
import 'dart:developer' show log;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'app_dependencies.dart';
import 'app_routes.dart';
import 'app_theme.dart';

class VisitsApp extends StatefulWidget {
  const VisitsApp({super.key});

  @override
  State<VisitsApp> createState() => _VisitsAppState();
}

class _VisitsAppState extends State<VisitsApp> {
  late Future<AppDependencies?> _dependencies;
  bool _canRetry = false;

  @override
  void initState() {
    super.initState();
    _dependencies = _initializeDependencies();
  }

  Future<AppDependencies?> _initializeDependencies() async {
    _canRetry = false;
    try {
      return await AppDependencies.initialize(isCancelled: () => !mounted);
    } catch (error, stack) {
      log('Could not start Shop Visits', error: error, stackTrace: stack);
      _canRetry = true;
      return null;
    }
  }

  void _retry() {
    if (!_canRetry) return;
    setState(() {
      _dependencies = _initializeDependencies();
    });
  }

  @override
  void dispose() {
    unawaited(
      _dependencies.then<void>((dependencies) => dependencies?.dispose()),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Shop Visits',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      routes: AppRoutes.routes,
      builder: (context, navigator) => FutureBuilder<AppDependencies?>(
        future: _dependencies,
        builder: (context, snapshot) {
          final dependencies = snapshot.data;
          if (dependencies == null) {
            return _buildStartupScreen(snapshot.connectionState);
          }
          return MultiRepositoryProvider(
            providers: [
              RepositoryProvider.value(value: dependencies.localDataSource),
              RepositoryProvider.value(value: dependencies.syncService),
            ],
            child: navigator!,
          );
        },
      ),
    );
  }

  Widget _buildStartupScreen(ConnectionState state) {
    return Scaffold(
      body: Center(
        child: state == ConnectionState.done
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Couldn’t start Shop Visits.'),
                  TextButton(onPressed: _retry, child: const Text('Try again')),
                ],
              )
            : const CircularProgressIndicator(
                semanticsLabel: 'Opening local storage',
              ),
      ),
    );
  }
}
