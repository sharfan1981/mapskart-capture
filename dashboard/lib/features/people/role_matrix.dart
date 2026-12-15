import 'package:mapskart_dashboard/core/l10n.dart';
import 'package:mapskart_ui/mapskart_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The static "What each role can do" table, as on the canvas.
class RoleMatrix extends StatelessWidget {
  const RoleMatrix({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final yes = l10n.matrixYes;
    final no = l10n.matrixNo;
    final rows = <(String, String, String, String)>[
      (
        l10n.matrixSeeProjects,
        l10n.matrixAll,
        l10n.matrixAssigned,
        l10n.matrixAssigned,
      ),
      (l10n.matrixCapture, yes, yes, yes),
      (
        l10n.matrixSeeRecords,
        l10n.matrixAll,
        l10n.matrixProject,
        l10n.matrixOwnPlusMap,
      ),
      (l10n.matrixApprove, yes, yes, no),
      (l10n.matrixExport, yes, l10n.matrixProject, no),
      (l10n.matrixInvite, l10n.matrixAnyone, l10n.matrixUsersInProject, no),
      (l10n.matrixSetup, yes, l10n.matrixProject, no),
      (l10n.matrixCreateProjects, yes, no, no),
      (l10n.matrixMakeAdmin, yes, no, no),
      (l10n.matrixAudit, yes, no, no),
    ];
    const head = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: PulseColors.inkMuted,
    );
    Widget cell(String text, {bool header = false, bool first = false}) =>
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 14,
            vertical: header ? 10 : 12,
          ),
          child: Text(
            text,
            textAlign: first ? TextAlign.start : TextAlign.center,
            style: header
                ? head
                : first
                ? const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)
                : TextStyle(
                    fontSize: 13,
                    color: text == no
                        ? PulseColors.inkMuted
                        : PulseColors.pulseGreen,
                  ),
          ),
        );
    const line = BoxDecoration(
      border: Border(bottom: BorderSide(color: PulseColors.line)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PulseSpace.s3,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.matrixTitle,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
        Container(
          key: const Key('roleMatrix'),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: PulseColors.surfaceRaised,
            border: Border.all(color: PulseColors.line),
            borderRadius: BorderRadius.circular(PulseRadius.lg),
          ),
          child: Table(
            columnWidths: const {
              0: FlexColumnWidth(46),
              1: FlexColumnWidth(18),
              2: FlexColumnWidth(18),
              3: FlexColumnWidth(18),
            },
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              TableRow(
                decoration: line,
                children: [
                  cell(l10n.matrixPermission, header: true, first: true),
                  cell(l10n.roleSuperAdmin, header: true),
                  cell(l10n.roleAdmin, header: true),
                  cell(l10n.roleUser, header: true),
                ],
              ),
              for (final (i, r) in rows.indexed)
                TableRow(
                  decoration: i == rows.length - 1 ? null : line,
                  children: [
                    cell(r.$1, first: true),
                    cell(r.$2),
                    cell(r.$3),
                    cell(r.$4),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}
