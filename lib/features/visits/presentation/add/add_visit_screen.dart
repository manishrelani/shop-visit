import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'add_visit_cubit.dart';

class AddVisitScreen extends StatelessWidget {
  const AddVisitScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final addVisitCubit = context.read<AddVisitCubit>();
    return BlocConsumer<AddVisitCubit, SaveStatus>(
      listener: (context, status) {
        if (status == SaveStatus.saved) Navigator.of(context).pop(true);
      },
      builder: (context, status) {
        final isSaving = status == SaveStatus.saving;
        return PopScope(
          canPop: !isSaving,
          child: Scaffold(
            appBar: AppBar(title: const Text('Log a visit')),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final field in VisitField.values) ...[
                      _VisitFormField(field: field, status: status),
                      const SizedBox(height: 12),
                    ],
                    if (status == SaveStatus.failed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            'Couldn’t save this visit on your phone. Please try again.',
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ),
                      ),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: isSaving
                          ? null
                          : () {
                              FocusManager.instance.primaryFocus?.unfocus();
                              addVisitCubit.saveVisit();
                            },
                      icon: isSaving
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_rounded),
                      label: Text(isSaving ? 'Saving…' : 'Save visit'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _VisitFormField extends StatelessWidget {
  const _VisitFormField({required this.field, required this.status});

  final VisitField field;
  final SaveStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          field == VisitField.note ? 'Note (optional)' : field.label,
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        TextFormField(
          enabled: status != SaveStatus.saving,
          onChanged: (value) => context.read<AddVisitCubit>().updateField(field, value),
          validator: (value) => field.validate(value ?? ''),
          autovalidateMode: status == SaveStatus.invalid ? AutovalidateMode.always : AutovalidateMode.onUserInteraction,
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          textCapitalization: field == VisitField.shopName ? TextCapitalization.words : TextCapitalization.sentences,
          textInputAction: field == VisitField.note ? TextInputAction.newline : TextInputAction.next,
          maxLength: field.limit,
          maxLines: field == VisitField.note ? 4 : 1,
          decoration: InputDecoration(
            hintText: switch (field) {
              VisitField.shopName => 'Enter shop name',
              VisitField.outcome => 'e.g. Order placed',
              VisitField.note => 'Add any details',
            },
          ),
        ),
      ],
    );
  }
}
