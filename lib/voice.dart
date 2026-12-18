import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:async';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

enum Command { pause, resume, next, previous, restart, skipRest, micOff }

Command? parseCommand(String phrase) {
  final words = phrase
      .toLowerCase()
      .replaceAll(RegExp('[^a-z ]'), ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceFirst(RegExp(r'^(hey )?stride '), '');
  return switch (words) {
    'pause' || 'pause workout' || 'pause timer' => Command.pause,
    'resume' || 'resume workout' || 'continue' || 'play' => Command.resume,
    'next' || 'next exercise' || 'skip' || 'skip exercise' => Command.next,
    'back' ||
    'previous' ||
    'previous exercise' ||
    'go back' => Command.previous,
    'restart' || 'repeat' || 'restart exercise' => Command.restart,
    'skip rest' => Command.skipRest,
    'mic off' || 'microphone off' || 'stop listening' => Command.micOff,
    _ => null,
  };
}

class WorkoutVoice {
  final void Function(Command) command;
  final void Function() refresh;
  final void Function(String) report;
  WorkoutVoice(this.command, this.refresh, this.report);
  final engine = SpeechToText();
  FlutterTts? speaker;
  Timer? retry;
  bool enabled = false, listening = false, cues = false, closed = false;
  int generation = 0;
  Future<void> enable() async {
    if (closed || enabled) return;
    enabled = true;
    final id = ++generation;
    refresh();
    try {
      final ok = await engine.initialize(
        finalTimeout: const Duration(milliseconds: 300),
        onStatus: status,
        onError: (e) => error(e.errorMsg),
      );
      if (closed || id != generation) return;
      if (!ok) {
        fail();
        return;
      }
      engine.statusListener = status;
      engine.errorListener = (e) => error(e.errorMsg);
      await listen(id);
    } catch (_) {
      if (id == generation) fail();
    }
  }

  void error(String reason) {
    if (!enabled) return;
    if (reason == 'error_no_match' || reason == 'error_speech_timeout') {
      schedule();
    } else {
      fail();
    }
  }

  void status(String value) {
    if (!enabled) return;
    listening = value == SpeechToText.listeningStatus;
    refresh();
    if (listening) {
      retry?.cancel();
    } else if (value == 'done' || value == 'notListening') {
      schedule();
    }
  }

  void schedule() {
    retry?.cancel();
    final id = generation;
    retry = Timer(const Duration(milliseconds: 800), () {
      if (enabled && generation == id && !engine.isListening) {
        listen(id);
      }
    });
  }

  Future<void> listen(int id) async {
    try {
      var delivered = false;
      await engine.listen(
        localeId: 'en-US',
        listenFor: const Duration(seconds: 50),
        listenOptions: SpeechListenOptions(
          partialResults: false,
          listenMode: ListenMode.confirmation,
        ),
        onResult: (result) {
          // The web plugin labels browser results as partial even with interim results disabled.
          if (!enabled ||
              generation != id ||
              delivered ||
              (!kIsWeb && !result.finalResult)) {
            return;
          }
          delivered = true;
          final action = parseCommand(result.recognizedWords);
          if (action != null) command(action);
        },
      );
      if (!enabled && !closed && id != generation) {
        await engine.cancel();
      }
    } catch (_) {
      if (id == generation) fail();
    }
  }

  void fail() {
    if (!enabled) return;
    disable();
    report('Voice unavailable. Check speech and microphone permissions.');
  }

  Future<void> disable() async {
    if (!enabled) return;
    enabled = false;
    listening = false;
    generation++;
    retry?.cancel();
    engine.statusListener = null;
    engine.errorListener = null;
    if (!closed) refresh();
    try {
      await engine.cancel();
    } catch (_) {}
  }

  Future<void> toggleCues(String prompt) async {
    cues = !cues;
    refresh();
    if (cues) {
      await say(prompt);
    } else {
      await silence();
    }
  }

  Future<void> silence() async {
    try {
      await speaker?.stop();
    } catch (_) {}
  }

  Future<void> say(String text) async {
    if (!cues || closed) return;
    try {
      final tts = speaker ??= FlutterTts();
      await tts.stop();
      if (!cues || closed) return;
      await tts.setLanguage('en-US');
      if (!cues || closed) return;
      await tts.speak(text);
    } catch (_) {
      if (closed) return;
      cues = false;
      refresh();
      report('Spoken cues unavailable on this device.');
    }
  }

  void dispose() {
    closed = true;
    disable();
    silence();
  }
}
