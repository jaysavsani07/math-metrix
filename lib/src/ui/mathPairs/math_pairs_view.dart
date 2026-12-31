import 'package:flutter/material.dart';
import 'package:mathgame/src/core/app_constant.dart';
import 'package:mathgame/src/core/world_style.dart';
import 'package:mathgame/src/data/models/math_pairs.dart';
import 'package:mathgame/src/ui/mathPairs/math_pairs_provider.dart';
import 'package:mathgame/src/ui/play/board_tile.dart';
import 'package:mathgame/src/ui/play/play_screen.dart';
import 'package:mathgame/src/ui/play/play_stage.dart';
import 'package:tuple/tuple.dart';

class MathPairsView extends StatelessWidget {
  final Tuple2<Color, Color> colorTuple;

  const MathPairsView({
    Key? key,
    required this.colorTuple,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return PlayScreen<MathPairsProvider>(
      create: (vsync, difficulty) =>
          MathPairsProvider(vsync: vsync, difficultyType: difficulty),
      title: "Mathematical pairs",
      howToPlay: "Match each sum with its answer",
      example: "=",
      reward: "Right pair, and +5 when all are gone",
      rewardSign: "+1",
      penalty: "Wrong pair",
      solution: (game) {
        final left =
            game.currentState.list.where((e) => e.isVisible).length ~/ 2;
        return "$left ${left == 1 ? "pair" : "pairs"} left";
      },
      builder: (game, best, pause) =>
          _MathPairsGame(game: game, best: best, onPause: pause),
    );
  }
}

class _MathPairsGame extends StatefulWidget {
  final MathPairsProvider game;
  final int Function() best;
  final VoidCallback onPause;

  const _MathPairsGame({
    required this.game,
    required this.best,
    required this.onPause,
  });

  @override
  State<_MathPairsGame> createState() => _MathPairsGameState();
}

class _MathPairsGameState extends State<_MathPairsGame> {
  /// Two cards that do not belong together, shown for a moment. The game has
  /// already put them back.
  List<Pair> _wrong = const [];

  List<Pair> get _cards => widget.game.currentState.list;

  bool get _isCleared => _cards.every((card) => !card.isVisible);

  static bool _isSum(Pair card) => card.text.contains(" ");

  AnswerStatus _status() {
    if (_isCleared) return AnswerStatus.right;
    return _wrong.isEmpty ? AnswerStatus.open : AnswerStatus.wrong;
  }

  void _tap(int index) {
    if (_isCleared || widget.game.timerStatus == TimerStatus.pause) return;
    final first = widget.game.first;
    final card = _cards[index];
    final isWrong =
        first >= 0 && first != index && _cards[first].uid != card.uid;
    setState(() => _wrong = isWrong ? [_cards[first], card] : const []);
    widget.game.checkResult(card, index);
  }

  @override
  Widget build(BuildContext context) {
    return PlayStage(
      game: widget.game,
      status: _status,
      progress: () => _cards.where((card) => !card.isVisible).length,
      best: widget.best,
      blockSize: const Size(344, 122),
      block: _buildBlock,
      boardCheer: "All clear! +5",
      onClearWrong: () => setState(() => _wrong = const []),
      onPause: widget.onPause,
      controls: ListenableBuilder(
        listenable: widget.game,
        builder: (context, _) => _buildBoard(),
      ),
    );
  }

  Widget _buildBlock(BlockLook look) {
    final chosen = _wrong.isNotEmpty
        ? _wrong
        : _cards.where((card) => card.isActive && card.isVisible).toList();
    Pair? sum;
    Pair? answer;
    for (final card in chosen) {
      // Two of a kind still take a place each.
      if (_isSum(card) ? sum == null : answer != null) {
        sum = card;
      } else {
        answer = card;
      }
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildPlace(sum, 158, look),
        const SizedBox(width: 10),
        Text("=", style: WorldStyle.text(44, color: WorldStyle.ink)),
        const SizedBox(width: 10),
        _buildPlace(answer, 104, look),
      ],
    );
  }

  Widget _buildPlace(Pair? card, double width, BlockLook look) {
    return CustomPaint(
      painter: card == null ? const _DashPainter() : null,
      child: Container(
        width: width,
        height: 78,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: card == null
              ? const Color(0x1F17204A)
              : (look.isWrong ? const Color(0xff8E1C14) : WorldStyle.ink),
          borderRadius: BorderRadius.circular(20),
        ),
        child: card == null
            ? null
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(schoolSigns(card.text), style: WorldStyle.text(40)),
              ),
      ),
    );
  }

  Widget _buildBoard() {
    final cards = _cards;
    final isBig = cards.length > 12;
    final height = isBig ? 42.0 : 64.0;
    final lip = isBig ? 6.0 : 9.0;
    final step = isBig ? 52.0 : 78.0;

    return SizedBox(
      width: 354,
      height: step * (cards.length / 3).ceil(),
      child: Stack(
        children: [
          for (int i = 0; i < cards.length; i++)
            Positioned(
              key: ObjectKey(cards[i]),
              left: i % 3 * 122,
              top: i ~/ 3 * step,
              child: BoardTile(
                text: schoolSigns(cards[i].text),
                size: Size(110, height),
                radius: isBig ? 16 : 22,
                lip: lip,
                fontSize: isBig ? 26 : (_isSum(cards[i]) ? 29 : 38),
                face: _isSum(cards[i]) ? WorldStyle.white : WorldStyle.mint,
                shade: _isSum(cards[i])
                    ? WorldStyle.whiteShade
                    : WorldStyle.mintShade,
                isChosen: cards[i].isActive,
                isWrong: _wrong.any((card) => identical(card, cards[i])),
                isGone: !cards[i].isVisible,
                order: (i % 3 + i ~/ 3) * 45,
                onTap: () => _tap(i),
              ),
            ),
        ],
      ),
    );
  }
}

/// The dashed edge of an empty place.
class _DashPainter extends CustomPainter {
  const _DashPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x8017204A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    final edge = Path()
      ..addRRect(RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(2), const Radius.circular(18)));
    for (final line in edge.computeMetrics()) {
      final count = (line.length / 16).round();
      final step = line.length / count;
      for (int i = 0; i < count; i++) {
        canvas.drawPath(line.extractPath(i * step, (i + .6) * step), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashPainter oldDelegate) => false;
}
