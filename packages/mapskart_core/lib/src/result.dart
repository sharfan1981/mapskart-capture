/// A typed outcome for recoverable I/O: either [Ok] with a value or [Err]
/// with a [Failure]. Switch on it exhaustively; never throw across a layer.
sealed class Result<T, F extends Failure> {
  const Result();
}

final class Ok<T, F extends Failure> extends Result<T, F> {
  const Ok(this.value);
  final T value;
}

final class Err<T, F extends Failure> extends Result<T, F> {
  const Err(this.failure);
  final F failure;
}

/// Base of every failure. [code] is stable and is what the UI maps to a
/// localized message; [cause] is kept for logs only.
abstract class Failure {
  const Failure(this.code, {this.cause});
  final String code;
  final Object? cause;

  @override
  String toString() => '$runtimeType($code${cause == null ? '' : ': $cause'})';
}
