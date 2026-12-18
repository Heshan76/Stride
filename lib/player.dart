import 'voice.dart';
import 'package:flutter/material.dart';
import 'trainer.dart';

String clockText(int n) =>
    '${(n ~/ 60).toString().padLeft(2, '0')}:${(n % 60).toString().padLeft(2, '0')}';

class Player extends StatefulWidget {
  final List<int> routine;
  final int work, rest;
  final String label;
  const Player(this.routine, this.work, this.rest, this.label, {super.key});
  @override
  State<Player> createState() => _PlayerState();
}

class _PlayerState extends State<Player>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final voice = WorkoutVoice(
    handle,
    () {
      if (mounted) setState(() {});
    },
    (message) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      }
    },
  );
  String get prompt => resting
      ? 'Rest for $seconds seconds. Coming up, ${moves[widget.routine[index + 1]]}.'
      : '${moves[widget.routine[index]]}. $seconds seconds.';
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      voice.disable();
      voice.silence();
    }
  }

  void handle(Command command) {
    if (!mounted || finishing) return;
    switch (command) {
      case Command.pause:
        if (timer.isAnimating) {
          setState(timer.stop);
          voice.say('Paused.');
        }
      case Command.resume:
        if (!timer.isAnimating) {
          setState(() {
            timer.forward();
          });
          voice.say('Continuing.');
        }
      case Command.previous:
        if (resting || index > 0) change(resting ? index : index - 1, false);
      case Command.restart:
        change(index, resting);
      case Command.skipRest:
        if (resting) change(index + 1, false);
      case Command.next:
        if (index + 1 < widget.routine.length) {
          if (!resting) skipped = true;
          change(index + 1, false);
        }
      case Command.micOff:
        voice.disable();
    }
  }

  bool finishing = false;
  Future<void> microphone() async {
    if (voice.enabled) {
      voice.disable();
      return;
    }
    final running = timer.isAnimating;
    if (running) setState(timer.stop);
    final accept = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Voice commands'),
        content: const SingleChildScrollView(
          child: Text(
            'Say “Pause”, “Resume”, “Next exercise”, “Previous”, “Restart”, or “Skip rest”.\n\n“Stop listening” turns the mic off. The green mic means listening.\n\nSpeech recognition may send audio to your device or browser provider. Listening ends when you leave or background the workout.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Enable mic'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (running) {
      setState(() {
        timer.forward();
      });
    }
    if (accept == true) voice.enable();
  }

  late final AnimationController timer;
  int index = 0;
  bool focus = false, resting = false, skipped = false;
  int get seconds => resting ? widget.rest : widget.work;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    timer =
        AnimationController(
            vsync: this,
            duration: Duration(seconds: seconds),
          )
          ..addStatusListener((status) {
            if (status != AnimationStatus.completed) return;
            if (resting) {
              change(index + 1, false);
            } else if (index + 1 == widget.routine.length) {
              finishing = true;
              voice.disable();
              Navigator.pop(context, !skipped);
            } else {
              change(index, true);
            }
          })
          ..forward();
  }

  void change(int target, bool pause) {
    setState(() {
      index = target;
      resting = pause;
    });
    timer.duration = Duration(seconds: seconds);
    timer.forward(from: 0);
    voice.say(prompt);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    voice.dispose();
    timer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = index == widget.routine.length - 1;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: focus
          ? null
          : AppBar(
              title: const Text(
                'STRIDE',
                style: TextStyle(
                  color: lime,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                ),
              ),
              centerTitle: true,
            ),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: timer,
          builder: (_, child) => Padding(
            padding: EdgeInsets.all(focus ? 4 : 12),
            child: Column(
              children: [
                LinearProgressIndicator(
                  value:
                      (index + (resting ? 1 : timer.value)) /
                      widget.routine.length,
                ),
                if (!focus) const SizedBox(height: 12),
                if (!focus)
                  Text(
                    '${widget.label}   •   ${index + 1}/${widget.routine.length}',
                  ),
                Text(
                  resting ? 'Rest' : moves[widget.routine[index]],
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 28,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                Expanded(
                  child: resting
                      ? const Center(
                          child: Icon(Icons.air, size: 90, color: lime),
                        )
                      : GestureDetector(
                          onTap: () => setState(() => focus = !focus),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Trainer(
                                widget.routine[index],
                                timer.value * seconds / 2.5,
                              ),
                              Align(
                                alignment: Alignment.topRight,
                                child: IconButton(
                                  tooltip: focus
                                      ? "Exit focus"
                                      : "Enlarge trainer",
                                  onPressed: () =>
                                      setState(() => focus = !focus),
                                  icon: Icon(
                                    focus
                                        ? Icons.fullscreen_exit
                                        : Icons.fullscreen,
                                    color: lime,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
                Text(
                  clockText(((1 - timer.value) * seconds).ceil()),
                  style: TextStyle(
                    fontSize: focus ? 28 : 48,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      tooltip: voice.enabled
                          ? "Stop listening"
                          : "Voice commands",
                      onPressed: microphone,
                      icon: Icon(
                        voice.listening
                            ? Icons.mic
                            : voice.enabled
                            ? Icons.mic_none
                            : Icons.mic_off,
                        color: voice.listening
                            ? lime
                            : voice.enabled
                            ? Colors.amber
                            : Colors.white70,
                      ),
                    ),
                    IconButton(
                      onPressed: index == 0 && !resting
                          ? null
                          : () => handle(Command.previous),
                      icon: const Icon(Icons.skip_previous),
                    ),
                    IconButton.filled(
                      iconSize: 40,
                      onPressed: () => handle(
                        timer.isAnimating ? Command.pause : Command.resume,
                      ),
                      icon: Icon(
                        timer.isAnimating ? Icons.pause : Icons.play_arrow,
                      ),
                    ),
                    IconButton(
                      onPressed: last ? null : () => handle(Command.next),
                      icon: const Icon(Icons.skip_next),
                    ),
                    IconButton(
                      tooltip: voice.cues ? "Mute cues" : "Spoken cues",
                      onPressed: () => voice.toggleCues(
                        timer.isAnimating ? prompt : "Paused.",
                      ),
                      icon: Icon(
                        voice.cues ? Icons.volume_up : Icons.volume_off,
                        color: voice.cues ? lime : Colors.white70,
                      ),
                    ),
                  ],
                ),
                if (!focus) const SizedBox(height: 10),
                if (!focus)
                  Text(
                    last
                        ? 'Final interval'
                        : 'Next up • ${moves[widget.routine[index + 1]]}',
                  ),
                if (skipped)
                  const Text(
                    'Practice session • skipped intervals won’t count.',
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
