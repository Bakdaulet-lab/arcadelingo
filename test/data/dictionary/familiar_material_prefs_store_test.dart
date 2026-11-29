import 'package:arcadelingo/data/dictionary/familiar_material_prefs_store.dart';
import 'package:arcadelingo/domain/review/review_contract.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'introduction, phrase IDs and pending pairs survive course switches and restart',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final english = FamiliarMaterialPrefsStore(prefs, courseId: 'ru-en');
      final spanish = FamiliarMaterialPrefsStore(prefs, courseId: 'ru-es');
      const a1 = CefrLevel.a1;
      const b1 = CefrLevel.b1;
      expect(
        await Future.wait([
          english.introduce(a1, ['key']),
          english.introduce(a1, ['cup', 'key']),
          english.introduce(b1, ['phrase:kitchen:17']),
          spanish.introduce(a1, ['llave']),
        ]),
        everyElement(true),
      );
      const pair = (target: 'key', picked: 'cup');
      expect(await english.savePendingPair(a1, pair), isTrue);
      expect(
        await spanish.savePendingPair(b1, (target: 'sol', picked: 'sal')),
        isTrue,
      );
      await prefs.reload();
      final restored = FamiliarMaterialPrefsStore(prefs, courseId: 'ru-en');
      expect(restored.load(a1), {'key', 'cup'});
      expect(restored.load(b1), {'phrase:kitchen:17'});
      expect(restored.pendingPair(a1), pair);
      expect(restored.pendingPair(b1), isNull);
      expect(spanish.pendingPair(a1), isNull);
      expect(await restored.savePendingPair(a1, null), isTrue);
      expect(restored.pendingPair(a1), isNull);
      expect(restored.load(a1), {'key', 'cup'});
      expect(await restored.savePendingPair(a1, pair), isTrue);
      expect(await restored.reset(), isTrue);
      expect(restored.load(a1), isEmpty);
      expect(restored.load(b1), isEmpty);
      expect(restored.pendingPair(a1), isNull);
      expect(spanish.load(a1), {'llave'});
      expect(spanish.pendingPair(b1), (target: 'sol', picked: 'sal'));
    },
  );
}
