import '../constants/yolo_config.dart';

/// One obstacle as the user hears about it.
typedef Obstacle = ({String label, String distance, String position});

/// Turns noisy frame-by-frame detections into warnings worth saying.
///
/// - An obstacle counts once two frames agree, and is kept through short gaps, so
///   a flicker is neither announced nor repeated.
/// - It is announced when it appears, gets closer, or changes side while near.
/// - The closest obstacle is always next. Nothing waits in a queue, so a warning
///   is never out of date when it is spoken.
class HazardTracker {
  static const _hold = Duration(seconds: 2);
  static const _lightFrames = 3;
  static const _lightReminder = Duration(seconds: 4);

  final _tracks = <String, _Track>{};

  String? _light;
  int _lightCount = 0;
  String? _toldLight;
  DateTime _toldLightAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// Records one frame. [seen] holds the closest obstacle for each label;
  /// [light] is the colour of the clearest traffic light, or null.
  void update(Iterable<Obstacle> seen, DateTime now, {String? light}) {
    _tracks.removeWhere((_, t) => now.difference(t.at) > _hold);
    for (final o in seen) {
      final t = _tracks[o.label];
      if (t == null) {
        _tracks[o.label] = _Track(o, now);
      } else {
        t.add(o, now);
      }
    }
    _lightCount = light != null && light == _light ? _lightCount + 1 : 1;
    _light = light;
    if (light == null) _toldLight = null;
  }

  /// Obstacles confirmed by at least two frames, closest first.
  List<Obstacle> get confirmed => _sorted(_tracks.values);

  /// An obstacle is very close and has not been announced yet.
  bool get hasUrgent => _untold.any((t) => t.stable!.distance == 'very_close');

  /// The same, for very close or close.
  bool get hasNear => _untold.any((t) =>
      distanceRankIndex(t.stable!.distance) <= distanceRankIndex('close'));

  Iterable<_Track> get _untold => _tracks.values.where((t) => t.isUntold);

  /// The next obstacles to announce: the closest group at one distance and side,
  /// or everything when there are too many to list. Empty when there is nothing new.
  List<Obstacle> next() {
    final all = _sorted(_untold);
    if (all.isEmpty) return all;
    final group = all.length > kManyObstaclesThreshold
        ? all
        : [
            for (final o in all)
              if (o.distance == all.first.distance &&
                  o.position == all.first.position)
                o
          ];
    for (final o in group) {
      _tracks[o.label]!.told = o;
    }
    return group;
  }

  /// A light colour to announce once several frames in a row agree, else null.
  String? nextLight(DateTime now) {
    if (_light == null || _lightCount < _lightFrames) return null;
    if (_light == _toldLight && now.difference(_toldLightAt) < _lightReminder) {
      return null;
    }
    _toldLight = _light;
    _toldLightAt = now;
    return _light;
  }

  void clear() {
    _tracks.clear();
    _light = _toldLight = null;
    _lightCount = 0;
  }

  static List<Obstacle> _sorted(Iterable<_Track> tracks) =>
      tracks.map((t) => t.stable).whereType<Obstacle>().toList()
        ..sort((a, b) =>
            distanceRankIndex(a.distance) - distanceRankIndex(b.distance));
}

class _Track {
  Obstacle _last;
  DateTime at;
  Obstacle? stable;
  Obstacle? told;

  _Track(this._last, this.at);

  void add(Obstacle o, DateTime now) {
    // Two readings must agree that it is at least this close.
    final farther =
        distanceRankIndex(o.distance) > distanceRankIndex(_last.distance)
            ? o
            : _last;
    stable = (
      label: o.label,
      distance: farther.distance,
      position: o.position == _last.position
          ? o.position
          : stable?.position ?? o.position,
    );
    // Clearly moved away: announce it again if it comes back.
    final t = told;
    if (t != null &&
        distanceRankIndex(stable!.distance) >=
            distanceRankIndex(t.distance) + 2) {
      told = stable;
    }
    _last = o;
    at = now;
  }

  bool get isUntold {
    final s = stable, t = told;
    if (s == null) return false;
    if (t == null) return true;
    final rank = distanceRankIndex(s.distance);
    return rank < distanceRankIndex(t.distance) ||
        (rank <= distanceRankIndex('close') && s.position != t.position);
  }
}
