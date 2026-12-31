import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mathgame/src/core/app_constant.dart';
import 'package:mathgame/src/core/game_sound.dart';
import 'package:mathgame/src/core/world_style.dart';
import 'package:mathgame/src/data/models/magic_triangle.dart';
import 'package:mathgame/src/ui/magicTriangle/magic_triangle_provider.dart';
import 'package:mathgame/src/ui/play/play_screen.dart';
import 'package:mathgame/src/ui/play/play_stage.dart';
import 'package:tuple/tuple.dart';

class MagicTriangleView extends StatelessWidget {
  final Tuple2<Color, Color> colorTuple;

  const MagicTriangleView({
    Key? key,
    required this.colorTuple,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return PlayScreen<MagicTriangleProvider>(
      create: (vsync, difficulty) =>
          MagicTriangleProvider(vsync: vsync, difficultyType: difficulty),
      title: "Magic triangle",
      howToPlay: "Place the numbers so that every side adds up to 9",
      example: "9",
      reward: "All three sides are right",
      penalty: "Tap a number again to put it back",
      penaltySign: "4",
      solution: (game) {
        final numbers = game.currentState.solve();
        return MagicTriangle.sides
            .map((side) => side.map((place) => numbers[place]).join(" + "))
            .join(",  ");
      },
      builder: (game, best, pause) =>
          _MagicTriangleGame(game: game, best: best, onPause: pause),
    );
  }
}

class _MagicTriangleGame extends StatefulWidget {
  final MagicTriangleProvider game;
  final int Function() best;
  final VoidCallback onPause;

  const _MagicTriangleGame({
    required this.game,
    required this.best,
    required this.onPause,
  });

  @override
  State<_MagicTriangleGame> createState() => _MagicTriangleGameState();
}

class _MagicTriangleGameState extends State<_MagicTriangleGame> {
  static const Duration _flight = Duration(milliseconds: 170);

  /// The middle of each place on the triangle.
  static const List<Offset> _places = [
    Offset(170, 46),
    Offset(109, 152),
    Offset(231, 152),
    Offset(48, 258),
    Offset(170, 258),
    Offset(292, 258),
  ];
  static const double _placeSize = 68;
  static const Size _tileSize = Size(110, 84);
  static const double _tileLip = 11;

  final List<GlobalKey> _placeKeys = List.generate(6, (_) => GlobalKey());
  final List<GlobalKey> _tileKeys = List.generate(6, (_) => GlobalKey());

  /// The way each number tile flies to its place.
  final List<Offset> _ways = List.filled(6, Offset.zero);

  /// The tile that flies last, painted above the others.
  int _flying = -1;

  /// The player has seen that the full triangle is wrong.
  bool _isMissSeen = false;

  MagicTriangle get _puzzle => widget.game.currentState;

  bool get _isFull =>
      _puzzle.listTriangle.every((place) => place.value.isNotEmpty);

  AnswerStatus _status() {
    if (!_isFull) return AnswerStatus.open;
    if (_puzzle.checkTotal()) return AnswerStatus.right;
    return _isMissSeen ? AnswerStatus.open : AnswerStatus.wrong;
  }

  bool get _isWaiting =>
      _status() == AnswerStatus.right ||
      widget.game.timerStatus == TimerStatus.pause;

  /// Whether [side] is right, or null while it has an empty place.
  bool? _isSideRight(List<int> side) {
    int sum = 0;
    for (final place in side) {
      final value = _puzzle.listTriangle[place].value;
      if (value.isEmpty) return null;
      sum += int.parse(value);
    }
    return sum == _puzzle.answer;
  }

  void _give(int index) {
    final digit = _puzzle.listGrid[index];
    final place = _puzzle.listTriangle
        .indexWhere((place) => place.isActive && place.value.isEmpty);
    if (_isWaiting || place < 0 || !digit.isVisible) return;

    HapticFeedback.selectionClick();
    GameSound.instance.play(GameEffect.tap);
    // Measured now, because the triangle keeps falling.
    final tile = _tileKeys[index].currentContext?.findRenderObject();
    final target = _placeKeys[place].currentContext?.findRenderObject();
    if (tile is RenderBox && target is RenderBox) {
      _ways[index] = tile.globalToLocal(
              target.localToGlobal(target.size.center(Offset.zero))) -
          tile.size.center(Offset.zero);
    }
    _flying = index;
    _isMissSeen = false;
    widget.game.checkResult(index, digit);

    // The next empty place is chosen, so the player can go on tapping.
    for (int i = 1; i < 6; i++) {
      final next = _puzzle.listTriangle[(place + i) % 6];
      if (next.value.isEmpty) {
        widget.game.inputTriangleSelection((place + i) % 6, next);
        break;
      }
    }
  }

  /// Chooses an empty place, or puts its number back first.
  void _choose(int index) {
    if (_isWaiting) return;
    HapticFeedback.selectionClick();
    GameSound.instance.play(GameEffect.tap);
    final place = _puzzle.listTriangle[index];
    if (place.value.isNotEmpty)
      widget.game.inputTriangleSelection(index, place);
    widget.game.inputTriangleSelection(index, place);
  }

  @override
  Widget build(BuildContext context) {
    return PlayStage(
      game: widget.game,
      status: _status,
      best: widget.best,
      blockSize: const Size(340, 300),
      hasPlate: false,
      block: _buildTriangle,
      answerDelay: _flight.inMilliseconds / 1000,
      solvedDelay: .32,
      cheer: "+5",
      onClearWrong: () => _isMissSeen = true,
      onPause: widget.onPause,
      floorHeight: 288,
      controls: ListenableBuilder(
        listenable: widget.game,
        builder: (context, _) => _buildTiles(),
      ),
    );
  }

  Widget _buildTriangle(BlockLook look) {
    final flight =
        MediaQuery.disableAnimationsOf(context) ? Duration.zero : _flight;
    final isLanded = (look.solvedFor ?? 0) * 1000 >= _flight.inMilliseconds;
    final beat = .5 + .5 * sin(look.seconds * 5);

    return CustomPaint(
      painter: _TrianglePainter(
        places: _places,
        face: look.face,
        shade: look.shade,
        sides: MagicTriangle.sides.map(_isSideRight).toList(),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 110,
            top: 166,
            width: 120,
            child: Text("${_puzzle.answer}",
                semanticsLabel: "Every side makes ${_puzzle.answer}",
                textAlign: TextAlign.center,
                style: WorldStyle.text(54, color: WorldStyle.ink)),
          ),
          for (int i = 0; i < _places.length; i++)
            Positioned(
              left: _places[i].dx - _placeSize / 2,
              top: _places[i].dy - _placeSize / 2,
              child: _buildPlace(i, look, flight, isLanded, beat),
            ),
        ],
      ),
    );
  }

  Widget _buildPlace(
      int index, BlockLook look, Duration flight, bool isLanded, double beat) {
    final place = _puzzle.listTriangle[index];
    final isChosen = place.isActive && place.value.isEmpty;
    final isDone = look.solvedFor != null && isLanded;

    return Semantics(
      button: true,
      selected: isChosen,
      label: place.value.isEmpty
          ? "Empty place ${index + 1}"
          : "Put back ${place.value}",
      excludeSemantics: true,
      onTap: () => _choose(index),
      child: GestureDetector(
        key: _placeKeys[index],
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _choose(index),
        child: Container(
          width: _placeSize,
          height: _placeSize,
          alignment: Alignment.topCenter,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isChosen
                ? const Color(0xffFFF6D6)
                : Color.lerp(look.face, WorldStyle.ink, .2),
            border:
                isChosen ? Border.all(color: WorldStyle.ink, width: 4) : null,
            boxShadow: isChosen
                ? [
                    BoxShadow(
                        color: const Color(0xB3FFFFFF),
                        spreadRadius: 2 + 5 * beat),
                  ]
                : null,
          ),
          child: place.value.isEmpty
              ? null
              // Shown once the number has flown here from the floor.
              : TweenAnimationBuilder<double>(
                  key: ValueKey(place.value),
                  tween: Tween(begin: flight == Duration.zero ? 1 : 0, end: 1),
                  duration: flight,
                  builder: (context, u, child) =>
                      Opacity(opacity: u < 1 ? 0 : 1, child: child),
                  child: Container(
                    width: _placeSize,
                    height: 62,
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(
                      color: isDone ? WorldStyle.mint : WorldStyle.white,
                      shape: const OvalBorder(),
                      shadows: [
                        BoxShadow(
                          color: isDone
                              ? WorldStyle.mintShade
                              : WorldStyle.whiteShade,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Text(place.value,
                        style: WorldStyle.text(38, color: WorldStyle.ink)),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildTiles() {
    final digits = _puzzle.listGrid;
    return SizedBox(
      width: 354,
      height: 201,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (int i = 0; i < digits.length; i++)
            Positioned(
              left: i % 3 * 122,
              top: i ~/ 3 * 106,
              child: Container(
                width: _tileSize.width,
                height: _tileSize.height + _tileLip,
                decoration: BoxDecoration(
                  color: const Color(0x21000000),
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
            ),
          for (final i in [
            for (int i = 0; i < digits.length; i++)
              if (i != _flying) i,
            if (_flying >= 0) _flying,
          ])
            Positioned(
              key: ObjectKey(digits[i]),
              left: i % 3 * 122,
              top: i ~/ 3 * 106,
              child: _buildTile(i, digits[i]),
            ),
        ],
      ),
    );
  }

  Widget _buildTile(int index, MagicTriangleGrid digit) {
    final isStill = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      ignoring: !digit.isVisible,
      child: Semantics(
        button: true,
        label: digit.value,
        hidden: !digit.isVisible,
        excludeSemantics: true,
        onTap: digit.isVisible ? () => _give(index) : null,
        child: GestureDetector(
          key: _tileKeys[index],
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _give(index),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: digit.isVisible ? 0 : 1),
            duration: digit.isVisible || isStill ? Duration.zero : _flight,
            curve: Curves.easeOut,
            builder: (context, u, child) => Opacity(
              opacity: u < 1 ? 1 : 0,
              child: Transform.translate(
                offset: _ways[index] * u,
                child: Transform.scale(scale: 1 - .3 * u, child: child),
              ),
            ),
            child: Container(
              width: _tileSize.width,
              height: _tileSize.height,
              margin: const EdgeInsets.only(bottom: _tileLip),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: WorldStyle.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: const [
                  BoxShadow(
                      color: WorldStyle.whiteShade,
                      offset: Offset(0, _tileLip)),
                ],
              ),
              child: Text(digit.value,
                  style: WorldStyle.text(50, color: WorldStyle.ink)),
            ),
          ),
        ),
      ),
    );
  }
}

/// The thick triangle, with a line along each side that tells whether the side
/// is right.
class _TrianglePainter extends CustomPainter {
  static const double _edge = 88;

  final List<Offset> places;
  final Color face;
  final Color shade;
  final List<bool?> sides;

  const _TrianglePainter({
    required this.places,
    required this.face,
    required this.shade,
    required this.sides,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final shape = Path()..addPolygon([places[0], places[3], places[5]], true);
    void draw(Color color) {
      canvas.drawPath(shape, Paint()..color = color);
      canvas.drawPath(
        shape,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = _edge
          ..strokeJoin = StrokeJoin.round,
      );
    }

    canvas.save();
    canvas.translate(0, blockLip);
    draw(shade);
    canvas.restore();
    draw(face);

    for (int i = 0; i < sides.length; i++) {
      final side = MagicTriangle.sides[i];
      final isRight = sides[i];
      canvas.drawLine(
        places[side.first],
        places[side.last],
        Paint()
          ..color = isRight == null
              ? Color.lerp(face, WorldStyle.ink, .2)!
              : (isRight ? const Color(0xff1E8A5A) : const Color(0xffD3122F))
          ..strokeWidth = 12
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_TrianglePainter oldDelegate) => true;
}
