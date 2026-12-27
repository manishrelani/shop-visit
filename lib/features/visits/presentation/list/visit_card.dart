import 'package:material_ui/material_ui.dart';

import '../../../../core/database/app_database.dart';
import 'visits_cubit.dart';

const _warningColor = Color(0xFFAA6200);

class VisitCard extends StatefulWidget {
  const VisitCard({super.key, required this.visit, required this.status});

  final Visit visit;
  final VisitSyncStatus status;

  @override
  State<VisitCard> createState() => _VisitCardState();
}

class _VisitCardState extends State<VisitCard> {
  static const _padding = EdgeInsets.symmetric(horizontal: 18, vertical: 16);
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: _buildCard);

  bool _noteOverflows(String note, TextStyle style, double width) {
    // Always measure the collapsed preview, even while the full note is open.
    final preview = TextPainter(
      text: TextSpan(text: note, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: width);
    final overflows = preview.didExceedMaxLines;
    preview.dispose();
    return overflows;
  }

  Widget _buildCard(BuildContext context, BoxConstraints constraints) {
    final visit = widget.visit;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    const radius = BorderRadius.all(Radius.circular(16));
    final isPending = widget.status == VisitSyncStatus.pending;
    final note = visit.note.trim();
    final noteStyle = theme.textTheme.bodyMedium!.copyWith(
      color: colors.onSurfaceVariant,
      fontWeight: MediaQuery.boldTextOf(context) ? FontWeight.bold : null,
    );
    final canExpand =
        note.isNotEmpty &&
        _noteOverflows(note, noteStyle, constraints.deflate(_padding).maxWidth);
    final expanded = canExpand && _isExpanded;
    return Semantics(
      label: switch (widget.status) {
        VisitSyncStatus.pending => 'Pending',
        VisitSyncStatus.syncing => 'Syncing',
        VisitSyncStatus.synced => 'Synced',
      },
      expanded: canExpand ? expanded : null,
      child: Stack(
        children: [
          Material(
            color: colors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: BorderSide(
                color: isPending ? _warningColor : colors.outlineVariant,
              ),
            ),
            child: InkWell(
              borderRadius: radius,
              onTap: canExpand
                  ? () => setState(() => _isExpanded = !_isExpanded)
                  : null,
              child: Padding(
                padding: _padding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _VisitCardHeader(
                      shopName: visit.shopName,
                      status: widget.status,
                      canExpand: canExpand,
                      isExpanded: expanded,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      visit.outcome,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: colors.primary,
                      ),
                    ),
                    if (note.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        note,
                        maxLines: expanded ? null : 1,
                        overflow: expanded
                            ? TextOverflow.visible
                            : TextOverflow.ellipsis,
                        style: noteStyle,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (widget.status == VisitSyncStatus.syncing)
            const Positioned.fill(
              child: IgnorePointer(child: _UploadingBorder()),
            ),
        ],
      ),
    );
  }
}

class _VisitCardHeader extends StatelessWidget {
  const _VisitCardHeader({
    required this.shopName,
    required this.status,
    required this.canExpand,
    required this.isExpanded,
  });

  final String shopName;
  final VisitSyncStatus status;
  final bool canExpand;
  final bool isExpanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isPending = status == VisitSyncStatus.pending;
    return Row(
      children: [
        Expanded(
          child: Text(
            shopName,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 17,
            ),
          ),
        ),
        if (status != VisitSyncStatus.syncing)
          Tooltip(
            message: isPending ? 'Pending' : 'Synced',
            excludeFromSemantics: true,
            triggerMode: TooltipTriggerMode.longPress,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 4,
              ),
              child: Icon(
                isPending ? Icons.warning_amber_rounded : Icons.check_rounded,
                color: isPending ? _warningColor : colors.primary,
                size: 20,
              ),
            ),
          ),
        if (canExpand)
          Icon(
            isExpanded ? Icons.expand_less : Icons.expand_more,
            color: colors.onSurfaceVariant,
          ),
      ],
    );
  }
}

class _UploadingBorder extends StatefulWidget {
  const _UploadingBorder();

  @override
  State<_UploadingBorder> createState() => _UploadingBorderState();
}

class _UploadingBorderState extends State<_UploadingBorder>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _BorderPainter(
        _animation,
        Theme.of(context).colorScheme.primary,
      ),
    ),
  );
}

class _BorderPainter extends CustomPainter {
  _BorderPainter(this.animation, this.color) : super(repaint: animation);

  final Animation<double> animation;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(1),
      const Radius.circular(15),
    );
    final path = Path()..addRRect(rect);
    final outline = path.computeMetrics().first;
    final start = outline.length * animation.value;
    final end = start + outline.length * .3;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(outline.extractPath(start, end), paint);
    if (end > outline.length) {
      canvas.drawPath(outline.extractPath(0, end - outline.length), paint);
    }
  }

  @override
  bool shouldRepaint(_BorderPainter old) =>
      color != old.color || animation != old.animation;
}
