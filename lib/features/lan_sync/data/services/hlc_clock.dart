import 'dart:math' as math;

import 'package:uuid/uuid.dart';

/// Generates time-ordered UUIDv7 identifiers for cross-device sync records.
abstract final class SyncIdGenerator {
  static const Uuid _uuid = Uuid();

  static String newId() => _uuid.v7();
}

/// Lexicographically sortable Hybrid Logical Clock (`<ms13>-<cnt4>-<deviceId>`).
///
/// Guarantees deterministic causal ordering across devices even when mobile
/// wall clocks drift by seconds or minutes.
class HlcClock {
  HlcClock({required this.deviceId, DateTime Function()? nowProvider})
      : _nowProvider = nowProvider ?? (() => DateTime.now().toUtc());

  String deviceId;
  final DateTime Function() _nowProvider;

  int _lastMs = 0;
  int _counter = 0;

  String tick() {
    final int physicalMs = _nowProvider().millisecondsSinceEpoch;
    if (physicalMs > _lastMs) {
      _lastMs = physicalMs;
      _counter = 0;
    } else {
      _counter += 1;
    }
    return format(_lastMs, _counter, deviceId);
  }

  String receive(String remoteHlc) {
    final ({int ms, int counter, String node})? parsed = parse(remoteHlc);
    final int physicalMs = _nowProvider().millisecondsSinceEpoch;
    if (parsed == null) {
      return tick();
    }

    final int maxMs = math.max(physicalMs, math.max(_lastMs, parsed.ms));
    if (maxMs == _lastMs && maxMs == parsed.ms) {
      _counter = math.max(_counter, parsed.counter) + 1;
    } else if (maxMs == _lastMs) {
      _counter += 1;
    } else if (maxMs == parsed.ms) {
      _counter = parsed.counter + 1;
    } else {
      _counter = 0;
    }
    _lastMs = maxMs;
    return format(_lastMs, _counter, deviceId);
  }

  static String format(int ms, int counter, String node) {
    final String msPart = ms.toString().padLeft(13, '0');
    final String counterPart = counter.toString().padLeft(4, '0');
    return '$msPart-$counterPart-$node';
  }

  static ({int ms, int counter, String node})? parse(String raw) {
    final int firstDash = raw.indexOf('-');
    if (firstDash <= 0) return null;
    final int secondDash = raw.indexOf('-', firstDash + 1);
    if (secondDash <= firstDash + 1) return null;
    final int? ms = int.tryParse(raw.substring(0, firstDash));
    final int? counter = int.tryParse(raw.substring(firstDash + 1, secondDash));
    if (ms == null || counter == null) return null;
    return (
      ms: ms,
      counter: counter,
      node: raw.substring(secondDash + 1),
    );
  }

  /// Returns `> 0` if [a] is newer than [b], `< 0` if older, `0` if equal.
  static int compare(String a, String b) => a.compareTo(b);
}
