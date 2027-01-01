import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mathgame/src/core/app_constant.dart';
import 'package:mathgame/src/core/world_style.dart';
import 'package:mathgame/src/ui/app/game_provider.dart';
import 'package:mathgame/src/ui/common/game_stage.dart';
import 'package:mathgame/src/ui/play/play_stage.dart';

/// A sum with a gap in it.
class GapSum {
  final String before;
  final String after;

  /// The number under a root sign at the start, if any.
  final String? root;

  const GapSum(this.before, this.after, {this.root});
}

/// A game with a gap in the sum and four tiles to fill it. The chosen tile
/// flies up into the gap.
class ChoiceGameView extends StatefulWidget {
  final GameProvider game;
  final GapSum Function() sum;

  /// The four answers, as the game knows them.
  final List<String> Function() choices;
  final bool Function(String choice) isRight;
  final int Function() best;
  final ValueChanged<String> onChoice;
  final VoidCallback onClear;
  final VoidCallback onPause;

  /// Colours of the four tiles; white when left out.
  final List<WorldStyle>? tileStyles;

  const ChoiceGameView({
    Key? key,
    required this.game,
    required this.sum,
    required this.choices,
    required this.isRight,
    required this.best,
    required this.onChoice,
    required this.onClear,
    required this.onPause,
    this.tileStyles,
  }) : super(key: key);

  @override
  State<ChoiceGameView> createState() => _ChoiceGameViewState();
}

class _ChoiceGameViewState extends State<ChoiceGameView> {
  static const double _flySeconds = .17;

  final GlobalKey _gap = GlobalKey();

  AnswerStatus _status() {
    final chosen = widget.game.result;
    if (chosen.isEmpty) return AnswerStatus.open;
    return widget.isRight(chosen) ? AnswerStatus.right : AnswerStatus.wrong;
  }

  @override
  Widget build(BuildContext context) {
    return PlayStage(
      game: widget.game,
      status: _status,
      best: widget.best,
      blockSize: const Size(350, 130),
      block: _buildBlock,
      answerDelay: _flySeconds,
      onClearWrong: widget.onClear,
      onPause: widget.onPause,
      controls: ListenableBuilder(
        listenable: widget.game,
        builder: (context, _) => _ChoiceTiles(
          choices: widget.choices(),
          styles: widget.tileStyles,
          chosen: widget.game.result,
          target: _gap,
          duration: Duration(milliseconds: (_flySeconds * 1000).round()),
          onChoice: (choice) {
            // One answer at a time, and none while the game waits.
            if (widget.game.result.isNotEmpty ||
                widget.game.timerStatus == TimerStatus.pause) return;
            HapticFeedback.selectionClick();
            widget.onChoice(choice);
          },
        ),
      ),
    );
  }

  Widget _buildBlock(BlockLook look) {
    final sum = widget.sum();
    final style = WorldStyle.text(50, color: WorldStyle.ink);

    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (sum.root != null) ...[
              _RootSign(number: sum.root!),
              const SizedBox(width: 12),
            ],
            if (sum.before.isNotEmpty) Text(sum.before, style: style),
            Container(
              key: _gap,
              // Grows with a long number, but is never smaller than this.
              constraints: const BoxConstraints(minWidth: 62),
              height: 66,
              margin: const EdgeInsets.symmetric(horizontal: 9),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: look.isWrong ? const Color(0xff8E1C14) : WorldStyle.ink,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                look.isAnswered ? schoolSigns(widget.game.result) : "?",
                semanticsLabel: look.isAnswered ? null : "missing",
                style: WorldStyle.text(46),
              ),
            ),
            if (sum.after.isNotEmpty) Text(sum.after, style: style),
          ],
        ),
      ),
    );
  }
}

/// A number under a root sign, in strokes as thick as the digits.
class _RootSign extends StatelessWidget {
  final String number;

  const _RootSign({required this.number});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: const _RootPainter(),
      child: Container(
        height: 72,
        padding: const EdgeInsets.only(left: 38, right: 5, top: 9),
        alignment: Alignment.center,
        child: Text(number,
            semanticsLabel: "Square root of $number",
            style: WorldStyle.text(54, color: WorldStyle.ink)),
      ),
    );
  }
}

class _RootPainter extends CustomPainter {
  const _RootPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..moveTo(4, size.height * .6)
        ..lineTo(12, size.height * .54)
        ..lineTo(20, size.height - 4)
        ..lineTo(33, 4)
        ..lineTo(size.width - 2, 4),
      Paint()
        ..color = WorldStyle.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_RootPainter oldDelegate) => false;
}

class _ChoiceTiles extends StatefulWidget {
  final List<String> choices;
  final List<WorldStyle>? styles;

  /// The answer given to this sum, or empty.
  final String chosen;

  /// Where the chosen tile flies to.
  final GlobalKey target;
  final Duration duration;
  final ValueChanged<String> onChoice;

  const _ChoiceTiles({
    required this.choices,
    required this.styles,
    required this.chosen,
    required this.target,
    required this.duration,
    required this.onChoice,
  });

  @override
  State<_ChoiceTiles> createState() => _ChoiceTilesState();
}

class _ChoiceTilesState extends State<_ChoiceTiles>
    with SingleTickerProviderStateMixin {
  static const Size _tileSize = Size(171, 136);
  static const double _lip = 13;
  static const double _gap = 8;
  static const WorldStyle _white = WorldStyle(
    background: WorldStyle.white,
    shade: WorldStyle.whiteShade,
    block: WorldStyle.white,
    blockShade: WorldStyle.whiteShade,
  );

  late final AnimationController _flight =
      AnimationController(vsync: this, duration: widget.duration);
  final List<GlobalKey> _tiles = List.generate(4, (_) => GlobalKey());
  Offset _way = Offset.zero;

  @override
  void didUpdateWidget(_ChoiceTiles oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.chosen.isEmpty) {
      _flight.value = 0;
    } else if (oldWidget.chosen.isEmpty) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _flight.value = 1;
      } else {
        _flight.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _flight.dispose();
    super.dispose();
  }

  void _choose(int index) {
    if (widget.chosen.isNotEmpty) return;
    // Measured now, because the block may be replaced once the game answers.
    final tile = _tiles[index].currentContext?.findRenderObject();
    final target = widget.target.currentContext?.findRenderObject();
    if (tile is RenderBox && target is RenderBox) {
      final end = tile
          .globalToLocal(target.localToGlobal(target.size.center(Offset.zero)));
      _way = end - tile.size.center(Offset.zero);
    }
    widget.onChoice(widget.choices[index]);
  }

  @override
  Widget build(BuildContext context) {
    final chosen =
        widget.chosen.isEmpty ? -1 : widget.choices.indexOf(widget.chosen);
    // The flying tile is painted last, so it passes over the others.
    final order = [
      for (int i = 0; i < 4; i++)
        if (i != chosen) i,
      if (chosen >= 0) chosen,
    ];

    return SizedBox(
      width: _tileSize.width * 2 + _gap,
      height: (_tileSize.height + _lip) * 2 + _gap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final i in order)
            Positioned(
              key: ValueKey(i),
              left: i.isEven ? 0 : _tileSize.width + _gap,
              top: i < 2 ? 0 : _tileSize.height + _lip + _gap,
              child: SizedBox(
                key: _tiles[i],
                child: AnimatedBuilder(
                  animation: _flight,
                  child: _buildTile(i),
                  builder: (context, child) {
                    final u = i == chosen
                        ? Curves.easeOut.transform(_flight.value)
                        : 0.0;
                    return Opacity(
                      opacity: i == chosen
                          ? (_flight.isCompleted ? 0 : 1)
                          : (chosen >= 0 ? .55 : 1),
                      child: Transform.translate(
                        offset: _way * u,
                        child:
                            Transform.scale(scale: 1 - .68 * u, child: child),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTile(int i) {
    final choice = widget.choices[i];
    return GameBlock(
      style: widget.styles?[i] ?? _white,
      size: _tileSize,
      radius: 36,
      lip: _lip,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      label: _spoken[choice] ?? choice,
      onTap: () => _choose(i),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            schoolSigns(choice),
            style: WorldStyle.text(widget.styles == null ? 68 : 92,
                color: WorldStyle.ink),
          ),
        ),
      ),
    );
  }

  static const Map<String, String> _spoken = {
    "+": "plus",
    "-": "minus",
    "*": "times",
    "/": "divided by",
  };
}
