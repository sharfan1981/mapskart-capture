import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/features/trees/data/tag_counter.dart';
import 'package:mapskart_capture/features/trees/data/tree_repository.dart';
import 'package:mapskart_capture/features/trees/data/tree_store.dart';
import 'package:mapskart_core/mapskart_core.dart';
import 'package:uuid/uuid.dart';

final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
);
final _oldTag = RegExp(r'^T-(\d+)$');

/// Records with projectId == null get the active project and the user, an
/// uuid id when the old id is not a uuid, and a new-style tag when the old
/// tag matches ^T-\d+$. Photo keys in record.photos are kept as they are.
///
/// Old tags are renumbered in their old order. Other records are returned
/// as they are, in place.
List<TreeRecord> adoptLegacy(
  List<TreeRecord> records, {
  required Membership project,
  required String collectorId,
  required int Function() nextNumber,
  required String Function() newId,
}) {
  int? oldNumber(TreeRecord r) =>
      int.tryParse(_oldTag.firstMatch(r.tag)?.group(1) ?? '');

  final renumber = [
    for (final r in records)
      if (r.projectId == null && oldNumber(r) != null) r,
  ]..sort((a, b) => oldNumber(a)!.compareTo(oldNumber(b)!));
  final newTags = {
    for (final r in renumber) r.id: TagCounter.format(project, nextNumber()),
  };

  return [
    for (final r in records)
      if (r.projectId != null)
        r
      else
        TreeRecord.fromJson({
          ...r.toJson(),
          'id': _uuid.hasMatch(r.id) ? r.id : newId(),
          'tag': newTags[r.id] ?? r.tag,
          'projectId': project.projectId,
          'collectorId': collectorId,
        }),
  ];
}

/// Adopts [repo]'s records that have no project into [project], numbering
/// old tags after the next free number, and raises [tags] to the highest
/// number used. Does nothing when there is nothing to adopt.
Future<Result<void, PersistFailure>> adoptLegacyRecords(
  TreeRepository repo,
  TagCounter tags, {
  required Membership project,
  required String collectorId,
}) async {
  final records = repo.all;
  if (!records.any((r) => r.projectId == null)) return const Ok(null);
  var next = repo.nextTagNumber(project);
  var highest = 0;
  final adopted = adoptLegacy(
    records,
    project: project,
    collectorId: collectorId,
    nextNumber: () => highest = next++,
    newId: () => const Uuid().v4(),
  );
  final result = await repo.replaceAll(adopted);
  if (result is Ok && highest > 0) {
    await tags.raiseTo(project.projectId, highest);
  }
  return result;
}
