import 'dart:convert';

import 'package:arcadelingo/domain/ports/card_report_store.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CardReportPrefsStore implements CardReportStore {
  factory CardReportPrefsStore(
    SharedPreferences prefs, {
    required String courseId,
  }) => (_stores[prefs] ??= {}).putIfAbsent(
    courseId,
    () => CardReportPrefsStore._(prefs, courseId),
  );

  CardReportPrefsStore._(this._prefs, this._courseId);

  static final _stores = Expando<Map<String, CardReportPrefsStore>>();
  final SharedPreferences _prefs;
  final String _courseId;
  Future<void>? _writes;
  ({String key, List<String>? previous})? _pending;

  String _key(CefrLevel level) =>
      'card_reports.v1:${Uri.encodeComponent(_courseId)}:${level.name}';

  List<String>? _rows(Object? value) {
    if (value == null) return const [];
    if (value is! List<Object?> || value.any((field) => field is! String)) {
      return null;
    }
    return value.cast<String>();
  }

  @override
  List<CardReport> load(CefrLevel level) {
    final key = _key(level);
    final pending = _pending;
    final value = pending?.key == key ? pending!.previous : _prefs.get(key);
    final reports = [
      for (final row in _rows(value) ?? const <String>[])
        if (_decode(row, level) case final record?) record,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(reports);
  }

  @override
  Future<bool> save(CardReport report) {
    if (report.courseId != _courseId) return Future.value(false);
    final result = (_writes ?? Future<void>.value()).then((_) => _save(report));
    _writes = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<bool> _save(CardReport report) async {
    final key = _key(report.level);
    final previous = _prefs.get(key);
    final rows = _rows(previous);
    if (rows == null) return false;
    final updated = [...rows];
    int? blankIndex;
    for (final (index, row) in rows.indexed) {
      final existing = _decode(row, report.level);
      if (existing == null || !existing.sameQuestion(report)) continue;
      if (report.suggestedMeaning == null ||
          report.suggestedMeaning == existing.suggestedMeaning) {
        return true;
      }
      if (existing.suggestedMeaning == null) blankIndex = index;
    }
    if (blankIndex == null) {
      updated.add(_encode(report));
    } else {
      updated[blankIndex] = _encode(report);
    }
    _pending = (key: key, previous: previous == null ? null : rows);
    try {
      try {
        if (await _prefs.setStringList(key, updated)) return true;
      } on Exception {
        // The platform may reject a write by throwing or by returning false.
      }
      // SharedPreferences updates the cache before it gets a native reply.
      // Roll back only this scope, keeping other courses' writes intact.
      try {
        if (previous == null) {
          await _prefs.remove(key);
        } else {
          await _prefs.setStringList(key, rows);
        }
      } on Exception {
        // The original cache value is already restored before this platform call.
      }
      return false;
    } finally {
      _pending = null;
    }
  }

  String _encode(CardReport report) => jsonEncode({
    'wordId': report.wordId,
    'word': report.wordText,
    'translation': report.translation,
    'course': report.courseId,
    'level': report.level.name,
    'game': report.gameId,
    'choices': report.choices,
    'selected': report.selectedAnswer,
    'suggestion': report.suggestedMeaning,
    'at': report.createdAt.toUtc().toIso8601String(),
  });

  CardReport? _decode(String row, CefrLevel level) {
    try {
      final Object? value = jsonDecode(row);
      if (value case {
        'course': final String course,
        'level': final String storedLevel,
        'wordId': final String id,
        'word': final String text,
        'translation': final String translation,
        'game': final String game,
        'choices': final List<Object?> choices,
        'selected': final String? selected,
        'suggestion': final String? suggestion,
        'at': final String time,
      }) {
        final createdAt = DateTime.tryParse(time);
        if (course == _courseId &&
            level.name == storedLevel &&
            createdAt != null &&
            choices.every((label) => label is String)) {
          return CardReport(
            courseId: course,
            level: level,
            wordId: id,
            wordText: text,
            translation: translation,
            gameId: game,
            choices: choices.cast<String>(),
            selectedAnswer: selected,
            suggestedMeaning: suggestion,
            createdAt: createdAt,
          );
        }
      }
    } on FormatException {
      // Unknown or unreadable entries stay in storage when adding a report.
    }
    return null;
  }
}
