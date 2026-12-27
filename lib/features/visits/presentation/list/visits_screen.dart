import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/route_names.dart';
import 'visit_card.dart';
import 'visits_cubit.dart';

class VisitsScreen extends StatelessWidget {
  const VisitsScreen({super.key});

  Future<void> _pickDay(BuildContext context) async {
    final visitsCubit = context.read<VisitsCubit>();
    final date = await showDatePicker(
      context: context,
      initialDate: visitsCubit.state.selectedDay,
      firstDate: DateTime(1900),
      lastDate: visitsCubit.today,
    );
    if (date != null && context.mounted) visitsCubit.selectDay(date);
  }

  Future<void> _addVisit(BuildContext context) async {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    final saved = await Navigator.of(context).pushNamed<bool>(RouteNames.addVisit);
    if (!context.mounted || saved != true) return;
    context.read<VisitsCubit>().showToday();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Visit saved.')));
  }

  @override
  Widget build(BuildContext context) {
    final day = context.select((VisitsCubit cubit) => cubit.state.selectedDay);
    final isToday = day == context.read<VisitsCubit>().today;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 88,
        titleSpacing: 20,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isToday ? 'Today’s visits' : 'Visits',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              MaterialLocalizations.of(context).formatFullDate(day),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: IconButton.outlined(
              tooltip: 'Choose date',
              onPressed: () => _pickDay(context),
              style: IconButton.styleFrom(
                foregroundColor: colors.primary,
                backgroundColor: colors.surface,
                side: BorderSide(color: colors.outlineVariant),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                minimumSize: const Size.square(48),
              ),
              icon: const Icon(Icons.calendar_today_outlined, size: 21),
            ),
          ),
        ],
      ),
      body: const SafeArea(child: _VisitsBody()),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        elevation: 2,
        onPressed: () => _addVisit(context),
        icon: const Icon(Icons.add),
        label: const Text('Log visit'),
      ),
    );
  }
}

class _VisitsBody extends StatelessWidget {
  const _VisitsBody();

  @override
  Widget build(BuildContext context) {
    final (day, loadFailed) = context.select(
      (VisitsCubit cubit) => (cubit.state.selectedDay, cubit.state.loadFailed),
    );
    // Only membership and order affect the list. Each row selects its own data.
    final visitIds = context
        .select(
          (VisitsCubit cubit) => cubit.state.visitsById?.keys,
        )
        ?.toList(growable: false);
    final isToday = day == context.read<VisitsCubit>().today;
    if (loadFailed) {
      return _ListMessage(
        icon: Icons.error_outline,
        title: 'Couldn’t load visits',
        action: TextButton(
          onPressed: () => context.read<VisitsCubit>().selectDay(day),
          child: const Text('Try again'),
        ),
      );
    }
    if (visitIds == null) {
      return const Center(
        child: CircularProgressIndicator(
          semanticsLabel: 'Loading visits',
        ),
      );
    }
    if (visitIds.isEmpty) {
      return _ListMessage(
        icon: Icons.storefront_outlined,
        title: isToday ? 'No visits yet' : 'No visits on this day',
        action: isToday ? const Text('Tap Log visit to add your first shop.') : null,
      );
    }
    return ListView.separated(
      key: ValueKey(day),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 104),
      itemCount: visitIds.length,
      findItemIndexCallback: (key) {
        if (key is! ValueKey<String>) return null;
        final index = visitIds.indexOf(key.value);
        return index < 0 ? null : index;
      },
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, index) {
        final visitId = visitIds[index];
        return BlocSelector<VisitsCubit, VisitsState, VisitCardData?>(
          key: ValueKey(visitId),
          selector: (state) => state.cardFor(visitId),
          builder: (context, card) {
            if (card == null) return const SizedBox.shrink();
            return VisitCard(visit: card.visit, status: card.status);
          },
        );
      },
    );
  }
}

class _ListMessage extends StatelessWidget {
  const _ListMessage({required this.icon, required this.title, this.action});

  final IconData icon;
  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 80),
        child: Column(
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: theme.colorScheme.primary.withValues(alpha: .09),
              child: Icon(icon, size: 36, color: theme.colorScheme.primary),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: 6),
              DefaultTextStyle(
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium!.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                child: action!,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
