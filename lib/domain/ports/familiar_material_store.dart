import '../review/review_contract.dart';

typedef FamiliarPair = ({String target, String picked});

/// One course's introductions. Viewing a lesson leaves SRS and streaks alone.
abstract interface class FamiliarMaterialStore {
  Set<String> load(CefrLevel level);
  Future<bool> introduce(CefrLevel level, Iterable<String> ids);
  FamiliarPair? pendingPair(CefrLevel level);
  Future<bool> savePendingPair(CefrLevel level, FamiliarPair? pair);
  Future<bool> reset();
}

class MemoryFamiliarMaterialStore implements FamiliarMaterialStore {
  final _known = <CefrLevel, Set<String>>{};
  final _pairs = <CefrLevel, FamiliarPair>{};

  @override
  Set<String> load(CefrLevel level) => Set.unmodifiable(_known[level] ?? {});

  @override
  Future<bool> introduce(CefrLevel level, Iterable<String> ids) async {
    (_known[level] ??= {}).addAll(ids);
    return true;
  }

  @override
  FamiliarPair? pendingPair(CefrLevel level) => _pairs[level];

  @override
  Future<bool> savePendingPair(CefrLevel level, FamiliarPair? pair) async {
    if (pair == null) {
      _pairs.remove(level);
    } else {
      _pairs[level] = pair;
    }
    return true;
  }

  @override
  Future<bool> reset() async {
    _known.clear();
    _pairs.clear();
    return true;
  }
}
