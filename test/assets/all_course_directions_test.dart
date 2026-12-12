import 'package:arcadelingo/data/words/course_seed_catalogue.dart';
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

  test('all eleven languages can be the source of 500-card levels', () async {
    final courses = StudyCourse.allCourses;
    const languages = {
      'en',
      'ru',
      'es',
      'kk',
      'de',
      'fr',
      'zh',
      'ar',
      'ko',
      'ja',
      'tr',
    };
    expect(courses.map((course) => course.id).toSet(), {
      for (final source in languages)
        for (final target in languages)
          if (source != target) '$source-$target',
    });
    final catalogue = CourseSeedCatalogue();
    for (final course in courses) {
      final result = await catalogue.load(course);
      expect(
        result,
        isA<Ok<List<ReviewItem>>>(),
        reason: '${course.id}: $result',
      );
      final deck = (result as Ok<List<ReviewItem>>).value;
      expect(deck.map((item) => item.word.id).toSet(), hasLength(deck.length));
      final levels = StudyCourse.levelsFor(course);
      expect(deck.map((item) => item.word.level).toSet(), levels.toSet());
      expect(
        levels.contains(CefrLevel.c2),
        ['ru-en', 'tr-en'].contains(course.id),
      );
      for (final level in levels) {
        final words = deck.where((item) => item.word.level == level).toList();
        expect(
          words.length,
          greaterThanOrEqualTo(500),
          reason: '${course.id}/${level.name}',
        );
        final choices = words.map((item) => item.word.translation).toSet();
        for (final item in words.where(
          (item) => item.word.id.startsWith('world_'),
        )) {
          expect(item.word.translation.trim(), isNotEmpty);
          expect(item.distractors.toSet(), hasLength(3), reason: item.word.id);
          expect(choices.containsAll(item.distractors), isTrue);
          final options = translationMeanings(item.word.translation);
          for (final wrong in item.distractors) {
            expect(translationMeanings(wrong).intersection(options), isEmpty);
          }
          if (['ja', 'zh'].contains(course.studyLanguage)) {
            expect(item.word.reading, isNotEmpty);
          }
        }
        expect(
          candyOrdersFor(course: course, level: level, seed: 42),
          hasLength(3),
        );
      }
      expect(
        kitchenOrdersFor(course: course, level: CefrLevel.a1, seed: 3),
        isNotEmpty,
      );
    }
  });

  test(
    'an expanded deck keeps old card identities, levels and translations',
    () async {
      const course = StudyCourse.germanFromRussian;
      final original =
          (await loadGermanSeed(course) as Ok<List<ReviewItem>>).value;
      final expanded =
          (await CourseSeedCatalogue().load(course) as Ok<List<ReviewItem>>)
              .value;
      final byId = {for (final item in expanded) item.word.id: item};
      for (final item in original) {
        final word = item.word;
        final kept = byId[word.id]!.word;
        expect(
          (kept.text, kept.level, kept.translation, kept.article),
          (word.text, word.level, word.translation, word.article),
        );
      }
      expect(expanded.map((item) => item.word.level).toSet(), hasLength(5));
    },
  );
}
