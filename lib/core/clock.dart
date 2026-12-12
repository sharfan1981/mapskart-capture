import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The single source of "now". Inject it; never call `DateTime.now()` in
/// domain or data code.
abstract interface class Clock {
  DateTime now();
}

class SystemClock implements Clock {
  const SystemClock();
  @override
  DateTime now() => DateTime.now();
}

final clockProvider = Provider<Clock>((ref) => const SystemClock());
