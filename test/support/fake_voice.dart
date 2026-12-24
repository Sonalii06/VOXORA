import 'dart:async';

import 'package:voxora/core/services/interview_models.dart';
import 'package:voxora/core/services/voice_service.dart';

/// Scriptable [VoiceService]: tests decide what is heard and when.
class FakeVoice implements VoiceService {
  FakeVoice({this.isAvailable = true});

  bool isAvailable;
  final List<String> spoken = [];
  int stops = 0;
  bool isListening = false;
  String _heard = '';

  /// When set, speaking lasts until [finishSpeaking] or [stop].
  bool holdSpeech = false;
  Completer<void>? _speaking;

  final StreamController<String> _words = StreamController.broadcast(
    sync: true,
  );
  final StreamController<VoiceProblem> _problems = StreamController.broadcast(
    sync: true,
  );

  void hear(String words) {
    _heard = words;
    _words.add(words);
  }

  void fail(VoiceProblem problem) {
    lastProblem = problem;
    isListening = false;
    _problems.add(problem);
  }

  void finishSpeaking() {
    final speaking = _speaking;
    if (speaking != null && !speaking.isCompleted) speaking.complete();
  }

  @override
  VoiceProblem? lastProblem;

  @override
  Stream<VoicePhase> get phaseStream => const Stream.empty();

  @override
  Stream<String> get transcriptStream => _words.stream;

  @override
  Stream<VoiceProblem> get problemStream => _problems.stream;

  @override
  Future<bool> checkAvailability() async => isAvailable;

  @override
  Future<void> startListening() async {
    _heard = '';
    isListening = true;
  }

  @override
  Future<String> stopListening() async {
    isListening = false;
    return _heard;
  }

  @override
  Future<void> speakPrompt(String text) async {
    spoken.add(text);
    if (holdSpeech) await (_speaking = Completer<void>()).future;
  }

  @override
  Future<void> stop() async {
    stops++;
    isListening = false;
    finishSpeaking();
  }

  @override
  Future<void> dispose() async {}
}
