import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mathgame/src/core/app_constant.dart';
import 'package:mathgame/src/core/game_sound.dart';
import 'package:mathgame/src/core/world_style.dart';
import 'package:mathgame/src/data/models/number_pyramid.dart';
import 'package:mathgame/src/ui/numberPyramid/number_pyramid_provider.dart';
import 'package:mathgame/src/ui/play/number_pad.dart';
import 'package:mathgame/src/ui/play/play_screen.dart';
import 'package:mathgame/src/ui/play/play_stage.dart';
import 'package:tuple/tuple.dart';

class NumberPyramidView extends StatelessWidget {
  final Tuple2<Color, Color> colorTuple;

  const NumberPyramidView({
    Key? key,
    required this.colorTuple,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return PlayScreen<NumberPyramidProvider>(
      create: (vsync, difficulty) =>
          NumberPyramidProvider(vsync: vsync, difficultyType: difficulty),
      title: "Number Pyramid",
      howToPlay: "Each brick is the sum of the two bricks under it",
      example: "?",
      reward: "Each row you finish. The whole pyramid: +5",
      rewardSign: "+1",
      penalty: "Tap it when every brick has a number",
      penaltySign: "Done",
      penaltyStyle: WorldStyle.memory,
      solution: (game) {
        final left = game.currentState.list
            .where((brick) =>
                !brick.isHint && int.tryParse(brick.text) != brick.numberOnCell)
            .length;
        return "$left ${left == 1 ? "brick" : "bricks"} left";
      },
      builder: (game, best, pause) =>
          _NumberPyramidGame(game: game, best: best, onPause: pause),
    );
  }
}

class _NumberPyramidGame extends StatefulWidget {
  final NumberPyramidProvider game;
  final int Function() best;
  final VoidCallback onPause;

  const _NumberPyramidGame({
    required this.game,
    required this.best,
    required this.onPause,
  });

  @override
  State<_NumberPyramidGame> createState() => _NumberPyramidGameState();
}

class _NumberPyramidGameState extends State<_NumberPyramidGame> {
  static const Size _brickSize = Size(48, 32);
  static const double _brickLip = 5;
  static const double _stepX = 53;
  static const double _stepY = 40;

  /// The player has seen which bricks are wrong.
  bool _isMissSeen = false;

  List<NumPyramidCellModel> get _bricks => widget.game.currentState.list;

  bool get _isSolved =>
      _bricks.every((brick) => brick.isHint || brick.isCorrect);

  bool get _isFull =>
      _bricks.every((brick) => brick.isHint || brick.text.isNotEmpty);

  static bool _isMissed(NumPyramidCellModel brick) =>
      !brick.isHint && brick.isDone && !brick.isCorrect;

  AnswerStatus _status() {
    if (_isSolved) return AnswerStatus.right;
    return !_isMissSeen && _bricks.any(_isMissed)
        ? AnswerStatus.wrong
        : AnswerStatus.open;
  }

  bool get _isWaiting =>
      _isSolved || widget.game.timerStatus == TimerStatus.pause;

  void _choose(NumPyramidCellModel brick) {
    // A brick that was checked and is right stays as it is.
    if (_isWaiting || brick.isHint || brick.isCorrect) return;
    HapticFeedback.selectionClick();
    GameSound.instance.play(GameEffect.tap);
    widget.game.pyramidBoxSelection(brick);
  }

  void _type(String key) {
    if (_isWaiting) return;
    if (key == "Done") _isMissSeen = false;
    widget.game.pyramidBoxInputValue(key);
  }

  @override
  Widget build(BuildContext context) {
    return PlayStage(
      game: widget.game,
      status: _status,
      best: widget.best,
      blockSize: const Size(6 * _stepX + 48, 6 * _stepY + 32),
      hasPlate: false,
      block: _buildPyramid,
      solvedDelay: .35,
      progress: () => widget.game.currentState.finishedRows.length,
      cheer: "+1",
      boardCheer: "+5",
      onClearWrong: () => _isMissSeen = true,
      onPause: widget.onPause,
      floorHeight: 336,
      controls: ListenableBuilder(
        listenable: widget.game,
        builder: (context, _) => NumberPad(
          onDigit: _type,
          onDone: () => _type("Done"),
          isDoneReady: _isFull,
          onDelete: () => _type("Back"),
        ),
      ),
    );
  }

  Widget _buildPyramid(BlockLook look) {
    final children = <Widget>[];
    int index = 0;
    int chosen = _bricks.indexWhere((brick) => brick.isActive);
    if (_isSolved) chosen = -1;

    for (int row = 0; row < 7; row++) {
      final length = 7 - row;
      for (int i = 0; i < length; i++, index++) {
        // The brick above this one and the next is a whole row further on.
        final isUnder = chosen >= 0 &&
            row < 6 &&
            ((i < length - 1 && chosen == index + length) ||
                (i > 0 && chosen == index + length - 1));
        children.add(Positioned(
          key: ObjectKey(_bricks[index]),
          left: row * _stepX / 2 + i * _stepX,
          top: (6 - row) * _stepY,
          child: _Pop(
            delay: Duration(milliseconds: row * 70 + i * 18),
            child: _buildBrick(
                _bricks[index], index == chosen, isUnder, look.seconds),
          ),
        ));
      }
    }
    return Stack(clipBehavior: Clip.none, children: children);
  }

  Widget _buildBrick(
      NumPyramidCellModel brick, bool isChosen, bool isUnder, double seconds) {
    final text = brick.isHint ? "${brick.numberOnCell}" : brick.text;
    final Color face;
    final Color shade;
    if (brick.isHint) {
      face = WorldStyle.yellow;
      shade = WorldStyle.yellowShade;
    } else if (_isMissed(brick)) {
      face = const Color(0xffF2405A);
      shade = const Color(0xff8E1A2B);
    } else if (brick.isCorrect) {
      face = WorldStyle.mint;
      shade = WorldStyle.mintShade;
    } else if (isChosen) {
      face = const Color(0xff5FD3FF);
      shade = const Color(0xff2683AD);
    } else if (text.isNotEmpty) {
      face = WorldStyle.white;
      shade = WorldStyle.whiteShade;
    } else {
      face = isUnder ? const Color(0xff6C8AE4) : const Color(0x6B0A1032);
      shade = const Color(0x400A1032);
    }

    return Semantics(
      button: !brick.isHint,
      selected: isChosen,
      label: brick.isHint
          ? "Brick $text"
          : (text.isEmpty ? "Empty brick" : "Your brick $text"),
      excludeSemantics: true,
      onTap: brick.isHint ? null : () => _choose(brick),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _choose(brick),
        child: CustomPaint(
          painter: _BrickPainter(
            face: face,
            shade: shade,
            // The frame stays inside the brick, clear of the ones around it.
            frame: isChosen || isUnder
                ? (isUnder && text.isEmpty ? Colors.white : WorldStyle.ink)
                : null,
            frameWidth: isChosen ? 3 : 2.5,
          ),
          child: SizedBox(
            width: _brickSize.width,
            height: _brickSize.height + _brickLip,
            child: Container(
              height: _brickSize.height,
              margin: const EdgeInsets.only(bottom: _brickLip),
              alignment: Alignment.center,
              child: isChosen && text.isEmpty
                  ? Opacity(
                      opacity: sin(seconds * 6) > -.2 ? 1 : 0,
                      child: Container(
                          width: 3, height: 16, color: WorldStyle.ink),
                    )
                  : Text(text,
                      style: WorldStyle.text(text.length > 2 ? 18 : 21,
                          color: _isMissed(brick)
                              ? Colors.white
                              : WorldStyle.ink)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lets a brick pop into its place when the pyramid is new.
class _Pop extends StatelessWidget {
  final Duration delay;
  final Widget child;

  const _Pop({required this.delay, required this.child});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final total = delay.inMilliseconds + 220;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve:
          Interval(delay.inMilliseconds / total, 1, curve: Curves.easeOutBack),
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: child,
    );
  }
}

class _BrickPainter extends CustomPainter {
  final Color face;
  final Color shade;
  final Color? frame;
  final double frameWidth;

  const _BrickPainter({
    required this.face,
    required this.shade,
    required this.frame,
    required this.frameWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const lip = _NumberPyramidGameState._brickLip;
    final top = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height - lip),
        const Radius.circular(10));
    // Only the part below the face, which may be see-through.
    canvas.drawPath(
      Path.combine(
          PathOperation.difference,
          Path()..addRRect(top.shift(const Offset(0, lip))),
          Path()..addRRect(top)),
      Paint()..color = shade,
    );
    canvas.drawRRect(top, Paint()..color = face);
    final frame = this.frame;
    if (frame != null) {
      canvas.drawRRect(
        top.deflate(frameWidth / 2),
        Paint()
          ..color = frame
          ..style = PaintingStyle.stroke
          ..strokeWidth = frameWidth,
      );
    }
  }

  @override
  bool shouldRepaint(_BrickPainter oldDelegate) =>
      face != oldDelegate.face ||
      shade != oldDelegate.shade ||
      frame != oldDelegate.frame ||
      frameWidth != oldDelegate.frameWidth;
}
