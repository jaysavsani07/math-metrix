import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mathgame/src/core/world_style.dart';

/// How a game ended.
enum GameEnd { timeUp, wrongAnswer, newBest }

/// The picture on the card at the end of a game. The clock rings, the block is
/// sad and the cup jumps.
class EndPicture extends StatelessWidget {
  final GameEnd end;
  final double size;

  const EndPicture({Key? key, required this.end, required this.size})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return _ForSeconds(
      seconds: end == GameEnd.timeUp ? 1.1 : 6,
      key: ValueKey(end),
      builder: (context, time, child) => Transform(
          transform: _move(time), alignment: Alignment.center, child: child),
      child: SvgPicture.asset("assets/images/pictures/$_name.svg",
          width: size, height: size),
    );
  }

  String get _name {
    switch (end) {
      case GameEnd.timeUp:
        return "end_clock";
      case GameEnd.wrongAnswer:
        return "end_block";
      case GameEnd.newBest:
        return "end_cup";
    }
  }

  Matrix4 _move(double time) {
    const degree = pi / 180;
    // A whole number of swings, so the picture stops where it started.
    final sway = sin(time * pi * 4 / 3);
    switch (end) {
      case GameEnd.timeUp:
        return Matrix4.rotationZ(sin(time / 1.1 * pi * 12) * 5 * degree);
      case GameEnd.wrongAnswer:
        return Matrix4.rotationZ(sway * 2 * degree);
      case GameEnd.newBest:
        return Matrix4.translationValues(0, -sway.abs() * 7, 0);
    }
  }
}

/// Coloured paper that falls over the whole screen for a few seconds.
class FallingPaper extends StatelessWidget {
  const FallingPaper({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: _ForSeconds(
          seconds: 6,
          builder: (context, time, _) => CustomPaint(
              painter: _PaperPainter(time), child: const SizedBox.expand()),
        ),
      ),
    );
  }
}

class _PaperPainter extends CustomPainter {
  static const int _count = 40;
  static const List<Color> _colors = [
    WorldStyle.yellow,
    WorldStyle.mint,
    WorldStyle.coral,
    WorldStyle.white,
    Color(0xff5FD3FF),
  ];

  final double time;

  const _PaperPainter(this.time);

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.shortestSide / 390;
    for (int i = 0; i < _count; i++) {
      // Each piece has its own start, speed and place.
      final fall = (time - i * .37 % 2.4) / (2.6 + i * .097 % .9);
      if (fall <= 0 || fall >= 1) continue;
      final side = (10 + i * 7 % 9) * unit;
      canvas.save();
      canvas.translate(size.width * (i * 89 % 380 / 380),
          -side + fall * (size.height + 2 * side));
      canvas.rotate((fall * 540 + i * 40) * pi / 180);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCircle(center: Offset.zero, radius: side / 2),
            Radius.circular(4 * unit)),
        Paint()..color = _colors[i % _colors.length],
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_PaperPainter oldDelegate) => oldDelegate.time != time;
}

/// Runs once and gives [builder] the time since the start. It then rests, so
/// the blurred game behind is not drawn again and again. With reduced motion
/// it does not run at all.
class _ForSeconds extends StatefulWidget {
  final double seconds;
  final ValueWidgetBuilder<double> builder;
  final Widget? child;

  const _ForSeconds({
    Key? key,
    required this.seconds,
    required this.builder,
    this.child,
  }) : super(key: key);

  @override
  State<_ForSeconds> createState() => _ForSecondsState();
}

class _ForSecondsState extends State<_ForSeconds>
    with SingleTickerProviderStateMixin {
  late final AnimationController _time = AnimationController(
    vsync: this,
    upperBound: widget.seconds,
    duration: Duration(milliseconds: (widget.seconds * 1000).round()),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _time.value = 0;
    } else if (_time.value == 0) {
      _time.forward();
    }
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
      valueListenable: _time, builder: widget.builder, child: widget.child);
}
