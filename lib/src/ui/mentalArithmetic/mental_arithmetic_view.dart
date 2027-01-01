import 'package:flutter/material.dart';
import 'package:mathgame/src/core/app_constant.dart';
import 'package:mathgame/src/core/world_style.dart';
import 'package:mathgame/src/data/models/mental_arithmetic.dart';
import 'package:mathgame/src/ui/mentalArithmetic/mental_arithmetic_provider.dart';
import 'package:mathgame/src/ui/play/number_game_view.dart';
import 'package:mathgame/src/ui/play/number_pad.dart';
import 'package:mathgame/src/ui/play/play_screen.dart';
import 'package:mathgame/src/ui/play/play_stage.dart';
import 'package:tuple/tuple.dart';

class MentalArithmeticView extends StatelessWidget {
  final Tuple2<Color, Color> colorTuple;

  const MentalArithmeticView({
    Key? key,
    required this.colorTuple,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return PlayScreen<MentalArithmeticProvider>(
      create: (vsync, difficulty) =>
          MentalArithmeticProvider(vsync: vsync, difficultyType: difficulty),
      title: "Mental arithmetic",
      howToPlay: "Solve it in your head, from left to right",
      example: "?",
      sum: "2 + 4 ÷ 2 = 3",
      sumSteps: "2 + 4 = 6,  then  6 ÷ 2 = 3",
      solutionView: (game) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildSteps(game.currentState, 28),
          Text(" = ${schoolSigns("${game.currentState.answer}")}",
              style: WorldStyle.text(28, color: WorldStyle.ink)),
        ],
      ),
      builder: (game, best, pause) =>
          _MentalArithmeticGame(game: game, best: best, onPause: pause),
    );
  }

  /// The three steps, such as "14", "× 4" and "− 9".
  static List<String> _stepsOf(MentalArithmetic puzzle) => [
        puzzle.questionList[0],
        for (final step in puzzle.questionList.skip(1).take(2))
          schoolSigns("${step[0]} ${step.substring(1)}"),
      ];

  /// The steps in a row with arrows, because they go from left to right and
  /// not in the order of a written sum.
  static Widget _buildSteps(MentalArithmetic puzzle, double size) {
    final steps = _stepsOf(puzzle);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < steps.length; i++) ...[
          if (i > 0)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: size * .2),
              child: Icon(Icons.arrow_forward_rounded,
                  size: size * .85, color: const Color(0x9917204A)),
            ),
          Text(steps[i], style: WorldStyle.text(size, color: WorldStyle.ink)),
        ],
      ],
    );
  }
}

class _MentalArithmeticGame extends StatefulWidget {
  final MentalArithmeticProvider game;
  final int Function() best;
  final VoidCallback onPause;

  const _MentalArithmeticGame({
    required this.game,
    required this.best,
    required this.onPause,
  });

  @override
  State<_MentalArithmeticGame> createState() => _MentalArithmeticGameState();
}

class _MentalArithmeticGameState extends State<_MentalArithmeticGame>
    with SingleTickerProviderStateMixin {
  // All in milliseconds since the first moment of a puzzle.
  static const int _ready = 400;
  static const int _step = 1500;
  static const int _slide = 260;
  static const int _lastStep = _ready + 2 * _step;
  static const int _yourTurn = _ready + 3 * _step;
  static const int _end = _yourTurn + _slide;

  /// Shows the steps one by one, and waits while the game is paused. It keeps
  /// its pace when the player has asked for less movement.
  late final AnimationController _show = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _end),
    animationBehavior: AnimationBehavior.preserve,
  );
  MentalArithmetic? _puzzle;

  double get _time => _show.value * _end;

  @override
  void initState() {
    super.initState();
    widget.game.addListener(_onGameChanged);
    _onGameChanged();
  }

  @override
  void dispose() {
    widget.game.removeListener(_onGameChanged);
    _show.dispose();
    super.dispose();
  }

  void _onGameChanged() {
    final game = widget.game;
    if (!identical(_puzzle, game.currentState)) {
      _puzzle = game.currentState;
      _show.value = 0;
    }
    if (game.timerStatus != TimerStatus.play) {
      _show.stop();
    } else if (!_show.isAnimating && !_show.isCompleted) {
      _show.forward();
    }
  }

  bool get _isSolved => _status() == AnswerStatus.right;

  AnswerStatus _status() =>
      typedStatus(widget.game.result, widget.game.currentState.answer);

  /// Nobody can know the answer before the last step, so typing starts there.
  void _type(String key) {
    if (_time < _lastStep || _isSolved) return;
    if (_time < _yourTurn) _show.forward(from: _yourTurn / _end);
    widget.game.checkResult(key);
  }

  void _seeAgain() {
    if (_isSolved || widget.game.timerStatus != TimerStatus.play) return;
    widget.game.clearResult();
    _show.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return PlayStage(
      game: widget.game,
      status: _status,
      best: widget.best,
      blockSize: const Size(330, 176),
      block: _buildBlock,
      restartsClock: false,
      // The steps with their answer stay a moment; the clock waits meanwhile.
      solvedDelay: 1.4,
      cheer: "+2",
      onClearWrong: widget.game.clearResult,
      onPause: widget.onPause,
      controls: AnimatedBuilder(
        animation: _show,
        builder: (context, child) {
          final isWaiting = _time < _lastStep;
          return IgnorePointer(
            ignoring: isWaiting,
            child: AnimatedOpacity(
              opacity: isWaiting ? .35 : 1,
              duration: const Duration(milliseconds: 250),
              child: child,
            ),
          );
        },
        child: NumberPad(
          onDigit: _type,
          onMinus: () => _type("-"),
          onDelete: () {
            if (!_isSolved) widget.game.backPress();
          },
        ),
      ),
    );
  }

  /// How the answer came about, seen after a right answer.
  Widget _buildSolved() {
    final puzzle = widget.game.currentState;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: MentalArithmeticView._buildSteps(puzzle, 36),
        ),
        const SizedBox(height: 4),
        Text("= ${schoolSigns("${puzzle.answer}")}",
            style: WorldStyle.text(68, color: WorldStyle.ink)),
      ],
    );
  }

  Widget _buildBlock(BlockLook look) {
    if (look.solvedFor != null) return _buildSolved();
    final time = _time;
    final isYourTurn = time >= _yourTurn;
    final step = ((time - _ready) / _step).floor().clamp(0, 2);
    final title = isYourTurn
        ? "Your answer?"
        : time < _ready
            ? "Get ready"
            : (step == 0 ? "Start with" : "then");

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(title, style: WorldStyle.text(24, color: WorldStyle.ink)),
        const SizedBox(height: 8),
        if (isYourTurn) ..._buildAnswer(look) else ..._buildStep(step),
      ],
    );
  }

  List<Widget> _buildStep(int step) {
    final steps = MentalArithmeticView._stepsOf(widget.game.currentState);
    final isStill = MediaQuery.disableAnimationsOf(context);
    final since = _time - _ready - step * _step;
    final u = isStill
        ? (since < 0 ? 0.0 : 1.0)
        : Curves.easeOutCubic.transform((since / _slide).clamp(0.0, 1.0));

    Widget number(String text, double way, double opacity) => Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(130 * way, 0),
            child: Transform.scale(
              scale: .7 + .3 * opacity,
              child:
                  Text(text, style: WorldStyle.text(68, color: WorldStyle.ink)),
            ),
          ),
        );

    return [
      SizedBox(
        height: 76,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (step > 0 && u < 1)
              ExcludeSemantics(child: number(steps[step - 1], -u, 1 - u)),
            if (since >= 0)
              Semantics(liveRegion: true, child: number(steps[step], 1 - u, u)),
          ],
        ),
      ),
      const SizedBox(height: 10),
      ExcludeSemantics(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (int i = 0; i < 3; i++)
              Container(
                width: since >= 0 && i == step ? 30 : 12,
                height: 12,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: since >= 0 && i <= step
                      ? WorldStyle.ink
                      : const Color(0x3317204A),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildAnswer(BlockLook look) {
    final u = MediaQuery.disableAnimationsOf(context)
        ? 1.0
        : Curves.easeOutCubic
            .transform(((_time - _yourTurn) / _slide).clamp(0.0, 1.0));
    return [
      Transform.scale(
        scale: .6 + .4 * u,
        child: AnswerBoxes(
          typed: widget.game.result,
          length: widget.game.currentState.answer.toString().length,
          isWrong: look.isWrong,
        ),
      ),
      const SizedBox(height: 8),
      Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _seeAgain,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: const Color(0x99FFFFFF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.replay_rounded,
                    size: 24, color: WorldStyle.ink),
                const SizedBox(width: 6),
                Text("See again",
                    style: WorldStyle.text(20, color: WorldStyle.ink)),
              ],
            ),
          ),
        ),
      ),
    ];
  }
}
