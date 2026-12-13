import 'package:arcadelingo/data/words/words_seed_loader.dart';
import 'package:arcadelingo/domain/candy_delivery/candy_orders.dart';
import 'package:arcadelingo/domain/core/result.dart';
import 'package:arcadelingo/domain/kitchen/kitchen_shift.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:arcadelingo/domain/review/word_labels.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Turkish courses have 500 distinct cards per available level', () async {
    final courses = StudyCourse.turkishSourceCourses;
    expect(
      courses.map((course) => course.id),
      unorderedEquals([
        'tr-en',
        'tr-ru',
        'tr-es',
        'tr-kk',
        'tr-de',
        'tr-fr',
        'tr-zh',
        'tr-ar',
        'tr-ko',
        'tr-ja',
      ]),
    );
    const apple = {
      'en': 'apple',
      'ru': 'яблоко',
      'es': 'manzana',
      'kk': 'алма',
      'de': 'Apfel',
      'fr': 'pomme',
      'zh': '苹果',
      'ar': 'تفاحة',
      'ko': '사과',
      'ja': 'りんご',
    };
    for (final course in courses) {
      expect(course.translationLanguage, 'tr');
      final result = await loadTurkishSourceSeed(course);
      expect(result, isA<Ok<List<ReviewItem>>>(), reason: course.id);
      final deck = (result as Ok<List<ReviewItem>>).value;
      final levels = [
        for (final level in CefrLevel.values)
          if (course.studyLanguage == 'en' || level != CefrLevel.c2) level,
      ];
      expect(deck, hasLength(500 * levels.length), reason: course.id);
      expect(deck.map((item) => item.word.id).toSet(), hasLength(deck.length));
      expect(
        deck.map((item) => normalizedCourseSpelling(item.word.text)).toSet(),
        hasLength(deck.length),
      );
      final card = deck.singleWhere(
        (item) => item.word.id == '${course.studyLanguage}_tr_a1_apple',
      );
      expect(card.word.text, apple[course.studyLanguage]);
      expect(card.word.translation, 'elma');
      expect(
        deck.where(
          (item) => item.word.id.startsWith('${course.studyLanguage}_tr_a1_'),
        ),
        hasLength(80),
      );
      for (final level in levels) {
        final items = deck.where((item) => item.word.level == level);
        final translations = {for (final item in items) item.word.translation};
        expect(items, hasLength(500), reason: '${course.id}/${level.name}');
        expect(translations, hasLength(500));
        for (final item in items) {
          expect(item.distractors.toSet(), hasLength(3), reason: item.word.id);
          expect(translations.containsAll(item.distractors), isTrue);
          for (final distractor in item.distractors) {
            expect(
              translationMeanings(
                distractor,
              ).intersection(translationMeanings(item.word.translation)),
              isEmpty,
              reason: item.word.id,
            );
          }
          if (['ja', 'zh'].contains(course.studyLanguage)) {
            expect(item.word.reading, isNotEmpty);
          }
          if (['de', 'fr'].contains(course.studyLanguage) &&
              item.word.partOfSpeech == 'noun') {
            expect(item.word.article, isNotEmpty);
          }
        }
        final candy = candyOrdersFor(course: course, level: level, seed: 1);
        expect(candy, hasLength(3));
        expect(candy.map((order) => order.courseId).toSet(), {course.id});
        expect(
          candy.every((order) => order.translation != order.phrase),
          isTrue,
        );
      }
      expect(
        kitchenOrdersFor(course: course, level: CefrLevel.a1, seed: 1),
        isNotEmpty,
      );
      expect(
        candyAvailableFor(course, CefrLevel.c2),
        course.studyLanguage == 'en',
      );
    }
  });
}
