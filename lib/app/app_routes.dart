import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../features/visits/data/sync_service.dart';
import '../features/visits/data/visit_local_data_source.dart';
import '../features/visits/presentation/add/add_visit_cubit.dart';
import '../features/visits/presentation/add/add_visit_screen.dart';
import '../features/visits/presentation/list/visits_cubit.dart';
import '../features/visits/presentation/list/visits_screen.dart';
import 'route_names.dart';

abstract final class AppRoutes {
  static final routes = <String, WidgetBuilder>{
    RouteNames.visits: (_) => BlocProvider(
      create: (context) => VisitsCubit(
        context.read<VisitLocalDataSource>(),
        context.read<SyncService>(),
      ),
      child: const VisitsScreen(),
    ),
    RouteNames.addVisit: (_) => BlocProvider(
      create: (context) => AddVisitCubit(
        context.read<VisitLocalDataSource>(),
        context.read<SyncService>(),
      ),
      child: const AddVisitScreen(),
    ),
  };
}
