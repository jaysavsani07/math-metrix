import 'dart:math';

import 'package:flutter/material.dart';
import 'package:mathgame/src/core/app_constant.dart';
import 'package:mathgame/src/core/world_style.dart';

/// The picture on a world's block, drawn in a 100 x 100 box. [seconds] drives
/// its small idle movement; null keeps it still.
class WorldIconPainter extends CustomPainter {
  static const double _line = 4.5;

  final PuzzleType puzzleType;
  final ValueNotifier<double>? seconds;

  WorldIconPainter({required this.puzzleType, this.seconds})
      : super(repaint: seconds);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    switch (puzzleType) {
      case PuzzleType.MATH_PUZZLE:
        _paintMath(canvas);
        break;
      case PuzzleType.MEMORY_PUZZLE:
        _paintMemory(canvas);
        break;
      case PuzzleType.BRAIN_PUZZLE:
        _paintBrain(canvas);
        break;
    }
    canvas.restore();
  }

  /// A short 0..1..0 pulse every 2.4 seconds, shifted by [delay] seconds.
  double _beat(double delay) {
    if (seconds == null) return 0;
    final v = ((seconds!.value - delay) / 2.4) % 1.0;
    return v > 0.16 ? 0 : sin(v / 0.16 * pi);
  }

  Paint _fill(Color color) => Paint()..color = color;

  Paint _stroke(Color color, [double width = _line]) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void _outlined(Canvas canvas, RRect shape, Color color) {
    canvas.drawRRect(shape, _fill(color));
    canvas.drawRRect(shape, _stroke(WorldStyle.ink));
  }

  RRect _box(double x, double y, double w, double h, double radius) =>
      RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h), Radius.circular(radius));

  void _paintMath(Canvas canvas) {
    final plus = Path()
      ..moveTo(-8, 0)
      ..lineTo(8, 0)
      ..moveTo(0, -8)
      ..lineTo(0, 8);
    final minus = Path()
      ..moveTo(-8, 0)
      ..lineTo(8, 0);
    final times = Path()
      ..moveTo(-6.5, -6.5)
      ..lineTo(6.5, 6.5)
      ..moveTo(6.5, -6.5)
      ..lineTo(-6.5, 6.5);

    _tile(canvas, 6, 3, WorldStyle.white, WorldStyle.whiteShade, plus, 0);
    _tile(canvas, 53, 3, const Color(0xffFF8A70), WorldStyle.coralShade, minus,
        .19);
    _tile(canvas, 6, 51, const Color(0xff5FD3FF), const Color(0xff2683AD),
        times, .57);
    _tile(canvas, 53, 51, WorldStyle.mint, WorldStyle.mintShade, minus, .38,
        dots: const [Offset(0, -9), Offset(0, 9)]);
  }

  void _tile(Canvas canvas, double x, double y, Color color, Color shade,
      Path sign, double delay,
      {List<Offset> dots = const []}) {
    canvas.save();
    canvas.translate(0, -8 * _beat(delay));
    _outlined(canvas, _box(x, y + 5, 41, 41, 12), shade);
    _outlined(canvas, _box(x, y, 41, 39, 12), color);
    canvas.translate(x + 20.5, y + 19.5);
    canvas.drawPath(sign, _stroke(WorldStyle.ink, 6));
    for (final dot in dots) {
      canvas.drawCircle(dot, 3, _fill(WorldStyle.ink));
    }
    canvas.restore();
  }

  void _rotate(Canvas canvas, double degrees, double x, double y) {
    canvas.translate(x, y);
    canvas.rotate(degrees * pi / 180);
    canvas.translate(-x, -y);
  }

  void _paintMemory(Canvas canvas) {
    canvas.save();
    _rotate(canvas, -13, 36, 56);
    _outlined(canvas, _box(9, 21, 50, 68, 12), const Color(0xff8E2CC9));
    canvas.drawRRect(
        _box(17, 29, 34, 52, 6), _stroke(const Color(0xffC98BF0), 4));
    canvas.drawPath(
      Path()
        ..addPolygon(const [
          Offset(34, 44),
          Offset(44, 55),
          Offset(34, 66),
          Offset(24, 55),
        ], true),
      _fill(WorldStyle.yellow),
    );
    canvas.restore();

    canvas.save();
    _rotate(canvas, 14 * _beat(1.5), 66, 84);
    _rotate(canvas, 10, 66, 50);
    _outlined(canvas, _box(41, 14, 50, 70, 12), WorldStyle.whiteShade);
    _outlined(canvas, _box(41, 10, 50, 68, 12), WorldStyle.white);
    final question = Path()
      ..moveTo(57, 36)
      ..relativeArcToPoint(const Offset(13.5, 8.6),
          radius: const Radius.circular(9.5), largeArc: true)
      ..relativeCubicTo(-3.3, 1.6, -4.5, 3.3, -4.5, 6.9);
    const pink = Color(0xffE0457B);
    canvas.drawPath(question, _stroke(pink, 7.5));
    canvas.drawCircle(const Offset(66, 62.5), 3.75, _fill(pink));
    canvas.restore();
  }

  static const List<List<double>> _lobes = [
    [39, 25, 15],
    [23, 38, 15],
    [18, 56, 14],
    [29, 72, 15],
    [43, 78, 12],
  ];

  void _brainShape(Canvas canvas, Color color, double grow, double dy) {
    final paint = _fill(color);
    for (final lobe in _lobes) {
      canvas.drawCircle(Offset(lobe[0], lobe[1] + dy), lobe[2] + grow, paint);
      canvas.drawCircle(
          Offset(100 - lobe[0], lobe[1] + dy), lobe[2] + grow, paint);
    }
    canvas.drawRRect(
      _box(30 - grow / 2, 22 - grow / 2 + dy, 40 + grow, 60 + grow, 12),
      paint,
    );
  }

  void _paintBrain(Canvas canvas) {
    _brainShape(canvas, WorldStyle.ink, _line, 4);
    _brainShape(canvas, WorldStyle.ink, _line, 0);
    _brainShape(canvas, const Color(0xffC73A72), 0, 3);
    _brainShape(canvas, const Color(0xffFF8FBC), 0, 0);

    final folds = Path()
      ..moveTo(40, 28)
      ..relativeCubicTo(-7, -3, -14, 2, -13, 9)
      ..moveTo(20, 47)
      ..relativeCubicTo(6, -3, 13, 0, 14, 6)
      ..moveTo(22, 66)
      ..relativeCubicTo(4, -5, 11, -5, 15, 0);
    final foldPaint = _stroke(const Color(0xffB02A62));
    canvas.drawPath(folds, foldPaint);
    canvas.save();
    canvas.translate(100, 0);
    canvas.scale(-1, 1);
    canvas.drawPath(folds, foldPaint);
    canvas.restore();
    canvas.drawLine(const Offset(50, 14), const Offset(50, 86), foldPaint);

    canvas.save();
    canvas.translate(50, 50);
    canvas.scale(1 + .16 * _beat(.7));
    canvas.translate(-50, -50);
    final bolt = Path()
      ..addPolygon(const [
        Offset(57, 17),
        Offset(32, 55),
        Offset(47, 55),
        Offset(41, 85),
        Offset(69, 44),
        Offset(53, 44),
      ], true);
    canvas.drawPath(bolt, _fill(WorldStyle.yellow));
    canvas.drawPath(bolt, _stroke(WorldStyle.ink));
    canvas.restore();
  }

  @override
  bool shouldRepaint(WorldIconPainter oldDelegate) =>
      oldDelegate.puzzleType != puzzleType || oldDelegate.seconds != seconds;
}
