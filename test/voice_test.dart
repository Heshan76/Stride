import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stride/player.dart';
import 'package:stride/voice.dart';

void main() {
  test('Only explicit commands match', () {
    expect(parseCommand("Hey Stride, pause!"), Command.pause);
    expect(parseCommand("don't skip"), isNull);
    expect(parseCommand('Rest for 30 seconds. Coming up, arm curl.'), isNull);
    expect(parseCommand('stop listening'), Command.micOff);
  });
  testWidgets('Voice controls and microphone consent', (t) async {
    await t.pumpWidget(const MaterialApp(home: Player([0, 1], 20, 30, 'Home')));
    await t.pump(const Duration(seconds: 1));
    final dynamic state = t.state(find.byType(Player));
    Future<void> say(String words) async {
      state.handle(parseCommand(words)!);
      await t.pump();
    }

    await say('pause');
    await t.pump(const Duration(seconds: 3));
    expect(find.text('00:19'), findsOneWidget);
    await t.tap(find.byTooltip('Voice commands'));
    await t.pumpAndSettle();
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    await say('resume');
    await t.pump(const Duration(seconds: 2));
    await say('skip rest');
    expect(find.text('Squat'), findsOneWidget);
    await say('restart');
    expect(find.text('00:20'), findsOneWidget);
    await t.pump(const Duration(seconds: 21));
    await t.pump();
    expect(find.text('Rest'), findsOneWidget);
    await say('skip rest');
    expect(find.text('Arm curl'), findsOneWidget);
    expect(find.textContaining('Practice session'), findsNothing);
    await say('previous');
    await say('next exercise');
    expect(find.textContaining('Practice session'), findsOneWidget);
  });
}
