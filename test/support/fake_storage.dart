import 'package:flutter_test/flutter_test.dart';
import 'package:home_remote/services/remote_store.dart';

/// Stands in for the storage of the phone and returns what it holds.
Map<String, String> fakeStorage() {
  final stored = <String, String>{};
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(RemoteStore.channel, (call) async {
    final key = call.method.substring(3);
    if (call.method.startsWith('get')) return stored[key];
    if (call.arguments case final String value) {
      stored[key] = value;
    } else {
      stored.remove(key);
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(RemoteStore.channel, null),
  );
  return stored;
}
