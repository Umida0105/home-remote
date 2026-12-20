import '../models/ir_profile.dart';
import '../models/ir_signal.dart';

/// Keys that have a fixed place on a remote control screen.
///
/// The aliases are names after [normalizeKeyName], the best match first.
enum RemoteKey {
  power(['power', 'pwr', 'onoff', 'lapower', 'denonpower']),
  powerOn(['poweron', 'on', 'on/speed']),
  powerOff(['poweroff', 'off', 'standby']),
  mute(['mute', 'muting', 'mutingaudio']),
  up(['up']),
  down(['down']),
  left(['left']),
  right(['right']),
  ok(['ok', 'enter', 'select', 'ent']),
  volumeUp(['volup', 'volumeup', 'vup']),
  volumeDown(['voldn', 'volumedn', 'vdn']),
  channelUp(['chnext', 'chup', 'channelup', 'channext', 'chaup']),
  channelDown(['chprev', 'chdn', 'channeldn', 'chanprev', 'chadn']),
  back(['back', 'return', 'exit']),
  home(['home', 'homemenu', 'menu', 'mainmenu', 'topmenu']),
  source(['source', 'input', 'sources', 'tvvideo', 'av']),
  digit0(['0']),
  digit1(['1']),
  digit2(['2']),
  digit3(['3']),
  digit4(['4']),
  digit5(['5']),
  digit6(['6']),
  digit7(['7']),
  digit8(['8']),
  digit9(['9']);

  const RemoteKey(this.aliases);

  final List<String> aliases;

  /// The keys 0 to 9, in that order.
  static final digits = values.sublist(digit0.index);
}

/// Brings the spellings of recorded key names together, so that `Vol_up`,
/// `VOL+` and `+ Vol` are equal.
String normalizeKeyName(String name) {
  var key = name.toLowerCase().replaceAll(RegExp(r'[\s_.:]+'), '');
  key = key.replaceFirstMapped(
    RegExp(r'^(?:num|button)(\d)$'),
    (match) => match[1]!,
  );
  key = key.replaceFirstMapped(
    RegExp(r'^([+-])([a-z].*)$'),
    (match) => '${match[2]}${match[1]}',
  );
  key = key.replaceFirstMapped(
    RegExp(r'^(.+)(?:\+|plus)$'),
    (match) => '${match[1]}up',
  );
  return key.replaceFirstMapped(
    RegExp(r'^(.+)(?:-|minus|down)$'),
    (match) => '${match[1]}dn',
  );
}

/// Finds the signals of a recorded remote by their purpose.
class RemoteKeyMap {
  RemoteKeyMap(IrProfile profile) : signals = profile.signals {
    final byName = <String, IrSignal>{};
    for (final signal in signals) {
      byName.putIfAbsent(normalizeKeyName(signal.name), () => signal);
    }
    for (final key in RemoteKey.values) {
      for (final alias in key.aliases) {
        if (byName[alias] case final signal?) {
          _keys[key] = signal;
          break;
        }
      }
    }
  }

  final List<IrSignal> signals;
  final _keys = <RemoteKey, IrSignal>{};

  IrSignal? operator [](RemoteKey key) => _keys[key];

  /// The signals to send on consecutive presses of one power key. Some remotes
  /// have separate keys for on and off.
  List<IrSignal> get power => switch (this[RemoteKey.power]) {
    final signal? => [signal],
    null => [?this[RemoteKey.powerOn], ?this[RemoteKey.powerOff]],
  };

  /// The signals that try out whether this remote fits the device.
  List<IrSignal> get test => power.isNotEmpty
      ? power
      : [this[RemoteKey.mute] ?? this[RemoteKey.volumeUp] ?? signals.first];

  /// Everything that is not in [shown].
  List<IrSignal> except(Iterable<IrSignal> shown) {
    final hidden = Set<IrSignal>.identity()..addAll(shown);
    return [
      for (final signal in signals)
        if (!hidden.contains(signal)) signal,
    ];
  }
}
