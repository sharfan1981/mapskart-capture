import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapskart_capture/core/providers.dart';
import 'package:mapskart_capture/core/server/server_api.dart';
import 'package:mapskart_capture/features/auth/data/auth_service.dart';
import 'package:mapskart_capture/features/reviews/review_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_server_api.dart';

final _t0 = DateTime.utc(2026, 12, 14, 9);

Session _user(String id) =>
    Session(userId: id, displayName: id, memberships: const []);

/// A session the test can switch, as sign-out and sign-in would.
class _Switchable extends SessionNotifier {
  @override
  Session? build() => _user('user-a');

  // Test-only stand-in for sign-out and sign-in.
  // ignore: use_setters_to_change_properties
  void switchTo(Session? s) => state = s;
}

ReviewUpdate _u(String id, String state, Duration after, {String? note}) =>
    ReviewUpdate(treeId: id, state: state, note: note, at: _t0.add(after));

void main() {
  late SharedPreferences prefs;
  late ReviewStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    store = ReviewStore(prefs, userId: 'user-a');
  });

  test('merge_keeps_newest_per_tree', () async {
    await store.merge([
      _u('a', 'sent_back', const Duration(hours: 1), note: 'Retake trunk'),
      _u('a', 'approved', Duration.zero),
      _u('b', 'approved', Duration.zero),
    ]);
    // An older row in a later merge does not replace a newer one.
    await store.merge([_u('b', 'sent_back', const Duration(minutes: -5))]);

    expect(store.latest('a')!.state, 'sent_back');
    expect(store.latest('a')!.note, 'Retake trunk');
    expect(store.latest('b')!.state, 'approved');
    expect(store.latest('c'), isNull);

    // Kept across restarts.
    final reopened = ReviewStore(prefs, userId: 'user-a');
    expect(reopened.latest('a')!.state, 'sent_back');
    expect(reopened.latest('a')!.at, _t0.add(const Duration(hours: 1)));
    expect(reopened.latest('b')!.state, 'approved');
  });

  test('watermark_is_max_at', () async {
    expect(store.watermark, isNull);
    await store.merge([
      _u('a', 'approved', const Duration(minutes: 30)),
      _u('b', 'approved', const Duration(hours: 2)),
      _u('c', 'approved', Duration.zero),
    ]);
    expect(store.watermark, _t0.add(const Duration(hours: 2)));

    // Never moves back.
    await store.merge([_u('d', 'approved', Duration.zero)]);
    expect(store.watermark, _t0.add(const Duration(hours: 2)));

    // Stored as UTC ISO.
    expect(
      prefs.getString('reviews.watermark.user-a'),
      '2026-12-14T11:00:00.000Z',
    );
    expect(
      ReviewStore(prefs, userId: 'user-a').watermark,
      _t0.add(const Duration(hours: 2)),
    );
  });

  test('pull_overlaps_watermark_by_5_minutes', () async {
    final api = FakeServerApi();
    await store.merge([_u('a', 'approved', const Duration(hours: 1))]);

    await pullReviews(api, store);

    expect(api.methodsCalled, ['myReviewsSince']);
    expect(
      api.calls.single.$2.single,
      _t0.add(const Duration(hours: 1)).subtract(const Duration(minutes: 5)),
    );
  });

  test('first_pull_asks_for_everything', () async {
    final api = FakeServerApi()
      ..reviews = [_u('a', 'sent_back', Duration.zero, note: 'Wrong species')];

    await pullReviews(api, store);

    expect(api.calls.single.$2.single, isNull);
    expect(store.latest('a')!.note, 'Wrong species');
    expect(store.watermark, _t0);
  });

  test('duplicate_rows_from_overlap_are_harmless', () async {
    final rows = [
      _u('a', 'sent_back', Duration.zero, note: 'Retake trunk'),
      _u('b', 'approved', const Duration(minutes: 2)),
    ];
    final api = FakeServerApi()..reviews = rows;
    await pullReviews(api, store);

    // The overlap returns the same rows again, plus one new one.
    api.reviews = [...rows, _u('a', 'resubmitted', const Duration(hours: 1))];
    await pullReviews(api, store);
    api.reviews = [...rows];
    await pullReviews(api, store);

    expect(store.latest('a')!.state, 'resubmitted');
    expect(store.latest('b')!.state, 'approved');
    expect(store.watermark, _t0.add(const Duration(hours: 1)));
    expect(store.all, hasLength(2));
  });

  test('failed_pull_is_silent_and_changes_nothing', () async {
    final api = FakeServerApi()
      ..failNext('myReviewsSince', const ServerFailure('offline'));
    await pullReviews(api, store);
    expect(store.watermark, isNull);
    expect(store.all, isEmpty);
  });

  test('second_user_starts_fresh', () async {
    final container = ProviderContainer.test(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        sessionProvider.overrideWith(_Switchable.new),
      ],
    );
    final api = FakeServerApi()
      ..reviews = [_u('a', 'sent_back', Duration.zero, note: 'Retake trunk')];

    // User A pulls: reviews and a watermark.
    await pullReviews(api, container.read(reviewStoreProvider));
    expect(container.read(reviewStoreProvider).latest('a'), isNotNull);
    expect(container.read(reviewStoreProvider).watermark, _t0);

    // Signed out: an empty store, nothing kept.
    final session = container.read(sessionProvider.notifier) as _Switchable
      ..switchTo(null);
    expect(container.read(reviewStoreProvider).all, isEmpty);
    expect(container.read(reviewStoreProvider).watermark, isNull);

    // User B signs in on the same phone.
    session.switchTo(_user('user-b'));
    final b = container.read(reviewStoreProvider);
    expect(b.latest('a'), isNull);
    expect(b.watermark, isNull);
    api
      ..calls.clear()
      ..reviews = [];
    await pullReviews(api, b);
    expect(api.calls.single.$2.single, isNull);
    expect(b.all, isEmpty);

    // A's data is still there when A signs back in.
    session.switchTo(_user('user-a'));
    expect(
      container.read(reviewStoreProvider).latest('a')!.note,
      'Retake trunk',
    );
  });

  test('old_unkeyed_keys_are_ignored', () async {
    SharedPreferences.setMockInitialValues({
      'reviews.v1':
          '{"a":{"state":"approved","note":null,'
          '"at":"2026-12-14T09:00:00.000Z"}}',
      'reviews.watermark': '2026-12-14T09:00:00.000Z',
    });
    final old = await SharedPreferences.getInstance();
    final store = ReviewStore(old, userId: 'user-a');
    expect(store.latest('a'), isNull);
    expect(store.watermark, isNull);
    expect(old.getString('reviews.v1'), isNotNull);
  });
}
