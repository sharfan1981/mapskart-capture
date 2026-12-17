import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mapskart_dashboard/features/trees/tree_status.dart';
import 'package:mapskart_dashboard/features/trees/trees_api.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('display_status_rules', () {
    const cases = {
      ('approved', 0): TreeStatus.approved,
      ('approved', 2): TreeStatus.approved,
      ('sent_back', 0): TreeStatus.sentBack,
      ('sent_back', 3): TreeStatus.sentBack,
      ('new', 0): TreeStatus.isNew,
      ('new', 1): TreeStatus.qcFlag,
      ('resubmitted', 0): TreeStatus.isNew,
      ('resubmitted', 4): TreeStatus.qcFlag,
      ('something_else', 0): TreeStatus.isNew,
    };
    for (final MapEntry(key: (state, flags), :value) in cases.entries) {
      expect(displayStatus(state, flags), value, reason: '$state/$flags');
    }
  });

  test('status_colours_match_canvas', () {
    expect(TreeStatus.approved.color, const Color(0xFF21D794));
    expect(TreeStatus.isNew.color, const Color(0xFF4C9BFF));
    expect(TreeStatus.qcFlag.color, const Color(0xFFF5B544));
    expect(TreeStatus.sentBack.color, const Color(0xFFFF7A6B));
  });

  test('status_url_param_round_trips', () {
    for (final s in TreeStatus.values) {
      expect(TreeStatus.fromParam(s.param), s);
    }
    expect(TreeStatus.fromParam('nope'), isNull);
    expect(TreeStatus.fromParam(null), isNull);
  });

  test('zone_outline_reads_polygon_geojson', () {
    final outline = zoneOutlineFromGeoJson({
      'type': 'Polygon',
      'coordinates': [
        [
          [101.8, 2.8],
          [101.9, 2.8],
          [101.9, 2.9],
          [101.8, 2.8],
        ],
      ],
    });
    expect(outline, hasLength(4));
    expect(outline.first, const LatLng(2.8, 101.8));
    expect(zoneOutlineFromGeoJson(null), isEmpty);
    expect(zoneOutlineFromGeoJson({'type': 'Point'}), isEmpty);
  });

  test('row_ranges_split_the_map_read_under_the_server_row_cap', () {
    expect(rowRanges(TreesApi.mapPointLimit), const [
      (0, 999),
      (1000, 1999),
      (2000, 2000),
    ]);
    expect(rowRanges(1000), const [(0, 999)]);
    expect(rowRanges(5, pageSize: 2), const [(0, 1), (2, 3), (4, 4)]);
    expect(rowRanges(0), isEmpty);
  });
}
