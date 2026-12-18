import 'package:flutter/material.dart';

const lime = Color(0xffc6ff00);
const moves = [
  'Squat',
  'Arm curl',
  'High knees',
  'Standing crunch',
  'Chest press',
  'Back row',
  'Overhead reach',
  'Jumping jack',
  'Calf raise',
  'Side raise',
  'Glute kickback',
  'Side leg lift',
  'Lat pulldown',
  'Leg extension',
  'Shoulder press',
  'Machine chest press',
  'Triceps extension',
  'Side bend',
  'Standing chest fly',
  'Standing W pull',
];

class Trainer extends StatelessWidget {
  final int move;
  final double phase;
  const Trainer(this.move, this.phase, {super.key});
  @override
  Widget build(BuildContext context) {
    final fast = move == 2 || move == 7;
    final cycle = phase * (fast ? 2 : 1.25);
    final step = (cycle * 6).floor() % 6;
    final frame = move == 2
        ? (step >= 2 && step <= 4 ? 0 : 1)
        : const [0, 1, 2, 3, 2, 1][step];
    final flip = (const [2, 3, 11, 17].contains(move)) && cycle.floor().isOdd;
    final sheet = move >= 12;
    final top = sheet
        ? (move == 19 ? 1510.0 : 512.0 * (move % 4))
        : move == 7
        ? 496.0
        : move.isOdd
        ? 512.0
        : 0.0;
    final height = sheet
        ? (move == 19
              ? 538.0
              : move == 18
              ? 476.0
              : 512.0)
        : move == 6
        ? 490.0
        : move == 7
        ? 510.0
        : move == 0
        ? 465.0
        : 494.0;
    final (inset, span) = [
      (60.0, 300.0),
      (92.0, 232.0),
      (90.0, 204.0),
      (72.0, 240.0),
      (90.0, 276.0),
      (70.0, 255.0),
      (76.0, 232.0),
      (22.0, 340.0),
      (92.0, 200.0),
      (18.0, 352.0),
      (0.0, 384.0),
      (0.0, 384.0),
      for (int i = 12; i < 20; i++) (0.0, 384.0),
    ][move];
    return Semantics(
      label: moves[move],
      child: SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.contain,
          child: Transform.flip(
            flipX: flip,
            child: SizedBox(
              width: sheet ? 512 : span,
              height: height,
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  Positioned(
                    left: -(sheet ? 512.0 : 384.0) * frame - inset,
                    top: -top,
                    width: sheet ? 2048 : 1536,
                    height: sheet ? 2048 : 1024,
                    child: Image.asset(
                      sheet
                          ? (move < 16
                                ? 'assets/trainers/gym.png'
                                : 'assets/trainers/extra.png')
                          : 'assets/trainers/${move ~/ 2}.png',
                      fit: BoxFit.fill,
                      filterQuality: FilterQuality.medium,
                      excludeFromSemantics: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
