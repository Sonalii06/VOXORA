import 'interview_models.dart';

/// Why voice input is unavailable.
enum VoiceProblem {
  /// Microphone access was refused.
  permissionDenied,

  /// The device or browser has no speech recognition.
  unsupported,

  /// Recognition stopped because of a network or service fault.
  interrupted,
}

/// Contract for microphone capture, speech-to-text, and text-to-speech.
///
/// Kept separate from UI and state controllers so platform audio plugins
/// and backend streaming APIs can be plugged in during the integration phase.
abstract interface class VoiceService {
  /// Stream reflecting the current voice pipeline phase.
  Stream<VoicePhase> get phaseStream;

  /// The words recognised so far in the current answer.
  Stream<String> get transcriptStream;

  /// Problems that stopped listening. Words already heard are kept.
  Stream<VoiceProblem> get problemStream;

  /// Requests microphone access if needed and reports whether audio capture
  /// is ready. The reason is available from [lastProblem] when it is not.
  Future<bool> checkAvailability();

  VoiceProblem? get lastProblem;

  /// Begins listening for a candidate's spoken answer.
  Future<void> startListening();

  /// Stops capturing and resolves the transcribed text.
  Future<String> stopListening();

  /// Speaks an interviewer prompt aloud, completing when it ends or [stop] is
  /// called. Silently completes when speech output is unavailable.
  Future<void> speakPrompt(String text);

  /// Stops active playback or recording and releases temporary resources.
  Future<void> stop();

  /// Disposes underlying streams or native resources.
  Future<void> dispose();
}
