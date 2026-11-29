/// Minimal Result type: every repository/service call returns either a
/// value or a typed failure, so the UI can show a real error instead of
/// crashing or silently showing an empty screen.
sealed class Result<T> {
  const Result();
}

class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

class Err<T> extends Result<T> {
  const Err(this.message, {this.code});
  final String message;
  final String? code;
}
