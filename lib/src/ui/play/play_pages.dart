import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mathgame/src/core/app_constant.dart';
import 'package:mathgame/src/core/game_sound.dart';
import 'package:mathgame/src/core/world_style.dart';
import 'package:mathgame/src/ui/app/game_provider.dart';
import 'package:mathgame/src/ui/common/game_popup.dart';
import 'package:mathgame/src/ui/common/sound_switch.dart';
import 'package:mathgame/src/ui/common/trophy_badge.dart';
import 'package:mathgame/src/ui/play/end_show.dart';
import 'package:provider/provider.dart';

enum _Choice { play, restart, leave }

/// Shows the how-to-play, pause and game-over cards when the game [T] asks for
/// them. Also pauses the game when the player presses back or leaves the app.
class PlayPages<T extends GameProvider> extends StatefulWidget {
  final String title;

  /// The picture of the game.
  final String icon;
  final String howToPlay;

  /// A small picture of the puzzle, such as "2+3".
  final Widget example;

  /// A worked sum under [howToPlay], with its steps below it.
  final String? sum;
  final String sumSteps;
  final String reward;
  final String? rewardSign;
  final String? penalty;
  final String? penaltySign;
  final WorldStyle penaltyStyle;

  /// Whether a wrong answer without any points ends the game.
  final bool endsAtZero;

  /// The best score before this game.
  final int Function() best;

  /// The puzzle that ended the game, with its answer.
  final Widget Function() solution;
  final Widget child;

  const PlayPages({
    Key? key,
    required this.title,
    required this.icon,
    required this.howToPlay,
    required this.example,
    this.sum,
    this.sumSteps = "",
    required this.reward,
    required this.best,
    required this.solution,
    required this.child,
    this.rewardSign,
    this.penalty,
    this.penaltySign,
    this.penaltyStyle = WorldStyle.brain,
    this.endsAtZero = false,
  }) : super(key: key);

  @override
  State<PlayPages<T>> createState() => _PlayPagesState<T>();
}

class _PlayPagesState<T extends GameProvider> extends State<PlayPages<T>> {
  late final T _game;
  late final AppLifecycleListener _lifecycle;
  bool _isOpen = false;

  /// Whether a card covers the game.
  bool _isCovered = false;

  @override
  void initState() {
    super.initState();
    _game = context.read<T>();
    _game.addListener(_onGameChanged);
    _lifecycle = AppLifecycleListener(onHide: _pause);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _game.removeListener(_onGameChanged);
    super.dispose();
  }

  void _pause() {
    if (!_isOpen && _game.timerStatus == TimerStatus.play) {
      _game.pauseResumeGame();
    }
  }

  Future<void> _onGameChanged() async {
    // The game may notify again while a page is already open.
    if (_isOpen) return;
    switch (_game.dialogType) {
      case DialogType.info:
        await _open((context) => _HowToPlayCard(
            rules: widget,
            game: _game,
            button: "Play",
            onDone: () => Navigator.pop(context)));
        if (mounted) _game.gotItFromInfoDialog();
        break;
      case DialogType.pause:
      case DialogType.exit:
        final choice =
            await _open((_) => _PauseCard(rules: widget, game: _game));
        if (!mounted) return;
        if (choice == null || choice == _Choice.play) {
          _game.pauseResumeGame();
        } else {
          _finish(choice);
        }
        break;
      case DialogType.over:
        final best = widget.best();
        final solution = widget.solution();
        final isTimeUp = _game.animation.value == 0;
        if (!isTimeUp) {
          // Ended by a wrong answer: let the player see it first.
          _isOpen = true;
          await Future.delayed(const Duration(milliseconds: 650));
          if (!mounted) return;
        }
        GameSound.instance.over();
        final choice = await _open((_) => _OverCard(
            game: _game, best: best, solution: solution, isTimeUp: isTimeUp));
        if (mounted) _finish(choice ?? _Choice.leave);
        break;
      case DialogType.non:
        break;
    }
  }

  void _finish(_Choice choice) {
    _game.updateScore();
    if (choice == _Choice.leave) {
      GameSound.instance.play(GameEffect.back);
      Navigator.pop(context);
    } else {
      _game.startGame();
    }
  }

  Future<_Choice?> _open(WidgetBuilder card) async {
    _isOpen = true;
    setState(() => _isCovered = true);
    final choice = await showGeneralDialog<_Choice>(
      context: context,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (context, _, __) => card(context),
      transitionBuilder: (_, animation, __, child) =>
          _Veil(animation: animation, child: child),
    );
    _isOpen = false;
    if (mounted) setState(() => _isCovered = false);
    return choice;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _pause();
      },
      // The game stands still behind a card, so its blur is not drawn again
      // and again.
      child: TickerMode(enabled: !_isCovered, child: widget.child),
    );
  }
}

/// Darkens and blurs the game behind [child], so the puzzle cannot be read
/// while the game waits.
class _Veil extends StatelessWidget {
  final Animation<double> animation;
  final Widget child;

  const _Veil({required this.animation, required this.child});

  @override
  Widget build(BuildContext context) {
    // Larger screens show larger numbers, which need more blur.
    final blur = 14 * MediaQuery.sizeOf(context).shortestSide / 390;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Not inside the fade: a blur cannot see through a fading layer.
        AnimatedBuilder(
          animation: animation,
          builder: (context, _) => BackdropFilter(
            filter: ImageFilter.blur(
                sigmaX: blur * animation.value, sigmaY: blur * animation.value),
            child: ColoredBox(
              color: Color.fromRGBO(16, 24, 66, .72 * animation.value),
            ),
          ),
        ),
        FadeTransition(opacity: animation, child: child),
      ],
    );
  }
}

Widget _picture(String name, double size) => SvgPicture.asset(
      "assets/images/pictures/$name.svg",
      width: size,
      height: size,
    );

/// The big yellow button of a card.
Widget _mainButton(String label, VoidCallback onTap, {String? picture}) {
  return PopupTile(
    label: label,
    color: WorldStyle.yellow,
    shade: WorldStyle.yellowShade,
    size: const Size(286, 80),
    radius: 30,
    lip: 11,
    onTap: () {
      GameSound.instance.play(GameEffect.tap);
      onTap();
    },
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (picture != null) ...[
          _picture(picture, 36),
          const SizedBox(width: 12),
        ],
        Text(label, style: WorldStyle.text(32, color: WorldStyle.ink)),
      ],
    ),
  );
}

class _HowToPlayCard extends StatelessWidget {
  final PlayPages rules;
  final GameProvider game;
  final String button;
  final VoidCallback onDone;

  const _HowToPlayCard({
    Key? key,
    required this.rules,
    required this.game,
    required this.button,
    required this.onDone,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final right = KeyUtil.getScoreUtil(game.gameCategoryType).toInt();
    final wrong = KeyUtil.getScoreMinusUtil(game.gameCategoryType).toInt();
    return GamePopup(
      title: rules.title,
      color: WorldStyle.yellow,
      shade: WorldStyle.yellowShade,
      padding: const EdgeInsets.fromLTRB(22, 46, 22, 20),
      hasClose: false,
      child: Column(
        children: [
          SvgPicture.asset(rules.icon, width: 112, height: 112),
          const SizedBox(height: 20),
          _line(WorldStyle.yellow, WorldStyle.yellowShade, rules.example,
              rules.howToPlay),
          if (rules.sum != null) _buildSum(rules.sum!, rules.sumSteps),
          _line(WorldStyle.mint, WorldStyle.mintShade,
              _sign(rules.rewardSign ?? "+$right"), rules.reward),
          _line(
              rules.penaltyStyle.block,
              rules.penaltyStyle.blockShade,
              _sign(rules.penaltySign ?? "−${wrong.abs()}"),
              rules.penalty ??
                  (rules.endsAtZero
                      ? "Wrong answer. At 0 the game ends!"
                      : "Wrong answer")),
          const SizedBox(height: 10),
          _mainButton(button, onDone,
              picture: button == "Play" ? "play" : null),
        ],
      ),
    );
  }

  Widget _buildSum(String sum, String steps) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: CustomPaint(
        painter: const _DashedBoxPainter(),
        child: Container(
          width: 286,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(
            children: [
              Text(sum, style: WorldStyle.text(32, color: WorldStyle.ink)),
              const SizedBox(height: 4),
              Text(steps,
                  textAlign: TextAlign.center,
                  style:
                      WorldStyle.text(18, color: WorldStyle.ink, weight: 700)),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _sign(String text) =>
      Text(text, style: WorldStyle.text(27, color: WorldStyle.ink));

  Widget _line(Color color, Color shade, Widget sign, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Row(
        children: [
          Container(
            width: 68,
            height: 56,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(19),
              boxShadow: [BoxShadow(color: shade, offset: const Offset(0, 7))],
            ),
            child: FittedBox(fit: BoxFit.scaleDown, child: sign),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(text,
                style: WorldStyle.text(19, color: WorldStyle.ink, weight: 700)
                    .copyWith(height: 1.26)),
          ),
        ],
      ),
    );
  }
}

class _PauseCard extends StatefulWidget {
  final PlayPages rules;
  final GameProvider game;

  const _PauseCard({required this.rules, required this.game});

  @override
  State<_PauseCard> createState() => _PauseCardState();
}

class _PauseCardState extends State<_PauseCard> {
  bool _isRulesOpen = false;

  void _showRules(bool value) => setState(() => _isRulesOpen = value);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isRulesOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _showRules(false);
      },
      child: _isRulesOpen
          ? _HowToPlayCard(
              key: const ValueKey("rules"),
              rules: widget.rules,
              game: widget.game,
              button: "Got it",
              onDone: () => _showRules(false))
          : _buildPause(),
    );
  }

  Widget _buildPause() {
    final score = widget.game.currentScore.toInt();
    final best = max(widget.rules.best(), score);
    return GamePopup(
      title: "Paused",
      color: WorldStyle.mint,
      shade: WorldStyle.mintShade,
      padding: const EdgeInsets.fromLTRB(20, 52, 20, 20),
      hasClose: false,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildNumber("Score", score),
              _buildNumber("Best", best,
                  cup: TrophyCup(size: 34, isWon: best > 0)),
            ],
          ),
          const SizedBox(height: 18),
          _mainButton("Play", () => Navigator.pop(context, _Choice.play),
              picture: "play"),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildChoice("Start again", "again", WorldStyle.mint,
                  WorldStyle.mintShade, _Choice.restart),
              _buildChoice("Leave", "leave", WorldStyle.coral,
                  WorldStyle.coralShade, _Choice.leave),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SoundSwitch.music(isSmall: true),
              const SoundSwitch.sounds(isSmall: true),
              PopupTile(
                label: "How to play",
                color: WorldStyle.lilac,
                shade: WorldStyle.lilacShade,
                size: const Size(88, 60),
                radius: 21,
                onTap: () {
                  GameSound.instance.play(GameEffect.tap);
                  _showRules(true);
                },
                child: Text("?",
                    style: WorldStyle.text(34, color: WorldStyle.ink)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNumber(String name, int number, {Widget? cup}) {
    return Container(
      width: 139,
      height: 84,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: WorldStyle.idle,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(name,
              style: WorldStyle.text(17, color: WorldStyle.ink, weight: 700)),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                if (cup != null) ...[cup, const SizedBox(width: 7)],
                Text("$number",
                    style: WorldStyle.text(36, color: WorldStyle.ink)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChoice(
      String name, String picture, Color color, Color shade, _Choice choice) {
    return PopupTile(
      label: name,
      color: color,
      shade: shade,
      size: const Size(139, 92),
      onTap: () {
        // Leaving has its own sound.
        if (choice != _Choice.leave) GameSound.instance.play(GameEffect.tap);
        Navigator.pop(context, choice);
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _picture(picture, 38),
          const SizedBox(height: 7),
          Text(name, style: WorldStyle.text(19, color: WorldStyle.ink)),
        ],
      ),
    );
  }
}

class _OverCard extends StatelessWidget {
  final GameProvider game;
  final int best;
  final Widget solution;
  final bool isTimeUp;

  const _OverCard({
    required this.isTimeUp,
    required this.game,
    required this.best,
    required this.solution,
  });

  static String _title(GameEnd end) {
    switch (end) {
      case GameEnd.timeUp:
        return "Time is up!";
      case GameEnd.wrongAnswer:
        return "Game over";
      case GameEnd.newBest:
        return "New best!";
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      // A right answer in the last moment is still added to the score.
      listenable: game,
      builder: (context, _) {
        final score = game.currentScore.toInt();
        final isBest = score > best;
        final end = isBest
            ? GameEnd.newBest
            : (isTimeUp ? GameEnd.timeUp : GameEnd.wrongAnswer);
        return Stack(
          fit: StackFit.expand,
          children: [
            if (isBest) const FallingPaper(),
            GamePopup(
              title: _title(end),
              color: isBest ? WorldStyle.yellow : WorldStyle.coral,
              shade: isBest ? WorldStyle.yellowShade : WorldStyle.coralShade,
              padding: const EdgeInsets.fromLTRB(22, 46, 22, 20),
              hasClose: false,
              child: _buildContent(context, end, score, max(best, score)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, GameEnd end, int score, int top) {
    return Column(
      children: [
        EndPicture(end: end, size: 118),
        const SizedBox(height: 10),
        Text("Score",
            style: WorldStyle.text(20, color: WorldStyle.ink, weight: 700)),
        SizedBox(
          height: 92,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text("$score",
                style: WorldStyle.text(92, color: WorldStyle.ink)),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          height: 42,
          padding: const EdgeInsets.only(left: 10, right: 16),
          decoration: BoxDecoration(
            color: WorldStyle.idle,
            borderRadius: BorderRadius.circular(21),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TrophyCup(size: 28, isWon: top > 0),
              const SizedBox(width: 8),
              Text("Best $top",
                  style: WorldStyle.text(21, color: WorldStyle.ink)),
            ],
          ),
        ),
        const SizedBox(height: 18),
        CustomPaint(
          painter: const _DashedBoxPainter(),
          child: Container(
            width: 286,
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            alignment: Alignment.center,
            child: FittedBox(fit: BoxFit.scaleDown, child: solution),
          ),
        ),
        const SizedBox(height: 20),
        _mainButton("Again", () => Navigator.pop(context, _Choice.restart),
            picture: "again"),
        const SizedBox(height: 15),
        PopupTile(
          label: "Games",
          color: WorldStyle.mint,
          shade: WorldStyle.mintShade,
          size: const Size(286, 62),
          radius: 24,
          onTap: () => Navigator.pop(context, _Choice.leave),
          child:
              Text("Games", style: WorldStyle.text(25, color: WorldStyle.ink)),
        ),
      ],
    );
  }
}

/// A dashed line around the answer.
class _DashedBoxPainter extends CustomPainter {
  const _DashedBoxPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = WorldStyle.idleShade
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final box = Path()
      ..addRRect(RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1.5), const Radius.circular(18.5)));
    for (final line in box.computeMetrics()) {
      final step = line.length / (line.length / 13).round();
      for (double at = 0; at < line.length - 1; at += step) {
        canvas.drawPath(line.extractPath(at, at + step * .6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBoxPainter oldDelegate) => false;
}
