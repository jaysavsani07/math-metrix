import 'package:flutter/material.dart';
import 'package:mathgame/src/core/app_constant.dart';
import 'package:mathgame/src/core/world_style.dart';
import 'package:mathgame/src/data/models/math_grid.dart';
import 'package:mathgame/src/ui/mathGrid/math_grid_provider.dart';
import 'package:mathgame/src/ui/play/board_tile.dart';
import 'package:mathgame/src/ui/play/play_screen.dart';
import 'package:mathgame/src/ui/play/play_stage.dart';
import 'package:tuple/tuple.dart';

class MathGridView extends StatelessWidget {
  final Tuple2<Color, Color> colorTuple;

  const MathGridView({
    Key? key,
    required this.colorTuple,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return PlayScreen<MathGridProvider>(
      create: (vsync, difficulty) =>
          MathGridProvider(vsync: vsync, difficultyType: difficulty),
      title: "Math Grid",
      howToPlay: "Tap numbers that add up to the number on the block",
      example: "18",
      reward: "Each time you make the number. Clear the board: +5",
      rewardSign: "+1",
      penalty: "Tap a number again to put it back",
      penaltySign: "5",
      solution: (game) {
        final left =
            game.currentState.listForSquare.where((e) => !e.isRemoved).length;
        return "$left ${left == 1 ? "number" : "numbers"} left";
      },
      builder: (game, best, pause) =>
          _MathGridGame(game: game, best: best, onPause: pause),
    );
  }
}

class _MathGridGame extends StatefulWidget {
  final MathGridProvider game;
  final int Function() best;
  final VoidCallback onPause;

  const _MathGridGame({
    required this.game,
    required this.best,
    required this.onPause,
  });

  @override
  State<_MathGridGame> createState() => _MathGridGameState();
}

class _MathGridGameState extends State<_MathGridGame> {
  static const double _step = 41;

  /// The numbers in the order they were tapped.
  final List<MathGridCellModel> _order = [];

  List<MathGridCellModel> get _cells => widget.game.currentState.listForSquare;

  bool get _isCleared => _cells.every((cell) => cell.isRemoved);

  void _tap(int index) {
    if (_isCleared || widget.game.timerStatus == TimerStatus.pause) return;
    final cell = _cells[index];
    _order.remove(cell);
    if (!cell.isActive) _order.add(cell);
    widget.game.checkResult(index, cell);
  }

  @override
  Widget build(BuildContext context) {
    return PlayStage(
      game: widget.game,
      status: () => _isCleared ? AnswerStatus.right : AnswerStatus.open,
      progress: () => _cells.where((cell) => cell.isRemoved).length,
      best: widget.best,
      blockSize: const Size(290, 132),
      block: (_) => _buildBlock(),
      cheer: "+1",
      boardCheer: "All clear! +5",
      onClearWrong: () {},
      onPause: widget.onPause,
      floorHeight: 403,
      controls: ListenableBuilder(
        listenable: widget.game,
        builder: (context, _) => _buildBoard(),
      ),
    );
  }

  Widget _buildBlock() {
    final target = widget.game.currentState.currentAnswer;
    final chosen =
        _order.where((e) => e.isActive && _cells.contains(e)).toList();
    final total = chosen.fold<int>(0, (sum, cell) => sum + cell.value);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text("Make", style: WorldStyle.text(26, color: WorldStyle.ink)),
            const SizedBox(width: 10),
            Text("$target", style: WorldStyle.text(60, color: WorldStyle.ink)),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: chosen.isEmpty
                ? Colors.transparent
                : (total > target ? const Color(0xffC4122F) : WorldStyle.ink),
            borderRadius: BorderRadius.circular(14),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              chosen.isEmpty
                  ? "Tap numbers below"
                  : chosen.map((cell) => cell.value).join(" + "),
              style: WorldStyle.text(25,
                  color:
                      chosen.isEmpty ? const Color(0xff5C4600) : Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBoard() {
    final cells = _cells;
    return SizedBox(
      width: _step * 9,
      height: _step * 9,
      child: Stack(
        children: [
          for (int i = 0; i < cells.length; i++)
            Positioned(
              key: ObjectKey(cells[i]),
              left: i % 9 * _step + 2,
              top: i ~/ 9 * _step,
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0x21000000),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: BoardTile(
                  text: "${cells[i].value}",
                  size: const Size(37, 35),
                  radius: 10,
                  lip: 4,
                  fontSize: 23,
                  isChosen: cells[i].isActive,
                  isGone: cells[i].isRemoved,
                  order: (i % 9 + i ~/ 9) * 22,
                  onTap: () => _tap(i),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
