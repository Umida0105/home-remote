import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../models/ac_state.dart';
import '../models/device_category.dart';
import '../models/pairing_candidate.dart';
import '../models/saved_remote.dart';
import 'ir_service.dart';
import 'signal_sender.dart';

/// The saved remotes, in the order they were added.
///
/// They are only stored on the phone.
class RemoteStore extends ValueNotifier<List<SavedRemote>> {
  RemoteStore() : super(const []);

  static const channel = MethodChannel('io.github.homeremote/settings');

  final _senders = <int, SignalSender>{};

  /// Reads the stored remotes. Those that cannot be read are left out.
  Future<void> load() async {
    final stored = await _invoke('getRemotes');
    if (stored == null) return;
    final remotes = <SavedRemote>[];
    try {
      for (final json in jsonDecode(stored) as List<dynamic>) {
        try {
          remotes.add(SavedRemote.fromJson(json as Map<String, dynamic>));
        } on Object {
          // The other remotes are still usable.
        }
      }
    } on Object {
      return;
    }
    value = remotes;
  }

  /// Keeps the remote that worked and returns it.
  ///
  /// Testing the same codes again updates the earlier entry, unless the user
  /// has named it: then it may be in another room, so a second one is added.
  SavedRemote add({
    required DeviceCategory category,
    required String brandName,
    required PairingCandidate candidate,
    AcState? acState,
  }) {
    for (final remote in value) {
      if (remote.category == category &&
          remote.brandName == brandName &&
          remote.customName == null &&
          remote.uses(candidate)) {
        if (acState == null) return remote;
        final updated = remote.withAcState(acState, acState);
        _replace(updated);
        return updated;
      }
    }
    var id = 1;
    for (final remote in value) {
      if (remote.id >= id) id = remote.id + 1;
    }
    final remote = SavedRemote(
      id: id,
      category: category,
      brandName: brandName,
      protocol: switch (candidate) {
        AcCandidate(:final protocol) => protocol,
        ProfileCandidate() => null,
      },
      model: switch (candidate) {
        AcCandidate() => null,
        ProfileCandidate(:final profile) => profile.model,
      },
      number: _freeNumber(category, brandName),
      acState: acState,
      poweredAcState: acState,
    );
    _save([...value, remote]);
    return remote;
  }

  /// A null [name] brings back the default name.
  Future<void> rename(int id, String? name) async {
    final remote = _find(id);
    if (remote == null) return;
    await _replace(
      remote.withName(
        name,
        number: name == null
            ? _freeNumber(remote.category, remote.brandName, except: id)
            : remote.number,
      ),
    );
  }

  Future<void> remove(int id) async {
    _senders.remove(id);
    await _save([
      for (final remote in value)
        if (remote.id != id) remote,
    ]);
  }

  Future<void> setAcState(int id, AcState state, AcState? powered) async {
    final remote = _find(id);
    if (remote != null) await _replace(remote.withAcState(state, powered));
  }

  /// One sender per remote while the app runs, see [SignalSender].
  SignalSender senderFor(int id, IrService irService) =>
      _senders.putIfAbsent(id, () => SignalSender(irService));

  /// Lets a remote go on with the [sender] that tested it.
  void keepSender(int id, SignalSender sender) => _senders[id] = sender;

  SavedRemote? _find(int id) {
    for (final remote in value) {
      if (remote.id == id) return remote;
    }
    return null;
  }

  /// The smallest number that no other remote with a default name has.
  int _freeNumber(DeviceCategory category, String brandName, {int? except}) {
    final taken = {
      for (final remote in value)
        if (remote.id != except &&
            remote.customName == null &&
            remote.category == category &&
            remote.brandName == brandName)
          remote.number,
    };
    var number = 1;
    while (taken.contains(number)) {
      number++;
    }
    return number;
  }

  Future<void> _replace(SavedRemote changed) => _save([
    for (final remote in value) remote.id == changed.id ? changed : remote,
  ]);

  Future<void> _save(List<SavedRemote> remotes) async {
    value = remotes;
    await _invoke(
      'setRemotes',
      jsonEncode([for (final remote in remotes) remote.toJson()]),
    );
  }

  Future<String?> _invoke(String method, [String? argument]) async {
    try {
      return await channel.invokeMethod<String>(method, argument);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
