import 'package:arcadelingo/data/speech/device_word_speech.dart';
import 'package:arcadelingo/domain/ports/word_speech.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, String> _voice(String name, String locale, {bool online = false}) =>
    {'name': name, 'locale': locale, 'network_required': online ? '1' : '0'};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('flutter_tts');

  test(
    'checks alternate Android engines and tries another offline voice when rejected',
    () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      var currentEngine = 'system';
      final switches = <String>[];
      final selected = <String>[];
      final spoken = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'getDefaultEngine':
            return 'system';
          case 'getEngines':
            return ['system', 'other'];
          case 'setEngine':
            currentEngine = call.arguments as String;
            switches.add(currentEngine);
            return 1;
          case 'getVoices':
            return currentEngine == 'system'
                ? [
                  _voice('English', 'en-US'),
                  _voice('Online Kazakh', 'kk-KZ', online: true),
                ]
                : [
                  _voice('Broken Kazakh', 'kk-KZ'),
                  _voice('Offline Kazakh', 'kaz_KZ'),
                  _voice('Cantonese', 'zh-HK'),
                  _voice('Mandarin', 'cmn-Hans-CN'),
                ];
          case 'setVoice':
            final name = (call.arguments as Map)['name'] as String;
            selected.add(name);
            return name == 'Broken Kazakh' ? 0 : 1;
          case 'speak':
            spoken.add((call.arguments as Map)['text'] as String);
            return 1;
          default:
            return 1;
        }
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final speech = DeviceWordSpeech(platform: TargetPlatform.android);
      expect(
        await speech.forLanguage('kk').speak('алма'),
        SpeechResult.completed,
      );
      expect(
        await speech.forLanguage('zh').speak('苹果'),
        SpeechResult.completed,
      );
      expect(await speech.speak('apple'), SpeechResult.completed);
      expect(switches, ['other', 'system']);
      expect(selected, [
        'Broken Kazakh',
        'Offline Kazakh',
        'Mandarin',
        'English',
      ]);
      expect(spoken, ['алма', '苹果', 'apple']);
    },
  );
}
