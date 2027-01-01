import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mathgame/src/core/app_constant.dart';
import 'package:mathgame/src/core/game_sound.dart';
import 'package:mathgame/src/core/world_style.dart';
import 'package:mathgame/src/ui/common/top_button.dart';
import 'package:mathgame/src/ui/common/trophy_badge.dart';
import 'package:mathgame/src/ui/app/game_provider.dart';
import 'package:mathgame/src/ui/app/time_provider.dart';
import 'package:mathgame/src/ui/common/game_stage.dart';
import 'package:mathgame/src/ui/dashboard/game_background.dart';

/// Colours that warm up as the player gets more answers right in a row.
class _Heat {
  final Color background;
  final Color floor;

  const _Heat(this.background, this.floor);

  static const List<_Heat> steps = [
    _Heat(Color(0xff2456D6), Color(0xff1B44B4)),
    _Heat(Color(0xff5B35D5), Color(0xff4526AE)),
    _Heat(Color(0xff8E2CC9), Color(0xff6F1FA0)),
    _Heat(Color(0xffC2218F), Color(0xff9A1870)),
    _Heat(Color(0xffD12F45), Color(0xffA82236)),
  ];

  static _Heat of(int streak) => steps[min(streak ~/ 2, steps.length - 1)];
}

/// How far the lower edge of a block sticks out.
const double blockLip = 12;

/// Where the player is with the puzzle on the block.
enum AnswerStatus { open, right, wrong }

/// How the block looks at this moment.
class BlockLook {
  /// The answer has arrived on the block and can be shown there.
  final bool isAnswered;
  final bool isWrong;

  /// Seconds since the puzzle was solved, or null while it is not. Endless when
  /// the player has asked for less movement.
  final double? solvedFor;

  /// A running clock for small movements, still when the player wants that.
  final double seconds;

  /// The colours of the block, for one that draws its own shape.
  final Color face;
  final Color shade;

  const BlockLook({
    required this.isAnswered,
    required this.isWrong,
    required this.solvedFor,
    required this.seconds,
    required this.face,
    required this.shade,
  });
}

/// Where a queue of puzzles is in its movement.
class QueueMotion {
  /// Seconds since the front puzzle was solved or the game began. Endless when
  /// the player has asked for less movement.
  final double seconds;

  /// The front puzzle is solved, but the game has yet to move to the next one.
  final bool isSolved;

  /// The movement follows a right answer.
  final bool isAfterAnswer;
  final bool isWrong;
  final Color face;
  final Color shade;

  const QueueMotion({
    required this.seconds,
    required this.isSolved,
    required this.isAfterAnswer,
    required this.isWrong,
    required this.face,
    required this.shade,
  });
}

/// The play screen of a game: a puzzle on a block that falls as the time of
/// [game] runs out and breaks when it is solved, above the [controls].
///
/// This only shows the game: scoring, time and puzzles stay in the provider.
class PlayStage extends StatefulWidget {
  final GameProvider game;
  final AnswerStatus Function() status;
  final int Function() best;
  final Size blockSize;
  final Widget Function(BlockLook look)? block;

  /// Whether [block] lies on the usual rounded block. Without it, the puzzle
  /// draws its own shape.
  final bool hasPlate;

  /// Takes the place of [block] in a game with one long clock. It draws the
  /// front block itself, at the size of [blockSize], and the ones waiting in
  /// the [spaceAbove] it.
  final Widget Function(QueueMotion motion)? queue;
  final double spaceAbove;

  /// On the floor, 24 below its edge. The floor is [floorHeight] high.
  final Widget controls;
  final double floorHeight;

  /// How much of the board now in play is done, in a game where one puzzle is
  /// solved piece by piece. Each step up is a right answer.
  final int Function()? progress;

  /// Whether solving a puzzle fills the clock again.
  final bool restartsClock;

  /// Shown after a right answer, until the player is on a streak.
  final String cheer;

  /// Shown when a whole board is done.
  final String? boardCheer;

  /// Seconds an answer needs to travel from the controls to the block.
  final double answerDelay;

  /// Seconds the solved puzzle can be seen before it breaks. The game has to
  /// wait at least this long with its next puzzle.
  final double solvedDelay;

  /// Takes a wrong answer away again, a moment after it was given.
  final VoidCallback onClearWrong;
  final VoidCallback onPause;

  const PlayStage({
    Key? key,
    required this.game,
    required this.status,
    required this.best,
    required this.blockSize,
    this.block,
    this.queue,
    this.spaceAbove = 0,
    required this.controls,
    required this.onClearWrong,
    required this.onPause,
    this.hasPlate = true,
    this.answerDelay = 0,
    this.solvedDelay = 0,
    this.floorHeight = 350,
    this.progress,
    this.restartsClock = true,
    this.cheer = "+1",
    this.boardCheer,
  })  : assert((block == null) != (queue == null)),
        super(key: key);

  @override
  State<PlayStage> createState() => _PlayStageState();
}

class _PlayStageState extends State<PlayStage>
    with SingleTickerProviderStateMixin, GameClock {
  static const double _blockLip = blockLip;
  static const double _hudHeight = 74;

  GameProvider get _game => widget.game;
  Size get _blockSize => widget.blockSize;
  bool get _isQueue => widget.queue != null;
  double get _blockTop => _hudHeight + widget.spaceAbove;

  int _index = 0;
  int _streak = 0;
  int _progress = 0;

  /// The block stays where it is after the last right answer.
  bool _staysPut = false;
  bool _isBoardDone = false;
  bool _isSolved = false;
  bool _isWrong = false;
  Timer? _wrongTimer;

  // Moments on the clock; far in the past means "not lately".
  double _newAt = 0;
  double _solvedAt = -9;
  double _answeredAt = -9;
  double _wrongAt = -9;
  double _lostAt = -9;

  double _movedAt = 0;

  double _solvedHeight = 0;

  /// The time a right answer gave back, which the queue rises by smoothly.
  double _gain = 0;
  final List<_Piece> _pieces = [];
  final Random _random = Random();

  @override
  int get blockCount => 0;

  @override
  void initState() {
    super.initState();
    _game.addListener(_onGameChanged);
  }

  @override
  void dispose() {
    _wrongTimer?.cancel();
    _game.removeListener(_onGameChanged);
    super.dispose();
  }

  /// Works out what just happened from the state of the game.
  void _onGameChanged() {
    setState(() {
      if (_game.index != _index ||
          (_game.result.isEmpty &&
              _isSolved &&
              widget.status() != AnswerStatus.right)) {
        if (_game.index == 0) {
          _streak = 0;
          _movedAt = seconds.value;
          _gain = 0;
        } else if (_isSolved && _isQueue) {
          final passed = (seconds.value - _solvedAt) / _game.totalTime;
          _gain = (_game.animation.value - _solvedHeight + passed)
              .clamp(0.0, TimeProvider.bonus)
              .toDouble();
        }
        _index = _game.index;
        _isSolved = false;
        _isWrong = false;
        _newAt = seconds.value;
        _progress = 0;
      }

      final progress = widget.progress?.call() ?? 0;
      if (progress < _progress) {
        // The player started again on the same board number.
        _streak = 0;
        _newAt = seconds.value;
      } else if (progress > _progress &&
          widget.status() != AnswerStatus.right) {
        _solve();
        _isSolved = false;
        _staysPut = true;
        // Only a solved puzzle is shown for a while; a part cheers at once.
        _solvedAt = _movedAt = _answeredAt;
        // A puzzle without a plate is still being filled in, so it lies still.
        if (widget.hasPlate) _newAt = _solvedAt;
      }
      _progress = progress;

      switch (widget.status()) {
        case AnswerStatus.right:
          if (!_isSolved) _solve();
          break;
        case AnswerStatus.wrong:
          if (!_isWrong) _miss();
          break;
        case AnswerStatus.open:
          _isWrong = false;
          break;
      }
    });
  }

  void _solve() {
    HapticFeedback.lightImpact();
    _isSolved = true;
    _isWrong = false;
    _staysPut = !widget.restartsClock;
    _isBoardDone =
        widget.boardCheer != null && widget.status() == AnswerStatus.right;
    _streak++;
    _answeredAt = seconds.value;
    _solvedAt = _answeredAt + widget.answerDelay + widget.solvedDelay;
    _movedAt = _solvedAt;
    _solvedHeight = _game.animation.value;
    _pieces.clear();
    if (isStill) return;
    const colors = [WorldStyle.white, WorldStyle.yellow, WorldStyle.mint];
    for (int i = 0; i < 26; i++) {
      final angle = i / 26 * 2 * pi + _random.nextDouble() * .3;
      final speed = 120 + _random.nextDouble() * 190;
      _pieces.add(_Piece(
        Offset(cos(angle), sin(angle)) * speed,
        14 + _random.nextDouble() * 26,
        colors[i % 3],
      ));
    }
  }

  void _miss() {
    HapticFeedback.mediumImpact();
    _isWrong = true;
    _streak = 0;
    _wrongAt = seconds.value + widget.answerDelay;
    // The game takes the point off right after this.
    if (_game.currentScore > 0 &&
        KeyUtil.getScoreMinusUtil(_game.gameCategoryType) != 0) {
      _lostAt = _wrongAt;
    }
    // The wrong answer goes away by itself, so nobody has to delete it.
    _wrongTimer?.cancel();
    _wrongTimer = Timer(
        Duration(milliseconds: 380 + (widget.answerDelay * 1000).round()), () {
      if (!mounted || !_isWrong) return;
      widget.onClearWrong();
      _onGameChanged();
    });
  }

  /// Whether [moment], which may still be coming, is behind us.
  bool _isPast(double moment) => isStill || seconds.value >= moment;

  /// 0..1 over [length] seconds since [moment].
  double _since(double moment, double length) =>
      isStill ? 1 : ((seconds.value - moment) / length).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final heat = _Heat.of(_streak);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: heat.floor,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: heat.background,
        body: Stack(
          fit: StackFit.expand,
          children: [
            GameBackground(
              color: heat.background,
              hillColor: heat.floor,
              hillHeight: 1,
              seconds: isStill ? null : seconds,
            ),
            SafeArea(
              child: MediaQuery.withNoTextScaling(
                child: LayoutBuilder(builder: (context, constraints) {
                  // Everything is laid out for a 390 x 770 screen or larger,
                  // and scaled as a whole to fit the real one.
                  final scale = min(
                      constraints.maxWidth / 390, constraints.maxHeight / 770);
                  final size = constraints.biggest / scale;
                  return FittedBox(
                    child: SizedBox.fromSize(
                      size: size,
                      child: _buildGame(size, heat),
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGame(Size size, _Heat heat) {
    final floorTop = size.height - widget.floorHeight;
    final fall = floorTop - _blockTop - _blockSize.height - _blockLip;
    final moving = Listenable.merge([seconds, _game.animation]);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Always in the tree, so the widgets after it keep their state.
        Positioned(
          left: 0,
          right: 0,
          top: floorTop - 210,
          child: ExcludeSemantics(
            child: Text(
              _streak > 1 ? "×$_streak" : "",
              textAlign: TextAlign.center,
              style: WorldStyle.text(180, color: const Color(0x3DFFFFFF)),
            ),
          ),
        ),
        // A warm light rises from the floor when time is nearly up.
        Positioned(
          left: -size.width,
          right: -size.width,
          top: floorTop - 190,
          height: 230,
          child: AnimatedBuilder(
            animation: moving,
            builder: (context, child) => Opacity(
              opacity: _isLow
                  ? (isStill ? 1 : .65 + .35 * sin(seconds.value / .07))
                  : 0,
              child: child,
            ),
            child: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00FFBE3C), Color(0xBFFFBE3C)],
                ),
              ),
            ),
          ),
        ),
        // Runs on below the safe area, to the edge of the screen.
        Positioned(
          left: -size.width,
          right: -size.width,
          top: floorTop,
          bottom: -300,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 450),
            margin: EdgeInsets.symmetric(horizontal: size.width),
            decoration: BoxDecoration(
              color: heat.floor,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(38)),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: floorTop - 6,
          child: Center(
            child: AnimatedBuilder(
              animation: _game.animation,
              builder: (context, _) {
                final near = 1 - _game.animation.value;
                return Container(
                  width: 90 + near * 190,
                  height: 12,
                  decoration: ShapeDecoration(
                    color: Colors.black.withValues(alpha: .12 + near * .3),
                    shape: const OvalBorder(),
                  ),
                );
              },
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _BurstPainter(
                pieces: _pieces,
                clock: seconds,
                startedAt: _solvedAt,
                centre: Offset(
                    size.width / 2,
                    _blockTop +
                        (1 - _solvedHeight) * fall +
                        _blockSize.height / 2),
              ),
            ),
          ),
        ),
        Positioned(
          left: (size.width - _blockSize.width) / 2,
          top: _blockTop,
          child: AnimatedBuilder(
            animation: moving,
            builder: (context, _) {
              // Without movement it is seen until the next puzzle comes.
              final isSeen = isStill && widget.solvedDelay > 0;
              if (!_isQueue && _isSolved && !isSeen && _isPast(_solvedAt)) {
                return const SizedBox.shrink();
              }
              final pop = _since(_newAt, .22);
              final shake = _since(_wrongAt, .35);
              final rise = _isQueue ? _gain * (1 - _since(_newAt, .25)) : 0;
              return Transform.translate(
                offset: Offset(
                  shake < 1 ? sin(shake * 19) * 12 * (1 - shake) : 0,
                  (1 - _game.animation.value + rise) * fall,
                ),
                child: _isQueue
                    ? _buildBlock()
                    : Transform.scale(
                        scale: .6 + .4 * pop + sin(pop * pi) * .12,
                        child: _buildBlock(),
                      ),
              );
            },
          ),
        ),
        // Above the block, because an answer may fly up to it from here.
        Positioned(
          left: 0,
          right: 0,
          top: floorTop + 24,
          child: Center(child: RepaintBoundary(child: widget.controls)),
        ),
        _buildPraise(size, fall),
        _buildHud(),
      ],
    );
  }

  bool get _isLow => _game.animation.value < .3 && (_isQueue || !_isSolved);

  Widget _buildBlock() {
    final isWrong = _isWrong && _isPast(_wrongAt);
    final face = isWrong
        ? const Color(0xffF2405A)
        : (_isLow ? const Color(0xffFF8A70) : WorldStyle.yellow);
    final shade = isWrong
        ? const Color(0xff8E1A2B)
        : (_isLow ? WorldStyle.coralShade : WorldStyle.yellowShade);

    final queue = widget.queue;
    if (queue != null) {
      return queue(QueueMotion(
        seconds: isStill ? double.infinity : seconds.value - _movedAt,
        isSolved: _isSolved,
        isAfterAnswer: _streak > 0,
        isWrong: isWrong,
        face: face,
        shade: shade,
      ));
    }

    final block = widget.block!(BlockLook(
      isAnswered: isWrong || (_isSolved && _isPast(_solvedAt)),
      isWrong: isWrong,
      solvedFor: !_isSolved
          ? null
          : (isStill ? double.infinity : seconds.value - _answeredAt),
      seconds: isStill ? 0 : seconds.value,
      face: face,
      shade: shade,
    ));
    if (!widget.hasPlate) {
      return Padding(
        padding: const EdgeInsets.only(bottom: _blockLip),
        child: SizedBox.fromSize(size: _blockSize, child: block),
      );
    }

    return RepaintBoundary(
      child: Container(
        width: _blockSize.width,
        height: _blockSize.height,
        margin: const EdgeInsets.only(bottom: _blockLip),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: face,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(color: shade, offset: const Offset(0, _blockLip)),
          ],
        ),
        child: block,
      ),
    );
  }

  Widget _buildPraise(Size size, double fall) {
    final word = _isBoardDone
        ? widget.boardCheer!
        : _streak >= 10
            ? "Unstoppable!"
            : _streak >= 7
                ? "Amazing!"
                : _streak >= 5
                    ? "Great!"
                    : _streak >= 3
                        ? "Nice!"
                        : widget.cheer;
    final block = _blockTop + (1 - _solvedHeight) * fall;
    final double top;
    if (_staysPut) {
      // Under the block, or over it when the floor is too near.
      final under = block + _blockSize.height + _blockLip + 30;
      top = under + 46 <= size.height - widget.floorHeight + 34
          ? under
          : block - (_isQueue ? 105 : 50);
    } else {
      // Kept below the next block, which appears at the top.
      top = max(block + 60, _blockTop + _blockSize.height + 34);
    }

    return Positioned(
      left: 0,
      right: 0,
      top: top,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: seconds,
          builder: (context, child) {
            final u = _since(_solvedAt, .85);
            // A wrong answer right after a right one ends the cheering.
            if (u == 1 || _streak == 0 || !_isPast(_solvedAt)) {
              return const SizedBox.shrink();
            }
            return Opacity(
              opacity: 1 - max(0, (u - .6) / .4),
              child: Transform.translate(
                offset: Offset(0, -30 * u),
                child: Transform.scale(scale: min(1, .5 + u * 4), child: child),
              ),
            );
          },
          child: Center(child: OutlinedText(word, 46)),
        ),
      ),
    );
  }

  Widget _buildHud() {
    final score = _game.currentScore.toInt();
    final best = widget.best();
    return Positioned(
      left: 0,
      right: 0,
      top: 0,
      height: 64,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 16,
            child: TopButton.pause(
              onTap: () {
                GameSound.instance.play(GameEffect.tap);
                widget.onPause();
              },
            ),
          ),
          Text("$score",
              semanticsLabel: "Score $score", style: WorldStyle.text(52)),
          Align(
            alignment: const Alignment(.36, 0),
            child: ExcludeSemantics(
              child: AnimatedBuilder(
                animation: seconds,
                builder: (context, child) {
                  final u = _isPast(_lostAt) ? _since(_lostAt, .9) : 1.0;
                  return Opacity(
                    opacity: 1 - u,
                    child: Transform.translate(
                        offset: Offset(0, 26 * u), child: child),
                  );
                },
                child: const OutlinedText("−1", 30),
              ),
            ),
          ),
          Positioned(
            right: 16,
            child: TrophyBadge.best(
              score: max(best, score),
              // A first game has no older score to beat.
              isRecord: best > 0 && score > best,
            ),
          ),
        ],
      ),
    );
  }
}

/// The signs of [sum] as they are written at school.
String schoolSigns(String sum) =>
    sum.replaceAll('*', '×').replaceAll('/', '÷').replaceAll('-', '−');

/// Coloured text with a dark edge, readable on every colour.
class OutlinedText extends StatelessWidget {
  final String text;
  final double size;
  final Color color;

  const OutlinedText(this.text, this.size,
      {Key? key, this.color = WorldStyle.yellow})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final style = WorldStyle.text(size, color: color);
    return Stack(
      children: [
        ExcludeSemantics(
          child: Text(
            text,
            // A style cannot have both a colour and a foreground paint.
            style: TextStyle(
              fontFamily: style.fontFamily,
              fontVariations: style.fontVariations,
              fontSize: style.fontSize,
              height: style.height,
              letterSpacing: style.letterSpacing,
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = size * .22
                ..strokeJoin = StrokeJoin.round
                ..color = WorldStyle.ink,
            ),
          ),
        ),
        Text(text, style: style),
      ],
    );
  }
}

class _Piece {
  final Offset speed;
  final double size;
  final Color color;

  const _Piece(this.speed, this.size, this.color);
}

/// The solved block flying apart, with a ring growing behind it.
class _BurstPainter extends CustomPainter {
  final List<_Piece> pieces;
  final ValueNotifier<double> clock;
  final double startedAt;
  final Offset centre;

  _BurstPainter({
    required this.pieces,
    required this.clock,
    required this.startedAt,
    required this.centre,
  }) : super(repaint: clock);

  @override
  void paint(Canvas canvas, Size size) {
    final u = (clock.value - startedAt) / .7;
    if (pieces.isEmpty || u < 0 || u >= 1) return;

    canvas.drawCircle(
      centre,
      30 + 200 * u,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..color = Colors.white.withValues(alpha: (1 - u) * .6),
    );
    for (final piece in pieces) {
      canvas.save();
      canvas.translate(centre.dx + piece.speed.dx * u,
          centre.dy + piece.speed.dy * u + 160 * u * u);
      canvas.rotate(u * 4.5);
      canvas.scale(1 - u);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset.zero, width: piece.size, height: piece.size),
          const Radius.circular(6),
        ),
        Paint()..color = piece.color,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_BurstPainter oldDelegate) => true;
}
