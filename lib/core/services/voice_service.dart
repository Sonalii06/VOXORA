import 'interview_models.dart';

/// Contract for microphone capture, speech-to-text, and text-to-speech.
///
/// Kept separate from UI and state controllers so platform audio plugins
/// and backend streaming APIs can be plugged in during the integration phase.
abstract interface class VoiceService {
  /// Stream reflecting the current voice pipeline phase.
  Stream<VoicePhase> get phaseStream;

  /// Checks whether audio capture is ready on the current device.
  Future<bool> checkAvailability();

  /// Begins listening for a candidate's spoken answer.
  Future<void> startListening();

  /// Stops capturing and resolves the transcribed text.
  Future<String> stopListening();

  /// Speaks an interviewer prompt aloud.
  Future<void> speakPrompt(String text);

  /// Stops active playback or recording and releases temporary resources.
  Future<void> stop();

  /// Disposes underlying streams or native resources.
  Future<void> dispose();
}
