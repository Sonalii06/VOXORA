import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voxora/core/services/device_voice_service.dart';
import 'package:voxora/core/services/voice_service.dart';

class _Input implements SpeechInput {
  bool initializes = true;
  bool permission = true;
  int listens = 0;
  late void Function() end;
  late void Function(String) error;
  late void Function(String) words;

  @override
  Future<bool> get hasPermission async => permission;

  @override
  Future<bool> initialize({
    required void Function() onEnd,
    required void Function(String code) onError,
  }) async {
    end = onEnd;
    error = onError;
    return initializes;
  }

  @override
  Future<void> listen(void Function(String words) onWords) async {
    listens++;
    words = onWords;
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> cancel() async {}
}

class _Output implements SpeechOutput {
  Completer<void> speaking = Completer<void>();
  int stops = 0;

  @override
  Future<void> speak(String text) => (speaking = Completer<void>()).future;

  @override
  Future<void> stop() async {
    stops++;
    if (!speaking.isCompleted) speaking.complete();
  }
}

void main() {
  late _Input input;
  late _Output output;
  late DeviceVoiceService voice;

  setUp(() {
    input = _Input();
    output = _Output();
    voice = DeviceVoiceService(input: input, output: output);
  });

  test('keeps listening through silences and joins the segments', () {
    fakeAsync((async) {
      final heard = <String>[];
      voice.transcriptStream.listen(heard.add);
      voice.startListening();
      async.flushMicrotasks();

      input.words('a process owns memory');
      input.end();
      async.elapse(const Duration(seconds: 1));
      expect(input.listens, 2);
      input.words('a thread shares it');

      String? result;
      voice.stopListening().then((text) => result = text);
      async.elapse(const Duration(seconds: 1));
      expect(result, 'a process owns memory a thread shares it');
      expect(heard.last, result);

      input.end();
      async.elapse(const Duration(seconds: 1));
      expect(input.listens, 2, reason: 'must not restart after stopping');
    });
  });

  test('waits for the final words after stopping', () {
    fakeAsync((async) {
      voice.startListening();
      async.flushMicrotasks();
      input.words('almost');
      String? result;
      voice.stopListening().then((text) => result = text);
      async.elapse(const Duration(milliseconds: 100));
      input.words('almost done');
      async.elapse(const Duration(seconds: 1));
      expect(result, 'almost done');
    });
  });

  test('silence never counts as a failure', () {
    fakeAsync((async) {
      final problems = <VoiceProblem>[];
      voice.problemStream.listen(problems.add);
      voice.startListening();
      async.flushMicrotasks();
      for (var i = 0; i < 20; i++) {
        input.error('error_no_match');
        input.end();
        async.elapse(const Duration(seconds: 1));
      }
      expect(problems, isEmpty);
      expect(input.listens, 21);
    });
  });

  test('gives up after repeated faults and keeps the words', () {
    fakeAsync((async) {
      final problems = <VoiceProblem>[];
      voice.problemStream.listen(problems.add);
      voice.startListening();
      async.flushMicrotasks();
      input.words('kept');
      input.end();
      async.elapse(const Duration(seconds: 1));
      for (var i = 0; i < 6; i++) {
        input.error('error_network');
        input.end();
        async.elapse(const Duration(seconds: 1));
      }
      expect(problems, [VoiceProblem.interrupted]);
      String? result;
      voice.stopListening().then((text) => result = text);
      async.elapse(const Duration(seconds: 1));
      expect(result, 'kept');
    });
  });

  test('explains why the microphone cannot be used', () async {
    input
      ..initializes = false
      ..permission = false;
    expect(await voice.checkAvailability(), isFalse);
    expect(voice.lastProblem, VoiceProblem.permissionDenied);

    input.permission = true;
    expect(await voice.checkAvailability(), isFalse);
    expect(voice.lastProblem, VoiceProblem.unsupported);

    // Granting access later must work without restarting the app.
    input.initializes = true;
    expect(await voice.checkAvailability(), isTrue);
  });

  test('a silent speech engine cannot stall the interview', () {
    fakeAsync((async) {
      var finished = false;
      voice.speakPrompt('Two words').then((_) => finished = true);
      async.elapse(const Duration(seconds: 5));
      expect(finished, isFalse);
      async.elapse(const Duration(seconds: 5));
      expect(finished, isTrue);
    });
  });

  test('stop ends speech immediately', () async {
    final speaking = voice.speakPrompt('A long question');
    await Future<void>.delayed(Duration.zero);
    await voice.stop();
    await speaking;
  });
}
