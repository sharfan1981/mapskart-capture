import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/features/trees/data/tag_counter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_server_api.dart';

const _ar = Membership(
  projectId: '11111111-1111-4111-8111-111111111111',
  projectName: 'POC Nilai',
  role: 'user',
  tagPrefix: 'T-',
  collectorCode: 'AR',
);

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('tag_counter_never_lowers', () async {
    final counter = TagCounter(prefs);
    expect(counter.highWater(_ar.projectId), 0);
    await counter.raiseTo(_ar.projectId, 12);
    expect(counter.highWater(_ar.projectId), 12);
    await counter.raiseTo(_ar.projectId, 5);
    expect(counter.highWater(_ar.projectId), 12);
    expect(prefs.getInt('tag.high.${_ar.projectId}'), 12);
    expect(TagCounter(prefs).highWater(_ar.projectId), 12);
    expect(counter.highWater('other'), 0);
  });

  test('format_pads_to_five_digits', () {
    expect(TagCounter.format(_ar, 12), 'T-AR-00012');
    expect(TagCounter.format(_ar, 123456), 'T-AR-123456');
  });

  test('number_of_parses_only_own_series', () {
    expect(TagCounter.numberOf(_ar, 'T-AR-00012'), 12);
    expect(TagCounter.numberOf(_ar, 'T-BK-00012'), isNull);
    expect(TagCounter.numberOf(_ar, 'T-AR-12x'), isNull);
    expect(TagCounter.numberOf(_ar, 'T-00012'), isNull);
    expect(TagCounter.numberOf(_ar, 'XT-AR-00012'), isNull);
    expect(TagCounter.numberOf(_ar, 'T-AR-'), isNull);
    const dotted = Membership(
      projectId: 'p',
      projectName: 'P',
      role: 'user',
      tagPrefix: 'A.',
      collectorCode: 'B',
    );
    expect(TagCounter.numberOf(dotted, 'A.B-00003'), 3);
    expect(TagCounter.numberOf(dotted, 'AxB-00003'), isNull);
  });

  test('refresh_high_water_raises_from_server', () async {
    final counter = TagCounter(prefs);
    final api = FakeServerApi()..tagHighWater = {_ar.projectId: 41};
    await refreshTagHighWater(counter, api, _ar.projectId);
    expect(counter.highWater(_ar.projectId), 41);
  });

  test('refresh_high_water_keeps_local_on_failure', () async {
    final counter = TagCounter(prefs);
    await counter.raiseTo(_ar.projectId, 7);
    final api = FakeServerApi()
      ..tagHighWater = {_ar.projectId: 41}
      ..failNext('myTagHighWater', const ServerFailure('offline'));
    await refreshTagHighWater(counter, api, _ar.projectId);
    expect(counter.highWater(_ar.projectId), 7);
  });
}
