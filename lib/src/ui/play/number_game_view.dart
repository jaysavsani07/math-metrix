import 'package:flutter/material.dart';
import 'package:mathgame/src/core/world_style.dart';
import 'package:mathgame/src/ui/app/game_provider.dart';
import 'package:mathgame/src/ui/play/number_pad.dart';
import 'package:mathgame/src/ui/play/play_stage.dart';

/// How the digits [typed] so far compare with [answer].
AnswerStatus typedStatus(String typed, int answer) {
  if (typed.isEmpty) return AnswerStatus.open;
  // Not a number yet while there is only a minus.
  if (int.tryParse(typed) == answer) return AnswerStatus.right;
  return typed.length < answer.toString().length
      ? AnswerStatus.open
      : AnswerStatus.wrong;
}

/// A game whose answer is typed on a number pad.
class NumberGameView extends StatelessWidget {
  static const Size _blockSize = Size(290, 150);

  final GameProvider game;

  /// The puzzle on the block now, and its answer.
  final String Function() question;
  final int Function() answer;
  final int Function() best;
  final ValueChanged<String> onDigit;
  final VoidCallback onClear;
  final VoidCallback onDelete;
  final VoidCallback onPause;

  const NumberGameView({
    Key? key,
    required this.game,
    required this.question,
    required this.answer,
    required this.best,
    required this.onDigit,
    required this.onClear,
    required this.onDelete,
    required this.onPause,
  }) : super(key: key);

  AnswerStatus _status() => typedStatus(game.result, answer());

  /// Runs [change], unless the right answer is already in and being counted.
  VoidCallback _unlessSolved(VoidCallback change) => () {
        if (_status() != AnswerStatus.right) change();
      };

  @override
  Widget build(BuildContext context) {
    return PlayStage(
      game: game,
      status: _status,
      best: best,
      blockSize: _blockSize,
      block: _buildBlock,
      onClearWrong: onClear,
      onPause: onPause,
      controls: NumberPad(
        onDigit: onDigit,
        onClear: _unlessSolved(onClear),
        onDelete: _unlessSolved(onDelete),
      ),
    );
  }

  Widget _buildBlock(BlockLook look) {
    final typed = game.result;
    final length = answer().toString().length;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          height: 58,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              question(),
              style: WorldStyle.text(52, color: WorldStyle.ink),
            ),
          ),
        ),
        const SizedBox(height: 8),
        AnswerBoxes(typed: typed, length: length, isWrong: look.isWrong),
      ],
    );
  }
}

/// A box for every digit of the answer, filled as the player types.
class AnswerBoxes extends StatelessWidget {
  final String typed;
  final int length;
  final bool isWrong;

  const AnswerBoxes({
    Key? key,
    required this.typed,
    required this.length,
    required this.isWrong,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: typed.isEmpty ? "No answer yet" : "Your answer $typed",
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (int i = 0; i < length; i++)
            Container(
              width: 52,
              height: 58,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: i < typed.length
                    ? (isWrong ? const Color(0xff8E1C14) : WorldStyle.ink)
                    : const Color(0x2417204A),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  width: 4,
                  color:
                      i == typed.length ? WorldStyle.ink : Colors.transparent,
                ),
              ),
              child: i < typed.length
                  ? Text(typed[i].replaceAll('-', '−'),
                      style: WorldStyle.text(36))
                  : null,
            ),
        ],
      ),
    );
  }
}
