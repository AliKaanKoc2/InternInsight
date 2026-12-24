import 'dart:async';

/// synced: the server confirmed the change.
/// queued: no answer yet. Firestore keeps the change on the device and sends
/// it when the connection is back.
enum WriteResult { synced, queued }

const offlineSaveMessage =
    'You are offline. The change is saved on this phone and will be sent '
    'when you reconnect.';

/// A Firestore write only completes when the server answers, so without a
/// connection it would keep a loading indicator on the screen forever.
/// This waits for a short time and then reports the change as queued.
Future<WriteResult> waitForServer(
  Future<void> write, {
  Duration limit = const Duration(seconds: 5),
}) async {
  try {
    await write.timeout(limit);
    return WriteResult.synced;
  } on TimeoutException {
    return WriteResult.queued;
  }
}
