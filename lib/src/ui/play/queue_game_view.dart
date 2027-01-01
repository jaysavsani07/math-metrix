import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:mathgame/src/core/world_style.dart';
import 'package:mathgame/src/ui/app/game_provider.dart';
import 'package:mathgame/src/ui/play/number_game_view.dart';
import 'package:mathgame/src/ui/play/number_pad.dart';
import 'package:mathgame/src/ui/play/play_stage.dart';

/// A question waiting in the queue, and its answer.
class QueueItem {
  final String question;
  final int answer;

  const QueueItem(this.question, this.answer);
}

/// A game with one long clock and its questions in a queue. When the front one
/// is solved, the next slides down into its place and a new one drops in
/// behind it.
class QueueGameView extends StatefulWidget {
  final GameProvider game;

  /// The question [ahead] places behind the front one: 0 or 1.
  final QueueItem Function(int ahead) item;
  final int Function() best;
  final ValueChanged<String> onDigit;
  final VoidCallback onClear;
  final VoidCallback onDelete;
  final VoidCallback onPause;

  /// The time a right answer gives back, such as "+2 s".
  final String bonus;

  const QueueGameView({
    Key? key,
    required this.game,
    required this.item,
    required this.best,
    required this.onDigit,
    required this.onClear,
    required this.onDelete,
    required this.onPause,
    required this.bonus,
  }) : super(key: key);

  @override
  State<QueueGameView> createState() => _QueueGameViewState();
}

class _QueueGameViewState extends State<QueueGameView> {
  static const Size _blockSize = Size(290, 150);

  /// The part of a waiting block that shows above the front one.
  static const double _waiting = 56;
  static const Size _waitingSize = Size(240, 76);

  /// Digits typed while the game still counts the last answer. They belong to
  /// the next question, which is already on its way to the front.
  String _early = "";

  @override
  void initState() {
    super.initState();
    widget.game.addListener(_onGameChanged);
  }

  @override
  void dispose() {
    widget.game.removeListener(_onGameChanged);
    super.dispose();
  }

  AnswerStatus _status() =>
      typedStatus(widget.game.result, widget.item(0).answer);

  bool get _isSolved => _status() == AnswerStatus.right;

  void _onGameChanged() {
    if (_early.isEmpty || _isSolved) return;
    final digits = _early;
    _early = "";
    // After every listener has seen the new question.
    scheduleMicrotask(() {
      if (mounted) digits.split("").forEach(_type);
    });
  }

  void _type(String digit) {
    if (!_isSolved) {
      widget.onDigit(digit);
    } else if (_early.length < widget.item(1).answer.toString().length) {
      setState(() => _early += digit);
    }
  }

  void _clear() {
    if (_isSolved) {
      setState(() => _early = "");
    } else {
      widget.onClear();
    }
  }

  void _delete() {
    if (!_isSolved) {
      widget.onDelete();
    } else if (_early.isNotEmpty) {
      setState(() => _early = _early.substring(0, _early.length - 1));
    }
  }

  @override
  Widget build(BuildContext context) {
    return PlayStage(
      game: widget.game,
      status: _status,
      best: widget.best,
      blockSize: _blockSize,
      spaceAbove: _waiting + 4,
      queue: _buildQueue,
      restartsClock: false,
      onClearWrong: widget.onClear,
      onPause: widget.onPause,
      controls: NumberPad(
        onDigit: _type,
        onClear: _clear,
        onDelete: _delete,
      ),
    );
  }

  Widget _buildQueue(QueueMotion motion) {
    double part(double from, double length) =>
        ((motion.seconds - from) / length).clamp(0.0, 1.0).toDouble();
    // The front block starts as the waiting one: 0 is there, 1 is in front.
    final move = Curves.easeInOutCubic.transform(part(.06, .34));
    final land = sin(part(.4, .16) * pi);
    final arrive = part(.33, .26);
    final bonus = part(0, .95);

    return SizedBox(
      width: _blockSize.width,
      height: _blockSize.height + blockLip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Known only once the game has moved on.
          if (!motion.isSolved && arrive > 0)
            Positioned(
              left: (_blockSize.width - _waitingSize.width) / 2,
              top: -_waiting - 60 * (1 - Curves.easeOutCubic.transform(arrive)),
              child: Opacity(
                opacity: min(1, arrive * 2),
                child: Transform.scale(
                  scale: .75 + .25 * Curves.easeOutCubic.transform(arrive),
                  child: _buildBlock(widget.item(1), 0, motion),
                ),
              ),
            ),
          Positioned(
            left: (1 - move) * (_blockSize.width - _waitingSize.width) / 2,
            top: -_waiting * (1 - move),
            child: Transform.scale(
              scaleX: 1 + .03 * land,
              scaleY: 1 - .05 * land,
              child: _buildBlock(
                  widget.item(motion.isSolved ? 1 : 0), move, motion,
                  typed: motion.isSolved ? _early : widget.game.result),
            ),
          ),
          if (motion.isAfterAnswer && bonus < 1)
            Positioned(
              left: 238,
              top: -34 - 40 * bonus,
              child: IgnorePointer(
                child: Opacity(
                  opacity: 1 - max(0, (bonus - .6) / .4),
                  child: OutlinedText(widget.bonus, 32, color: WorldStyle.mint),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// A block on its way from waiting ([move] is 0) to the front (1).
  Widget _buildBlock(QueueItem item, double move, QueueMotion motion,
      {String typed = ""}) {
    double mix(double waiting, double front) =>
        waiting + (front - waiting) * move;
    final width = mix(_waitingSize.width, _blockSize.width);

    return Container(
      width: width,
      height: mix(_waitingSize.height, _blockSize.height),
      decoration: BoxDecoration(
        color: Color.lerp(WorldStyle.white, motion.face, move),
        borderRadius: BorderRadius.circular(mix(26, 32)),
        boxShadow: [
          BoxShadow(
            color: Color.lerp(WorldStyle.whiteShade, motion.shade, move)!,
            offset: Offset(0, mix(0, blockLip)),
          ),
        ],
      ),
      child: Stack(
        children: [
          if (move < .34)
            Positioned(
              left: 16,
              top: 0,
              height: _waiting,
              child: Opacity(
                opacity: 1 - move * 3 < 0 ? 0 : 1 - move * 3,
                child: Center(
                  child: Text("Next",
                      style:
                          WorldStyle.text(15, color: const Color(0xff4B578F))),
                ),
              ),
            ),
          Positioned(
            left: mix(56, 14),
            right: 14,
            top: mix(0, 13),
            height: mix(_waiting, 58),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.question,
                  style: WorldStyle.text(mix(26, 52), color: WorldStyle.ink),
                ),
              ),
            ),
          ),
          if (move > .6)
            Positioned(
              left: 0,
              right: 0,
              top: 78,
              child: Opacity(
                opacity: (move - .6) / .4,
                child: AnswerBoxes(
                  typed: typed,
                  length: item.answer.toString().length,
                  isWrong: motion.isWrong,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
