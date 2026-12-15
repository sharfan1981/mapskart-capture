import 'package:intl/intl.dart';
import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_dashboard/features/trees/tree_status.dart';
import 'package:mapskart_dashboard/features/trees/trees_api.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The Tree records table: one page of rows, selectable text, and the
/// pager. Clicking a row selects it.
class TreesTable extends StatelessWidget {
  const TreesTable({
    required this.page,
    required this.pageNumber,
    required this.pageSize,
    required this.selectedId,
    required this.onSelect,
    required this.onPage,
    super.key,
  });

  final TreePage page;

  /// 1-based.
  final int pageNumber;
  final int pageSize;
  final String? selectedId;
  final ValueChanged<String> onSelect;
  final ValueChanged<int> onPage;

  /// Below this the table scrolls sideways rather than squeezing.
  static const minWidth = 640.0;

  static const _flex = [12, 26, 9, 9, 16, 12, 16];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pages = page.total == 0 ? 1 : (page.total / pageSize).ceil();
    final from = page.total == 0 ? 0 : (pageNumber - 1) * pageSize + 1;
    final to = from == 0 ? 0 : from + page.rows.length - 1;
    final body = Column(
      children: [
        _HeaderRow(flex: _flex, l10n: l10n),
        Expanded(
          child: page.rows.isEmpty
              ? Center(
                  child: Text(
                    l10n.recordsEmpty,
                    style: const TextStyle(color: PulseColors.inkMuted),
                  ),
                )
              : SelectionArea(
                  child: ListView.builder(
                    itemCount: page.rows.length,
                    itemBuilder: (context, i) {
                      final row = page.rows[i];
                      return _Row(
                        key: ValueKey(row.id),
                        row: row,
                        flex: _flex,
                        selected: row.id == selectedId,
                        onTap: () => onSelect(row.id),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: PulseColors.surfaceRaised,
        border: Border.all(color: PulseColors.line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => box.maxWidth >= minWidth
                    ? body
                    : SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(width: minWidth, child: body),
                      ),
              ),
            ),
            DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: PulseColors.line)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PulseSpace.s4,
                  vertical: PulseSpace.s2,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.pagerShowing(from, to, page.total),
                        style: _muted,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(l10n.pagerPage(pageNumber, pages), style: _muted),
                    const SizedBox(width: PulseSpace.s2),
                    IconButton(
                      key: const Key('previousPage'),
                      tooltip: l10n.pagerPrevious,
                      onPressed: pageNumber > 1
                          ? () => onPage(pageNumber - 1)
                          : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    IconButton(
                      key: const Key('nextPage'),
                      tooltip: l10n.pagerNext,
                      onPressed: pageNumber < pages
                          ? () => onPage(pageNumber + 1)
                          : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _muted = TextStyle(fontSize: 12, color: PulseColors.inkMuted);

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({required this.flex, required this.l10n});
  final List<int> flex;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final titles = [
      l10n.colTag,
      l10n.colSpecies,
      l10n.colHeight,
      l10n.colDbh,
      l10n.colCollector,
      l10n.colSynced,
      l10n.colStatus,
    ];
    const style = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: PulseColors.inkMuted,
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: PulseColors.line)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            for (final (i, t) in titles.indexed)
              _Cell(
                flex: flex[i],
                end: i == 2 || i == 3,
                child: Text(t, style: style),
              ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.row,
    required this.flex,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final TreeRow row;
  final List<int> flex;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = row.status;
    final species = row.speciesScientific ?? row.speciesLocal;
    final synced = DateFormat.MMMd().add_Hm().format(row.syncedAt.toLocal());
    return Material(
      color: selected ? PulseColors.surfaceSelected : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: PulseColors.line)),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kMinTouchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  _Cell(
                    flex: flex[0],
                    child: Text(
                      row.tag,
                      key: const Key('rowTag'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: PulseColors.pulseGreen,
                      ),
                    ),
                  ),
                  _Cell(
                    flex: flex[1],
                    child: Text(
                      species ?? l10n.noValue,
                      style: TextStyle(
                        fontSize: 13,
                        fontStyle: species == row.speciesScientific
                            ? FontStyle.italic
                            : FontStyle.normal,
                      ),
                    ),
                  ),
                  _Cell(
                    flex: flex[2],
                    end: true,
                    child: Text(switch (row.heightM) {
                      final h? => l10n.heightValue(h.toStringAsFixed(1)),
                      null => l10n.noValue,
                    }, style: _cell),
                  ),
                  _Cell(
                    flex: flex[3],
                    end: true,
                    child: Text(switch (row.dbhCm) {
                      final d? => l10n.dbhValue(d.toStringAsFixed(0)),
                      null => l10n.noValue,
                    }, style: _cell),
                  ),
                  _Cell(
                    flex: flex[4],
                    child: Text(
                      row.collectorName ?? l10n.noValue,
                      style: _cell,
                    ),
                  ),
                  _Cell(
                    flex: flex[5],
                    child: Text(
                      synced,
                      style: _cell.copyWith(color: PulseColors.inkMuted),
                    ),
                  ),
                  _Cell(
                    flex: flex[6],
                    child: StatusLabel(status: status),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const _cell = TextStyle(fontSize: 13);

class _Cell extends StatelessWidget {
  const _Cell({required this.flex, required this.child, this.end = false});
  final int flex;
  final Widget child;
  final bool end;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: PulseSpace.s3),
        child: Align(
          alignment: end
              ? AlignmentDirectional.centerEnd
              : AlignmentDirectional.centerStart,
          child: child,
        ),
      ),
    );
  }
}

/// A status dot and its label, in the status colour.
class StatusLabel extends StatelessWidget {
  const StatusLabel({required this.status, super.key});
  final TreeStatus status;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: status.color,
            shape: BoxShape.circle,
          ),
        ),
        Flexible(
          child: Text(
            status.label(context.l10n),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: status.color,
            ),
          ),
        ),
      ],
    );
  }
}
