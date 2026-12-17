import 'package:mapskart_core/src/qc.dart';
import 'package:mapskart_core/src/tree_enums.dart';
import 'package:mapskart_core/src/tree_record.dart';

/// What the collector sees for a record in lists and on the map.
enum TreeStatus { ready, fix, draft }

/// Derived status: drafts are drafts; saved records with failures need a fix.
TreeStatus statusOf(TreeRecord record, List<QcCheck> checks) =>
    record.status == RecordStatus.draft
    ? TreeStatus.draft
    : checks.hasFailures
    ? TreeStatus.fix
    : TreeStatus.ready;
