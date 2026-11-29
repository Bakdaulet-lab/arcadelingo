import 'package:arcadelingo/domain/ports/familiar_material_store.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FamiliarMaterialPrefsStore implements FamiliarMaterialStore {
  factory FamiliarMaterialPrefsStore(
    SharedPreferences prefs, {
    required String courseId,
  }) => (_stores[prefs] ??= {}).putIfAbsent(
    courseId,
    () => FamiliarMaterialPrefsStore._(prefs, courseId),
  );
  FamiliarMaterialPrefsStore._(this._prefs, String courseId)
    : _prefix = 'familiar_material:${Uri.encodeComponent(courseId)}:';

  static final _stores = Expando<Map<String, FamiliarMaterialPrefsStore>>();
  final SharedPreferences _prefs;
  final String _prefix;
  Future<void> _writes = Future.value();
  ({String key, List<String>? previous})? _pending;

  String _wordsKey(CefrLevel level) => '$_prefix${level.name}:words';
  String _pairKey(CefrLevel level) => '$_prefix${level.name}:pair';

  List<String>? _read(String key) {
    final pending = _pending;
    return pending?.key == key ? pending!.previous : _prefs.getStringList(key);
  }

  @override
  Set<String> load(CefrLevel level) =>
      Set.unmodifiable(_read(_wordsKey(level)) ?? const <String>[]);

  @override
  FamiliarPair? pendingPair(CefrLevel level) => switch (_read(
    _pairKey(level),
  )) {
    [final target, final picked] => (target: target, picked: picked),
    _ => null,
  };

  @override
  Future<bool> introduce(CefrLevel level, Iterable<String> ids) {
    final added = ids.toSet();
    return _enqueue(() async {
      final known = load(level);
      if (known.containsAll(added)) return true;
      return _persist(_wordsKey(level), [...known, ...added.difference(known)]);
    });
  }

  @override
  Future<bool> savePendingPair(CefrLevel level, FamiliarPair? pair) =>
      _enqueue(() async {
        if (pendingPair(level) == pair) return true;
        return _persist(
          _pairKey(level),
          pair == null ? null : [pair.target, pair.picked],
        );
      });

  @override
  Future<bool> reset() => _enqueue(() async {
    for (final key in _prefs.getKeys().where(
      (key) => key.startsWith(_prefix),
    )) {
      if (!await _persist(key, null)) return false;
    }
    return true;
  });

  Future<bool> _enqueue(Future<bool> Function() operation) {
    final next = _writes.then((_) => operation());
    _writes = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  Future<bool> _write(String key, List<String>? values) =>
      values == null ? _prefs.remove(key) : _prefs.setStringList(key, values);

  Future<bool> _persist(String key, List<String>? values) async {
    final previous = _prefs.getStringList(key);
    _pending = (key: key, previous: previous);
    try {
      if (await _write(key, values)) return true;
    } on Exception {
      // Native preferences may reject a write by exception or by returning false.
    } finally {
      _pending = null;
    }
    // SharedPreferences optimistically changes its cache before native I/O.
    // Restore just this key without rolling back a different course's save.
    try {
      await _write(key, previous);
    } on Exception {
      // The local cache is restored before the platform call.
    }
    return false;
  }
}
