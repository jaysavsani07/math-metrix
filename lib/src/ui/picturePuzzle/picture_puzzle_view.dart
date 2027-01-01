import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mathgame/src/core/world_style.dart';
import 'package:mathgame/src/data/models/picture_puzzle.dart';
import 'package:mathgame/src/ui/picturePuzzle/picture_puzzle_provider.dart';
import 'package:mathgame/src/ui/play/number_game_view.dart';
import 'package:mathgame/src/ui/play/number_pad.dart';
import 'package:mathgame/src/ui/play/play_screen.dart';
import 'package:mathgame/src/ui/play/play_stage.dart';
import 'package:tuple/tuple.dart';

class PicturePuzzleView extends StatelessWidget {
  final Tuple2<Color, Color> colorTuple;

  const PicturePuzzleView({
    Key? key,
    required this.colorTuple,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return PlayScreen<PicturePuzzleProvider>(
      create: (vsync, difficulty) =>
          PicturePuzzleProvider(vsync: vsync, difficultyType: difficulty),
      title: "Picture Puzzle",
      howToPlay: "Each picture hides a number. Find the answer of the last row",
      exampleView: _picture("apple"),
      solutionView: (game) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final entry in game.currentState.numbers.entries) ...[
            Padding(
              padding: const EdgeInsets.only(left: 11, right: 7),
              child: _picture(_nameOf(entry.key, game.index)),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 11),
              child: Text("= ${entry.value}",
                  style: WorldStyle.text(28, color: WorldStyle.ink)),
            ),
          ],
        ],
      ),
      builder: (game, best, pause) =>
          _PicturePuzzleGame(game: game, best: best, onPause: pause),
    );
  }

  /// Every puzzle shows its three shapes as pictures of the next group.
  static const List<List<String>> _groups = [
    ["apple", "banana", "grapes"],
    ["cat", "frog", "bird"],
    ["rocket", "planet", "star"],
    ["icecream", "donut", "cupcake"],
  ];

  static String _nameOf(PicturePuzzleShapeType shape, int puzzle) =>
      _groups[puzzle % _groups.length][shape.index];

  static final Map<String, Widget> _pictures = {};

  /// Kept, because the block around the pictures is built for every frame.
  static Widget _picture(String name) => _pictures[name] ??= SvgPicture.asset(
        "assets/images/pictures/$name.svg",
        width: 46,
        height: 46,
        semanticsLabel: name,
      );
}

class _PicturePuzzleGame extends StatefulWidget {
  final PicturePuzzleProvider game;
  final int Function() best;
  final VoidCallback onPause;

  const _PicturePuzzleGame({
    required this.game,
    required this.best,
    required this.onPause,
  });

  @override
  State<_PicturePuzzleGame> createState() => _PicturePuzzleGameState();
}

class _PicturePuzzleGameState extends State<_PicturePuzzleGame> {
  AnswerStatus _status() =>
      typedStatus(widget.game.result, widget.game.currentState.answer);

  VoidCallback _unlessSolved(VoidCallback change) => () {
        if (_status() != AnswerStatus.right) change();
      };

  @override
  Widget build(BuildContext context) {
    return PlayStage(
      game: widget.game,
      status: _status,
      best: widget.best,
      blockSize: const Size(350, 280),
      hasPlate: false,
      block: _buildBlock,
      solvedDelay: .95,
      cheer: "+2",
      onClearWrong: widget.game.clearResult,
      onPause: widget.onPause,
      floorHeight: 340,
      controls: NumberPad(
        onDigit: widget.game.checkGameResult,
        onClear: _unlessSolved(widget.game.clearResult),
        onDelete: _unlessSolved(widget.game.backPress),
      ),
    );
  }

  Widget _buildBlock(BlockLook look) {
    final rows = widget.game.currentState.list;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: look.face,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(color: look.shade, offset: const Offset(0, blockLip)),
        ],
      ),
      child: Column(
        children: [
          for (int i = 0; i < rows.length - 1; i++)
            Container(
              height: 56,
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: const Color(0xffFFF6D6),
                borderRadius: BorderRadius.circular(18),
              ),
              child: _buildRow(rows[i].shapeList, i, look),
            ),
          const SizedBox(height: 2),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: look.isWrong
                    ? const Color(0xff8E1C14)
                    : (look.solvedFor != null
                        ? const Color(0xff1E8A5A)
                        : WorldStyle.ink),
                borderRadius: BorderRadius.circular(22),
              ),
              child: _buildRow(rows.last.shapeList, rows.length - 1, look),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(List<PicturePuzzleShape> items, int row, BlockLook look) {
    final isLast = row == 3;
    final color = isLast ? Colors.white : WorldStyle.ink;

    return Row(
      children: [
        for (int i = 0; i < items.length - 1; i++)
          if (items[i].type == PicturePuzzleQuestionItemType.shape)
            _buildShape(items[i].picturePuzzleShapeType!, i, row, look)
          else
            SizedBox(
              width: 26,
              child: Text(schoolSigns(items[i].text),
                  textAlign: TextAlign.center,
                  style: WorldStyle.text(30, color: color)),
            ),
        Expanded(
          child: isLast
              ? _buildAnswer()
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(schoolSigns(items.last.text),
                      style: WorldStyle.text(34, color: color)),
                ),
        ),
      ],
    );
  }

  /// A picture that sways a little. In the last row it turns into its number
  /// when the puzzle is solved.
  Widget _buildShape(
      PicturePuzzleShapeType shape, int place, int row, BlockLook look) {
    final isLast = row == 3;
    final solvedFor = isLast ? look.solvedFor : null;
    final turn = solvedFor == null
        ? 0.0
        : ((solvedFor - place * .07) / .26).clamp(0.0, 1.0);
    final isNumber = turn >= .5;

    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.diagonal3Values(max(.02, (1 - 2 * turn).abs()), 1, 1)
        ..rotateZ(look.seconds == 0 || turn > 0
            ? 0
            : sin(look.seconds * 2.4 + place * 1.3 + row * 2) * .087),
      child: Container(
        width: 46,
        height: isLast ? 50 : 46,
        alignment: Alignment.center,
        decoration: isLast
            ? BoxDecoration(
                color: const Color(0xffFFF6D6),
                borderRadius: BorderRadius.circular(14),
              )
            : null,
        child: isNumber
            ? FittedBox(
                fit: BoxFit.scaleDown,
                child: Text("${widget.game.currentState.numbers[shape]}",
                    style: WorldStyle.text(32, color: WorldStyle.ink)),
              )
            : PicturePuzzleView._picture(
                PicturePuzzleView._nameOf(shape, widget.game.index)),
      ),
    );
  }

  Widget _buildAnswer() {
    final typed = widget.game.result;
    final length = widget.game.currentState.answer.toString().length;
    final width = min(44.0, (92 - (length - 1) * 4) / length);

    return Semantics(
      label: typed.isEmpty ? "No answer yet" : "Your answer $typed",
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (int i = 0; i < length; i++)
            Container(
              width: width,
              height: 54,
              margin: EdgeInsets.only(left: i == 0 ? 0 : 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: i < typed.length
                    ? WorldStyle.white
                    : const Color(0x33FFFFFF),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  width: 3,
                  color: i == typed.length
                      ? WorldStyle.yellow
                      : Colors.transparent,
                ),
              ),
              child: i < typed.length
                  ? Text(typed[i],
                      style: WorldStyle.text(min(36, width * 1.1),
                          color: WorldStyle.ink))
                  : null,
            ),
        ],
      ),
    );
  }
}
