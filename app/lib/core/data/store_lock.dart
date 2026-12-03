import 'dart:async';

/// Runs the work that touches the app's stored files one at a time: the
/// start-up sweep, an export and a restore's unpacking and swap (S03-26,
/// QA's observation 9 on S03-23). A restore never unpacks or swaps while
/// the sweep runs, and the sweep never lists a folder mid-swap.
class StoreLock {
  Future<void> _last = Future.value();

  /// Runs [action] once every earlier action has finished, failed or not.
  Future<T> run<T>(Future<T> Function() action) {
    final previous = _last;
    final done = Completer<void>();
    _last = done.future;
    return previous.then((_) => action()).whenComplete(done.complete);
  }
}
