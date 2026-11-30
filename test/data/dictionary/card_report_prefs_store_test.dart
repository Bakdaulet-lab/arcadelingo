import 'dart:async';

import 'package:arcadelingo/data/dictionary/card_report_prefs_store.dart';
import 'package:arcadelingo/domain/ports/card_report_store.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

CardReport example({
  String course = 'ru-en',
  CefrLevel level = CefrLevel.a1,
  String game = 'space_word',
  String? picked = 'lamp',
  List<String> choices = const ['light', 'lamp', 'star'],
  String? suggestion,
  int minute = 0,
}) => CardReport(
  courseId: course,
  level: level,
  gameId: game,
  wordId: 'light',
  wordText: 'light',
  translation: 'свет',
  choices: choices,
  selectedAnswer: picked,
  suggestedMeaning: suggestion,
  createdAt: DateTime.utc(2026, 11, 30, 13, minute),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'restart restores the exact immutable snapshot, isolated by course and level',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final en = CardReportPrefsStore(prefs, courseId: 'ru-en');
      final es = CardReportPrefsStore(prefs, courseId: 'ru-es');
      final labels = ['light', 'Lámpara', 'étoile'];
      final first = example(
        choices: labels,
        suggestion: '  лёгкий  ',
        picked: null,
      );
      labels.clear();
      expect(first.choices, ['light', 'Lámpara', 'étoile']);
      expect(() => first.choices.clear(), throwsUnsupportedError);
      expect(await en.save(first), isTrue);
      expect(await en.save(example(level: CefrLevel.b2)), isTrue);
      expect(await es.save(example(course: 'ru-es')), isTrue);
      expect(await es.save(first), isFalse);
      await prefs.reload();
      final restored =
          CardReportPrefsStore(
            prefs,
            courseId: 'ru-en',
          ).load(CefrLevel.a1).single;
      expect(restored.sameQuestion(first), isTrue);
      expect(restored.choices, ['light', 'Lámpara', 'étoile']);
      expect(restored.selectedAnswer, isNull);
      expect(restored.suggestedMeaning, 'лёгкий');
      expect(restored.createdAt, first.createdAt);
      expect(en.load(CefrLevel.b2).single.level, CefrLevel.b2);
      expect(es.load(CefrLevel.a1).single.courseId, 'ru-es');
      expect(es.load(CefrLevel.b2), isEmpty);
    },
  );

  test(
    'simultaneous retries deduplicate the same snapshot and keep different evidence',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = CardReportPrefsStore(prefs, courseId: 'ru-en');
      final anotherHandle = CardReportPrefsStore(prefs, courseId: 'ru-en');
      final original = example();
      final candidate = original.withSuggestion('лёгкий');
      expect(
        await Future.wait([
          store.save(original),
          anotherHandle.save(candidate),
          store.save(example(suggestion: 'лёгкий', minute: 4)),
          store.save(example(suggestion: 'светлый', minute: 3)),
          store.save(example(picked: 'star', minute: 2)),
          store.save(
            example(choices: ['light', 'beam'], picked: 'beam', minute: 5),
          ),
        ]),
        everyElement(isTrue),
      );
      final entries = store.load(CefrLevel.a1);
      expect(entries, hasLength(4));
      expect(entries.map((e) => e.createdAt.minute), [5, 3, 2, 0]);
      expect(
        entries
            .where((e) => e.sameQuestion(candidate))
            .map((e) => e.suggestedMeaning),
        ['светлый', 'лёгкий'],
      );
      expect(await store.save(original), isTrue);
      expect(store.load(CefrLevel.a1), hasLength(4));
    },
  );

  test(
    'rejected write is invisible and retry preserves the earlier report',
    () async {
      final prefs = _DelayedPrefs();
      final store = CardReportPrefsStore(prefs, courseId: 'ru-en');
      final first = example();
      await store.save(first);
      final delayed = prefs.delay();
      final write = store.save(first.withSuggestion('лёгкий'));
      await delayed.started.future;
      expect(store.load(CefrLevel.a1).single.suggestedMeaning, isNull);
      delayed.result.complete(false);
      expect(await write, isFalse);
      expect(store.load(CefrLevel.a1).single.suggestedMeaning, isNull);
      expect(await store.save(first.withSuggestion('лёгкий')), isTrue);
      expect(store.load(CefrLevel.a1).single.suggestedMeaning, 'лёгкий');
    },
  );
}

typedef _Write = ({Completer<void> started, Completer<bool> result});

class _DelayedPrefs extends Fake implements SharedPreferences {
  final cache = <String, List<String>>{};
  _Write? pending;
  _Write delay() => pending = (started: Completer(), result: Completer());

  @override
  Set<String> getKeys() => cache.keys.toSet();
  @override
  bool containsKey(String key) => cache.containsKey(key);
  @override
  Object? get(String key) => cache[key];
  @override
  Future<bool> setStringList(String key, List<String> value) async {
    cache[key] = value.toList();
    final delayed = pending;
    pending = null;
    if (delayed == null) return true;
    delayed.started.complete();
    return delayed.result.future;
  }

  @override
  Future<bool> remove(String key) async {
    cache.remove(key);
    return true;
  }
}
