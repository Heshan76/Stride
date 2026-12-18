import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stride/player.dart';
import 'package:stride/trainer.dart';

void main() {
  testWidgets('Trainer focus at phone width', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(const MaterialApp(home: Player([0, 1], 20, 30, 'Home')));
    await t.pump(const Duration(milliseconds: 1000));
    final h = t.getSize(find.byType(Trainer)).height;
    expect(h, greaterThan(440));
    await t.tap(find.byTooltip('Enlarge trainer'));
    await t.pump();
    expect(t.getSize(find.byType(Trainer)).height, greaterThan(h));
    expect(find.byIcon(Icons.pause), findsOneWidget);
    await t.tap(find.byTooltip('Exit focus'));
    await t.pump();
    expect(find.byType(AppBar), findsOneWidget);
  });
}
