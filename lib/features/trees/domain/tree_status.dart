import 'package:mapskart_capture/features/trees/domain/qc.dart';
import 'package:mapskart_capture/features/trees/domain/tree_enums.dart';
import 'package:mapskart_capture/features/trees/domain/tree_record.dart';

/// What the collector sees for a record in lists and on the map.
enum TreeStatus { ready, fix, draft }

/// Derived status: drafts are drafts; saved records with failures need a fix.
TreeStatus statusOf(TreeRecord record, List<QcCheck> checks) =>
    record.status == RecordStatus.draft
    ? TreeStatus.draft
    : checks.hasFailures
    ? TreeStatus.fix
    : TreeStatus.ready;
