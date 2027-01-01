import 'dart:math';

import 'package:flutter/material.dart';
import 'package:mathgame/src/core/world_style.dart';

/// Flat world colour with a soft light, slowly floating number shapes and a
/// hill of [hillHeight] at the bottom. Uses no blur, to stay cheap to draw.
class GameBackground extends StatelessWidget {
  final Color color;
  final Color hillColor;
  final double hillHeight;
  final ValueNotifier<double>? seconds;

  const GameBackground({
    Key? key,
    required this.color,
    required this.hillColor,
    required this.hillHeight,
    this.seconds,
  }) : super(key: key);

  /// Text, x and y as a part of the screen, font size.
  static const List<List<Object>> _shapes = [
    ['+', .10, .18, 90.0],
    ['×', .82, .14, 110.0],
    ['7', .86, .42, 90.0],
    ['−', .12, .50, 120.0],
    ['3', .38, .13, 70.0],
  ];

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 450),
            color: color,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -.12),
                radius: 1,
                colors: [Color(0x42FFFFFF), Color(0x00FFFFFF)],
              ),
            ),
          ),
          for (int i = 0; i < _shapes.length; i++)
            Positioned(
              left: size.width * (_shapes[i][1] as double) - 60,
              top: size.height * (_shapes[i][2] as double) - 60,
              width: 120,
              height: 120,
              child: _floating(
                i,
                Center(
                  child: Text(
                    _shapes[i][0] as String,
                    textScaler: TextScaler.noScaling,
                    style: WorldStyle.text(_shapes[i][3] as double,
                        color: const Color(0x14FFFFFF)),
                  ),
                ),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: hillHeight,
            child: TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: hillColor),
              duration: const Duration(milliseconds: 450),
              builder: (context, value, _) =>
                  CustomPaint(painter: _HillPainter(value!)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _floating(int i, Widget child) {
    final seconds = this.seconds;
    if (seconds == null) return child;
    return AnimatedBuilder(
      animation: seconds,
      child: RepaintBoundary(child: child),
      builder: (context, child) => Transform.translate(
        offset: Offset(0, sin(seconds.value / 1.4 + i * 1.7) * 14),
        child: Transform.rotate(
          angle: sin(seconds.value / 2.1 + i) * .2,
          child: child,
        ),
      ),
    );
  }
}

class _HillPainter extends CustomPainter {
  final Color color;

  _HillPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final edge = size.width * .05;
    canvas.drawPath(
      Path()
        ..moveTo(0, edge)
        ..quadraticBezierTo(size.width / 2, -edge, size.width, edge)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close(),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_HillPainter oldDelegate) => oldDelegate.color != color;
}
