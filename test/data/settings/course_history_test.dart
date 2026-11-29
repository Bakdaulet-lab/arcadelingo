import 'dart:convert';

import 'package:arcadelingo/data/settings/settings_codec.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/settings/app_settings.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/result.dart';

const legacy = {
  'version': 2,
  'hour': 7,
  'minute': 30,
  'enabled': true,
  'soundOn': false,
  'interfaceLanguage': 'kk',
  'theme': 'light',
  'courseId': 'kk-ru',
};

void main() {
  test(
    'legacy settings retain the current course without inventing a level',
    () {
      final settings = ok(decodeSettings(jsonEncode(legacy)));
      expect(settings.recentCourseIds, ['kk-ru']);
      expect(settings.courseLevels, isEmpty);
      expect(settings.interfaceLanguage, InterfaceLanguage.kazakh);
      expect(settings.at, const ReminderTime(7, 30));
      expect(settings.theme, AppTheme.light);
      expect(settings.soundOn, isFalse);
    },
  );

  test(
    'last three unique directions and all last levels survive a restart',
    () {
      final history = ok(decodeSettings(jsonEncode(legacy)))
          .selectCourseLevel('kk-ru', CefrLevel.b1)
          .selectCourseLevel('ru-es', CefrLevel.a2)
          .selectCourseLevel('en-es', CefrLevel.b2)
          .selectCourseLevel('ru-tr', CefrLevel.c1)
          .selectCourseLevel('ru-es', CefrLevel.b1)
          .copyWith(soundOn: true);
      final loaded = ok(decodeSettings(encodeSettings(history)));
      expect(loaded, history);
      expect(loaded.hashCode, history.hashCode);
      expect(loaded.courseId, 'ru-es');
      expect(loaded.recentCourseIds, ['ru-es', 'ru-tr', 'en-es']);
      expect(loaded.courseLevels, {
        'kk-ru': CefrLevel.b1,
        'ru-es': CefrLevel.b1,
        'en-es': CefrLevel.b2,
        'ru-tr': CefrLevel.c1,
      });
      expect(loaded.selectCourseLevel('ru-es', CefrLevel.c2), isNot(loaded));
      expect(loaded.courseLevels['ru-es'], CefrLevel.b1);
      expect(() => loaded.recentCourseIds.clear(), throwsUnsupportedError);
      expect(() => loaded.courseLevels.clear(), throwsUnsupportedError);
      expect(loaded.copyWith(courseId: 'kk-ru').recentCourseIds, [
        'kk-ru',
        'ru-es',
        'ru-tr',
      ]);
    },
  );

  test('broken optional history entries do not discard preferences', () {
    final restored = ok(
      decodeSettings(
        jsonEncode({
          ...legacy,
          'recentCourseIds': [
            null,
            8,
            '',
            ' ',
            'ru-es',
            'ru-es',
            'kk-ru',
            'en-es',
            'ru-tr',
          ],
          'courseLevels': {
            'ru-es': 'b2',
            '': 'a1',
            'en-es': 'future',
            'ru-tr': false,
          },
        }),
      ),
    );
    expect(restored.recentCourseIds, ['kk-ru', 'ru-es', 'en-es']);
    expect(restored.courseLevels, {'ru-es': CefrLevel.b2});
    final wrongTypes = ok(
      decodeSettings(
        jsonEncode({
          ...legacy,
          'recentCourseIds': <String, Object?>{},
          'courseLevels': <Object?>[],
        }),
      ),
    );
    expect(wrongTypes, ok(decodeSettings(jsonEncode(legacy))));
  });
}
