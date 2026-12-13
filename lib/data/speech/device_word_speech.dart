import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../domain/ports/word_speech.dart';

/// One speech adapter per application: FlutterTts owns a shared native channel.
/// Selects installed voices for the requested language; Android network voices are never used.
class DeviceWordSpeech implements WordSpeech {
  DeviceWordSpeech({TargetPlatform? platform})
    : _platform = platform ?? defaultTargetPlatform;

  final TargetPlatform _platform;
  FlutterTts? _tts;
  _Request? _active;
  _Request? _speaking;
  Future<void> _commands = Future.value();
  String? _voiceLanguage;
  String? _androidEngine;
  int _pendingAndroidStops = 0;
  final _sinceAndroidStop = Stopwatch();

  // A broken plugin must not leave navigation or the pronunciation button stuck.
  static const _commandTimeout = Duration(seconds: 3);
  static const _utteranceTimeout = Duration(seconds: 25);

  // Browser voice metadata in this plugin does not identify remote voices.
  bool get _supported =>
      !kIsWeb &&
      _platform != TargetPlatform.linux &&
      _platform != TargetPlatform.fuchsia;

  /// Binds a course to this engine without creating another native channel.
  WordSpeech forLanguage(
    String language, {
    Map<String, String> readings = const {},
  }) => _CourseSpeech(this, language, readings);

  @override
  Future<SpeechResult> speak(String text) => _speak(text, 'en');

  Future<SpeechResult> _speak(String text, String language) {
    _active?.finish(SpeechResult.cancelled);
    final request = _Request(text.trim(), language);
    _active = request;
    if (!_supported || request.text.isEmpty) {
      request.finish(SpeechResult.unavailable);
    } else {
      _enqueue(() => _start(request));
    }
    return request.result.future;
  }

  bool _current(_Request request) =>
      identical(_active, request) && !request.result.isCompleted;

  @override
  Future<void> stop() {
    _active?.finish(SpeechResult.cancelled);
    _active = null;
    return _enqueue(_stopEngine);
  }

  Future<void> _enqueue(Future<void> Function() command) {
    _commands = _commands.then((_) => command());
    return _commands;
  }

  Future<void> _start(_Request request) async {
    if (!_current(request)) return;
    try {
      final tts = _tts ??= _createEngine();
      await _stopEngine();
      if (!_current(request)) return;
      if (_voiceLanguage != request.language) {
        _voiceLanguage = null;
        final selected = await _selectVoice(tts, request);
        if (!_current(request)) return;
        if (!selected) {
          request.finish(SpeechResult.unavailable);
          return;
        }
        final completion = await tts
            .awaitSpeakCompletion(true)
            .timeout(_commandTimeout);
        if (!_current(request)) return;
        if (completion != 1) {
          request.finish(SpeechResult.unavailable);
          return;
        }
        await tts.setSpeechRate(0.45).timeout(_commandTimeout);
        if (!_current(request)) return;
        _voiceLanguage = request.language;
      }
      // Keep setup/stop commands serial, but never hold the command queue while
      // waiting for speech: a subsequent stop must be able to interrupt it.
      request.timer = Timer(_utteranceTimeout, () {
        if (!_current(request)) return;
        request.finish(
          request.ambiguousCancel
              ? SpeechResult.cancelled
              : SpeechResult.failed,
        );
        _voiceLanguage = null;
        unawaited(_enqueue(_stopEngine));
      });
      _speaking = request;
      unawaited(_complete(request, tts.speak(request.text)));
    } on MissingPluginException {
      _voiceLanguage = null;
      request.finish(SpeechResult.unavailable);
    } catch (_) {
      _voiceLanguage = null;
      request.finish(SpeechResult.failed);
    }
  }

  FlutterTts _createEngine() {
    return FlutterTts()
      ..setErrorHandler((_) => _nativeResult(SpeechResult.failed))
      ..setCancelHandler(() => _nativeResult(SpeechResult.cancelled));
  }

  void _nativeResult(SpeechResult result) {
    final request = _speaking;
    // Android posts onStop without an utterance ID, independently of stop()'s
    // reply. It can arrive after the next speak was sent (even across courses).
    if (result == SpeechResult.cancelled && _pendingAndroidStops > 0) {
      _pendingAndroidStops--;
      if (request != null && _current(request)) request.ambiguousCancel = true;
      return;
    }
    _speaking = null;
    if (request == null || !_current(request)) return;
    request.finish(result);
    _pendingAndroidStops = 0;
    if (result == SpeechResult.failed) {
      _voiceLanguage = null;
      unawaited(_enqueue(_stopEngine));
    }
  }

  Future<void> _complete(_Request request, Future<dynamic> utterance) async {
    try {
      final result = await utterance;
      if (_current(request)) {
        _pendingAndroidStops = 0;
        final outcome = switch (result) {
          1 => SpeechResult.completed,
          0 when request.ambiguousCancel => SpeechResult.cancelled,
          _ => SpeechResult.failed,
        };
        if (outcome == SpeechResult.failed) _voiceLanguage = null;
        request.finish(outcome);
      }
    } on MissingPluginException {
      if (_current(request)) request.finish(SpeechResult.unavailable);
    } catch (_) {
      if (_current(request)) request.finish(SpeechResult.failed);
    } finally {
      if (identical(_speaking, request)) _speaking = null;
    }
  }

  Future<void> _stopEngine() async {
    // Old stops without a notification cannot accumulate across idle periods.
    if (_sinceAndroidStop.elapsed >= _commandTimeout) {
      _pendingAndroidStops = 0;
    }
    if (_platform == TargetPlatform.android && _speaking != null) {
      _pendingAndroidStops++;
      _sinceAndroidStop
        ..reset()
        ..start();
    }
    _speaking = null;
    final tts = _tts;
    if (tts == null) return;
    try {
      await tts.stop().timeout(_commandTimeout);
    } catch (_) {
      // Lifecycle cleanup remains safe when a device removes/disables its TTS.
      _voiceLanguage = null;
    }
  }

  Future<bool> _selectVoice(FlutterTts tts, _Request request) async {
    if (await _selectFromCurrentEngine(tts, request)) return true;
    if (_platform != TargetPlatform.android || !_current(request)) return false;

    final engines = await tts.getEngines.timeout(_commandTimeout);
    if (!_current(request) || engines is! List) return false;
    final defaultEngine = await tts.getDefaultEngine.timeout(_commandTimeout);
    if (defaultEngine is String) _androidEngine ??= defaultEngine;
    final candidates =
        engines.whereType<String>().toSet()..remove(_androidEngine);
    for (final engine in candidates) {
      if (!_current(request)) return false;
      _androidEngine = engine;
      try {
        // FlutterTts finishes this Future after initialization and returns no value.
        await tts.setEngine(engine).timeout(_commandTimeout);
        if (_current(request) && await _selectFromCurrentEngine(tts, request)) {
          return true;
        }
      } on PlatformException {
        // An optional engine can be disabled or unable to initialize.
      }
    }
    return false;
  }

  Future<bool> _selectFromCurrentEngine(
    FlutterTts tts,
    _Request request,
  ) async {
    final rawVoices = await tts.getVoices.timeout(_commandTimeout);
    for (final voice in _localVoices(rawVoices, request.language)) {
      if (!_current(request)) return false;
      if (await tts.setVoice(voice).timeout(_commandTimeout) == 1) return true;
    }
    return false;
  }

  List<Map<String, String>> _localVoices(Object? rawVoices, String language) {
    if (rawVoices is! List) return const [];
    final voices = <Map<String, String>>[];
    for (final raw in rawVoices) {
      if (raw is! Map) continue;
      final name = raw['name'];
      final locale = raw['locale'];
      if (name is! String || name.isEmpty || locale is! String) continue;
      final tag = _normalizeTag(locale);
      final subtags = tag.split('-');
      if (language == 'zh') {
        // Some native engines file Cantonese under zh-HK rather than yue.
        if (subtags.any(const {'hk', 'mo', 'yue'}.contains) ||
            !const {'zh', 'cmn'}.contains(subtags.first)) {
          continue;
        }
      } else if (subtags.first != language &&
          _languageAliases[subtags.first] != language) {
        continue;
      }
      if (_platform == TargetPlatform.android) {
        final network = raw['network_required'];
        if (network != false &&
            network != 'false' &&
            network != 0 &&
            network != '0') {
          continue;
        }
        if (raw['features'].toString().contains('notInstalled')) continue;
      }
      voices.add({'name': name, 'locale': locale});
    }
    voices.sort(
      (a, b) => _priority(a['locale']!).compareTo(_priority(b['locale']!)),
    );
    return voices;
  }

  static const _languageAliases = {
    'eng': 'en',
    'rus': 'ru',
    'spa': 'es',
    'kaz': 'kk',
    'deu': 'de',
    'ger': 'de',
    'fra': 'fr',
    'fre': 'fr',
    'ara': 'ar',
    'kor': 'ko',
    'jpn': 'ja',
    'tur': 'tr',
  };

  String _normalizeTag(String locale) =>
      locale.trim().toLowerCase().replaceAll('_', '-');

  int _priority(String locale) => switch (_normalizeTag(locale)) {
    'en-us' ||
    'es-es' ||
    'ru-ru' ||
    'kk-kz' ||
    'de-de' ||
    'fr-fr' ||
    'ko-kr' ||
    'ja-jp' ||
    'tr-tr' ||
    'ar-sa' ||
    'zh-cn' ||
    'zh-hans-cn' ||
    'cmn-hans-cn' ||
    'cmn-cn' => 0,
    'en-gb' ||
    'es-mx' ||
    'de-at' ||
    'de-ch' ||
    'fr-ca' ||
    'ar-eg' ||
    'zh-tw' ||
    'zh-hant-tw' => 1,
    _ => 2,
  };
}

class _CourseSpeech implements WordSpeech {
  const _CourseSpeech(this._engine, this._language, this._readings);

  final DeviceWordSpeech _engine;
  final String _language;
  final Map<String, String> _readings;

  @override
  Future<SpeechResult> speak(String text) =>
      _engine._speak(_readings[text] ?? text, _language);

  @override
  Future<void> stop() => _engine.stop();
}

class _Request {
  _Request(this.text, this.language);

  final String text;
  final String language;
  final result = Completer<SpeechResult>();
  Timer? timer;
  bool ambiguousCancel = false;

  void finish(SpeechResult value) {
    timer?.cancel();
    if (!result.isCompleted) result.complete(value);
  }
}
