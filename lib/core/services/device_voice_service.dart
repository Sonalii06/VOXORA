import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'interview_models.dart';
import 'voice_service.dart';

/// Thin seam over the recognition plugin so [DeviceVoiceService] is testable.
abstract interface class SpeechInput {
  Future<bool> initialize({
    required void Function() onEnd,
    required void Function(String code) onError,
  });

  Future<bool> get hasPermission;

  Future<void> listen(void Function(String words) onWords);

  Future<void> stop();

  Future<void> cancel();
}

/// Thin seam over the speech synthesis plugin.
abstract interface class SpeechOutput {
  /// Completes when speech finishes.
  Future<void> speak(String text);

  Future<void> stop();
}

/// [VoiceService] using the device's own speech recognition and synthesis.
///
/// Platform recognisers end a session after a short silence, so listening is
/// restarted until the candidate says they are done, and the text of each
/// segment is joined together.
class DeviceVoiceService implements VoiceService {
  DeviceVoiceService({SpeechInput? input, SpeechOutput? output})
    : _input = input ?? PluginSpeechInput(),
      _output = output ?? PluginSpeechOutput();

  static const Duration _restartDelay = Duration(milliseconds: 250);
  static const int _maxConsecutiveFailures = 4;

  /// Lets the recogniser deliver its last words after being stopped.
  static const Duration _finalWordsDelay = Duration(milliseconds: 500);

  final SpeechInput _input;
  final SpeechOutput _output;

  final StreamController<VoicePhase> _phases = StreamController.broadcast();
  final StreamController<String> _transcripts = StreamController.broadcast();
  final StreamController<VoiceProblem> _problems = StreamController.broadcast();

  bool _ready = false;
  bool _wantsToListen = false;
  bool _heardSinceRestart = false;
  int _failures = 0;
  String _committed = '';
  String _segment = '';
  Timer? _restartTimer;
  int _speechToken = 0;

  @override
  VoiceProblem? lastProblem;

  @override
  Stream<VoicePhase> get phaseStream => _phases.stream;

  @override
  Stream<String> get transcriptStream => _transcripts.stream;

  @override
  Stream<VoiceProblem> get problemStream => _problems.stream;

  String get _heard => [
    _committed,
    _segment,
  ].map((part) => part.trim()).where((part) => part.isNotEmpty).join(' ');

  @override
  Future<bool> checkAvailability() async {
    if (_ready) return true;
    try {
      _ready = await _input.initialize(onEnd: _onEnd, onError: _onError);
      lastProblem = _ready
          ? null
          : await _input.hasPermission
          ? VoiceProblem.unsupported
          : VoiceProblem.permissionDenied;
    } catch (error) {
      debugPrint('Speech recognition unavailable: $error');
      _ready = false;
      lastProblem = VoiceProblem.unsupported;
    }
    return _ready;
  }

  @override
  Future<void> startListening() async {
    await stopSpeaking();
    _committed = '';
    _segment = '';
    _failures = 0;
    if (!await checkAvailability()) {
      _problems.add(lastProblem ?? VoiceProblem.unsupported);
      return;
    }
    _wantsToListen = true;
    _phases.add(VoicePhase.listening);
    await _listen();
  }

  Future<void> _listen() async {
    if (!_wantsToListen) return;
    _heardSinceRestart = false;
    try {
      await _input.listen(_onWords);
    } catch (error) {
      debugPrint('Listening failed: $error');
      _onError('listen_failed');
      _onEnd();
    }
  }

  void _onWords(String words) {
    if (words.trim().isEmpty) return;
    _segment = words;
    _heardSinceRestart = true;
    _failures = 0;
    _transcripts.add(_heard);
  }

  void _commitSegment() {
    _committed = _heard;
    _segment = '';
  }

  void _onEnd() {
    if (!_wantsToListen) return;
    _commitSegment();
    _restartTimer?.cancel();
    _restartTimer = Timer(_restartDelay, () => unawaited(_listen()));
  }

  void _onError(String code) {
    if (!_wantsToListen) return;
    if (code.contains('permission') || code.contains('not-allowed')) {
      _ready = false;
      _giveUp(VoiceProblem.permissionDenied);
      return;
    }
    // Silence is normal while thinking, so it never counts as a failure.
    if (code.contains('no_match') ||
        code.contains('no-speech') ||
        code.contains('speech_timeout')) {
      return;
    }
    if (_heardSinceRestart) return;
    _failures++;
    if (_failures >= _maxConsecutiveFailures) {
      _giveUp(VoiceProblem.interrupted);
    }
  }

  void _giveUp(VoiceProblem problem) {
    _commitSegment();
    _wantsToListen = false;
    _restartTimer?.cancel();
    lastProblem = problem;
    _phases.add(VoicePhase.idle);
    _problems.add(problem);
  }

  @override
  Future<String> stopListening() async {
    final wasListening = _wantsToListen;
    _wantsToListen = false;
    _restartTimer?.cancel();
    if (wasListening) {
      _phases.add(VoicePhase.processing);
      await _input.stop();
      await Future<void>.delayed(_finalWordsDelay);
      _phases.add(VoicePhase.idle);
    }
    return _heard;
  }

  @override
  Future<void> speakPrompt(String text) async {
    await stopSpeaking();
    final token = ++_speechToken;
    _phases.add(VoicePhase.aiSpeaking);
    // Some engines never report completion, so allow a generous reading time
    // and then carry on rather than leaving the interview stuck.
    final words = text.split(RegExp(r'\s+')).length;
    try {
      await _output
          .speak(text)
          .timeout(Duration(milliseconds: 6000 + words * 700));
    } on TimeoutException {
      await _output.stop();
    } catch (error) {
      debugPrint('Speech output unavailable: $error');
    }
    if (token == _speechToken) _phases.add(VoicePhase.idle);
  }

  Future<void> stopSpeaking() async {
    _speechToken++;
    try {
      await _output.stop();
    } catch (error) {
      debugPrint('Could not stop speech: $error');
    }
  }

  @override
  Future<void> stop() async {
    _wantsToListen = false;
    _restartTimer?.cancel();
    _commitSegment();
    await stopSpeaking();
    if (_ready) await _input.cancel();
    if (!_phases.isClosed) _phases.add(VoicePhase.idle);
  }

  @override
  Future<void> dispose() async {
    await stop();
    await _phases.close();
    await _transcripts.close();
    await _problems.close();
  }
}

/// [SpeechInput] backed by the `speech_to_text` plugin.
class PluginSpeechInput implements SpeechInput {
  final SpeechToText _speech = SpeechToText();

  @override
  Future<bool> get hasPermission => _speech.hasPermission;

  @override
  Future<bool> initialize({
    required void Function() onEnd,
    required void Function(String code) onError,
  }) {
    return _speech.initialize(
      onStatus: (status) {
        if (status == SpeechToText.doneStatus) onEnd();
      },
      onError: (error) => onError(error.errorMsg),
    );
  }

  @override
  Future<void> listen(void Function(String words) onWords) async {
    await _speech.listen(
      onResult: (result) => onWords(result.recognizedWords),
      listenOptions: SpeechListenOptions(
        listenMode: ListenMode.dictation,
        pauseFor: const Duration(seconds: 6),
        listenFor: const Duration(minutes: 3),
      ),
    );
  }

  @override
  Future<void> stop() => _speech.stop();

  @override
  Future<void> cancel() => _speech.cancel();
}

/// [SpeechOutput] backed by the `flutter_tts` plugin.
class PluginSpeechOutput implements SpeechOutput {
  PluginSpeechOutput({double? Function()? rate}) : _rate = rate ?? _normalRate;

  static double? _normalRate() => 1;

  /// Speed relative to normal, or `null` to stay silent. Read for every
  /// question, so a settings change applies to the next one.
  final double? Function() _rate;
  FlutterTts? _tts;
  Completer<void>? _speaking;

  Future<FlutterTts> _engine() async {
    final existing = _tts;
    if (existing != null) return existing;
    final tts = _tts = FlutterTts();
    void finished() {
      final speaking = _speaking;
      if (speaking != null && !speaking.isCompleted) speaking.complete();
    }

    tts
      ..setCompletionHandler(finished)
      ..setCancelHandler(finished)
      ..setErrorHandler((_) => finished());
    await tts.setLanguage('en-US');
    return tts;
  }

  @override
  Future<void> speak(String text) async {
    final rate = _rate();
    if (rate == null) return;
    final tts = await _engine();
    // The web engine treats 1.0 as normal speed; native engines treat 0.5 so.
    await tts.setSpeechRate(rate * (kIsWeb ? 1.0 : 0.5));
    final speaking = _speaking = Completer<void>();
    await tts.speak(text, focus: true);
    await speaking.future;
  }

  @override
  Future<void> stop() async {
    await _tts?.stop();
    final speaking = _speaking;
    if (speaking != null && !speaking.isCompleted) speaking.complete();
  }
}
