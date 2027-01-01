import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mathgame/src/core/game_sound.dart';
import 'package:mathgame/src/core/world_style.dart';
import 'package:mathgame/src/data/models/dashboard.dart';
import 'package:mathgame/src/data/models/game_category.dart';
import 'package:mathgame/src/ui/common/game_stage.dart';
import 'package:mathgame/src/ui/common/trophy_badge.dart';
import 'package:mathgame/src/ui/dashboard/dashboard_provider.dart';
import 'package:mathgame/src/ui/dashboard/dashboard_settings_view.dart';
import 'package:provider/provider.dart';
import 'package:tuple/tuple.dart';

/// Page two: every game of one world as a big block. One tap starts a game.
class HomeView extends StatefulWidget {
  final Tuple2<Dashboard, double> tuple2;

  HomeView({
    Key? key,
    required this.tuple2,
  }) : super(key: key);

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView>
    with SingleTickerProviderStateMixin, GameClock {
  static const Size _stage = Size(390, 606);
  static const double _launchSeconds = .5;

  Dashboard get _world => widget.tuple2.item1;

  int _gameCount = 0;
  int? _launching;
  double? _launchedAt;

  @override
  int get blockCount => _gameCount;

  Future<void> _openGame(int index, GameCategory game) async {
    if (_launching != null) return;
    HapticFeedback.lightImpact();
    GameSound.instance.play(GameEffect.open);
    setState(() {
      _launching = index;
      _launchedAt = seconds.value;
    });
    if (!isStill) {
      await Future.delayed(
          Duration(milliseconds: (_launchSeconds * 1000).round()));
      // The player may have gone back in the meantime.
      if (!mounted || ModalRoute.of(context)?.isCurrent == false) return;
    }
    await Navigator.pushNamed(context, game.routePath,
        arguments: _world.colorTuple);
    if (!mounted) return;
    setState(() {
      _launching = null;
      _launchedAt = null;
      enter();
    });
  }

  void _openSettings() {
    if (_launching != null) return;
    showSettings(context);
  }

  void _goBack() {
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    // Also makes this world the active one, which is where games look up and
    // save their scores.
    final games = context
        .watch<DashboardProvider>()
        .getGameByPuzzleType(_world.puzzleType);
    _gameCount = games.length;

    return PopScope(
      // Also when the player goes back with the phone's own button or swipe.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) GameSound.instance.play(GameEffect.back);
      },
      child: _buildPage(games),
    );
  }

  Widget _buildPage(List<GameCategory> games) {
    return GameScaffold(
      style: WorldStyle.of(_world.puzzleType),
      stage: _stage,
      seconds: isStill ? null : seconds,
      topBar: GameTopBar(onBack: _goBack, onSettings: _openSettings),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: Semantics(
              header: true,
              child: Text(
                _world.title,
                textAlign: TextAlign.center,
                style: WorldStyle.text(40),
              ),
            ),
          ),
          for (int i = 0; i < games.length; i++)
            _buildGame(i, games[i], games.length),
        ],
      ),
    );
  }

  Widget _buildGame(int i, GameCategory game, int count) {
    const tilts = [-1.5, 1.5, 1.2, -1.2];
    // Two in a row; a last one without a neighbour goes in the middle.
    final isAlone = i == count - 1 && i.isEven;
    final left = isAlone ? 110.0 : (i.isEven ? 19.0 : 201.0);
    final top = 74.0 + i ~/ 2 * 272;

    return Positioned(
      left: left,
      top: top,
      child: AnimatedBuilder(
        animation: seconds,
        child: RepaintBoundary(
          child: _GameTile(
            game: game,
            style: WorldStyle.of(_world.puzzleType),
            onTap: () => _openGame(i, game),
          ),
        ),
        builder: (context, child) {
          final launch = progress(_launchedAt, _launchSeconds);
          final isChosen = _launching == i;
          // The chosen block comes up again, then shoots out of the screen.
          final fly = isChosen && launch > .3
              ? pow((launch - .3) / .7, 2) * (top + 500)
              : 0.0;
          // Comes to rest before the chosen block shoots up.
          final bob = isStill
              ? 0.0
              : sin(seconds.value / .48 + i * 1.6) *
                  5 *
                  (1 - min(1, launch / .3));
          return Opacity(
            opacity: isChosen ? 1 : 1 - launch,
            child: Transform.translate(
              offset: Offset(0, drop(dropDelay(i), top + 400, 18) + bob - fly),
              child: Transform.rotate(
                angle: (tilts[i % 4] + fly * .02) * pi / 180,
                child: child,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _GameTile extends StatelessWidget {
  final GameCategory game;
  final WorldStyle style;
  final VoidCallback onTap;

  const _GameTile({
    required this.game,
    required this.style,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final best = game.scoreboard.highestScore;
    // A long name puts its last word on a second line.
    final split = game.name.length > 12 ? game.name.lastIndexOf(' ') : -1;
    final name = split < 0
        ? game.name
        : "${game.name.substring(0, split)}\n${game.name.substring(split + 1)}";

    return GameBlock(
      style: style,
      size: const Size(170, 240),
      radius: 42,
      lip: 16,
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
      label: "${game.name}, best score $best",
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SvgPicture.asset(game.icon, width: 112, height: 112),
          const SizedBox(height: 8),
          SizedBox(
            height: 54,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                name,
                textAlign: TextAlign.center,
                style: WorldStyle.text(22, color: WorldStyle.ink),
              ),
            ),
          ),
          const SizedBox(height: 2),
          TrophyBadge.game(score: best),
        ],
      ),
    );
  }
}
