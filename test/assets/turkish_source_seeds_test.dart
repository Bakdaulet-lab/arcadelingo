import 'package:arcadelingo/data/words/words_seed_loader.dart';
import 'package:arcadelingo/domain/candy_delivery/candy_orders.dart';
import 'package:arcadelingo/domain/core/result.dart';
import 'package:arcadelingo/domain/kitchen/kitchen_shift.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:arcadelingo/domain/review/study_course.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Turkish is a source for ten offline beginner courses', () async {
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
      expect(deck, hasLength(greaterThanOrEqualTo(72)));
      final translations = {for (final item in deck) item.word.translation};
      expect(translations, hasLength(deck.length));
      expect(deck.map((item) => item.word.id).toSet(), hasLength(deck.length));
      expect(
        deck.map((item) => item.word.text).toSet(),
        hasLength(deck.length),
      );
      final card = deck.singleWhere((item) => item.word.translation == 'elma');
      expect(card.word.text, apple[course.studyLanguage]);
      for (final item in deck) {
        expect(item.word.level, CefrLevel.a1);
        expect(item.word.translation, isNotEmpty);
        expect(item.distractors.toSet(), hasLength(3), reason: item.word.id);
        expect(translations.containsAll(item.distractors), isTrue);
        expect(item.distractors, isNot(contains(item.word.translation)));
        if (['ja', 'zh'].contains(course.studyLanguage)) {
          expect(item.word.reading, isNotEmpty);
        }
        if (['de', 'fr'].contains(course.studyLanguage) &&
            item.word.partOfSpeech == 'noun') {
          expect(item.word.article, isNotEmpty);
        }
      }
      expect(
        kitchenOrdersFor(course: course, level: CefrLevel.a1, seed: 1),
        isNotEmpty,
      );
      final candy = candyOrdersFor(
        course: course,
        level: CefrLevel.a1,
        seed: 1,
      );
      expect(candy, hasLength(3));
      expect(candy.map((order) => order.courseId).toSet(), {course.id});
      expect(candy.every((order) => order.translation != order.phrase), isTrue);
      expect(candyAvailableFor(course, CefrLevel.a2), isFalse);
    }
  });
}
