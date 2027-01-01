import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mathgame/src/core/game_sound.dart';
import 'package:mathgame/src/core/app_constant.dart';
import 'package:mathgame/src/core/world_style.dart';
import 'package:mathgame/src/data/models/dashboard.dart';
import 'package:mathgame/src/ui/common/game_stage.dart';
import 'package:mathgame/src/ui/dashboard/dashboard_settings_view.dart';
import 'package:mathgame/src/ui/dashboard/world_icon.dart';
import 'package:mathgame/src/ui/home/home_view.dart';
import 'package:tuple/tuple.dart';

/// The main page: the logo and one big block for each world. Blocks drop in,
/// sway, and the tapped one leads to that world's games.
class DashboardView extends StatefulWidget {
  @override
  _DashboardViewState createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView>
    with SingleTickerProviderStateMixin, GameClock {
  /// Logo and blocks are laid out in this box and scaled to the screen.
  static const Size _stage = Size(390, 612);
  static const double _leaveSeconds = .48;
  static const List<List<double>> _logoTilts = [
    [-5, 3, -3, 5],
    [-4, 4, -5, 3, -3, 5],
  ];

  final List<Dashboard> _worlds = KeyUtil.dashboardItems;

  int? _leaving;
  double? _leftAt;
  int _hopTile = -1;
  double _hopAt = -9;

  @override
  int get blockCount => _worlds.length;

  Future<void> _openWorld(int index) async {
    if (_leaving != null) return;
    HapticFeedback.lightImpact();
    GameSound.instance.play(GameEffect.open);
    final topPadding = MediaQuery.of(context).padding.top;
    setState(() {
      _leaving = index;
      _leftAt = seconds.value;
    });
    if (!isStill) {
      await Future.delayed(
          Duration(milliseconds: (_leaveSeconds * 1000).round()));
      if (!mounted || ModalRoute.of(context)?.isCurrent == false) return;
    }
    final world = Tuple2(_worlds[index], topPadding);
    // Both pages now have the same background, so page two only fades in.
    await Navigator.push(
      context,
      PageRouteBuilder(
        settings: RouteSettings(name: KeyUtil.home, arguments: world),
        transitionDuration: const Duration(milliseconds: 200),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (_, __, ___) => HomeView(tuple2: world),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
    if (!mounted) return;
    setState(() {
      _leaving = null;
      _leftAt = null;
      enter();
    });
  }

  void _openSettings() {
    if (_leaving != null) return;
    showSettings(context);
  }

  /// 0..1 while the page is leaving for a world.
  double get _leave => progress(_leftAt, _leaveSeconds);

  @override
  Widget build(BuildContext context) {
    final style = _leaving == null
        ? WorldStyle.math
        : WorldStyle.of(_worlds[_leaving!].puzzleType);

    return GameScaffold(
      style: style,
      stage: _stage,
      seconds: isStill ? null : seconds,
      topBar: GameTopBar(onSettings: _openSettings),
      child: _buildStage(),
    );
  }

  Widget _buildStage() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Semantics(
          header: true,
          label: "Math Matrix",
          child: const SizedBox(width: 390, height: 130),
        ),
        ..._buildWord("MATH", 0, 0, 58),
        ..._buildWord("MATRIX", 1, 72, 50),
        for (int i = 0; i < _worlds.length; i++) _buildWorld(i),
      ],
    );
  }

  List<Widget> _buildWord(String word, int row, double top, double size) {
    const colors = [
      [WorldStyle.yellow, WorldStyle.yellowShade],
      [WorldStyle.white, WorldStyle.whiteShade],
      [WorldStyle.mint, WorldStyle.mintShade],
      [WorldStyle.coral, WorldStyle.coralShade],
    ];
    final left = (_stage.width - word.length * (size + 6) + 6) / 2;

    return [
      for (int i = 0; i < word.length; i++)
        Positioned(
          left: left + i * (size + 6),
          top: top,
          child: AnimatedBuilder(
            animation: seconds,
            builder: (context, child) {
              final id = row * 4 + i;
              final hop = (seconds.value - _hopAt) / .42;
              final jump = !isStill && _hopTile == id && hop < 1
                  ? sin(hop.clamp(0.0, 1.0) * pi) * 34
                  : 0;
              return Opacity(
                opacity: 1 - _leave,
                child: Transform.translate(
                  offset: Offset(0, drop(id * .055, 320, 16) - jump),
                  child: Transform.rotate(
                      angle: _logoTilts[row][i] * pi / 180, child: child),
                ),
              );
            },
            child: ExcludeSemantics(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  GameSound.instance.letter(row * 4 + i);
                  _hopTile = row * 4 + i;
                  _hopAt = seconds.value;
                },
                child: RepaintBoundary(
                  child: Container(
                    width: size,
                    height: size,
                    margin: const EdgeInsets.only(bottom: 7),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors[(row * 4 + i) % 4][0],
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: colors[(row * 4 + i) % 4][1],
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: Text(word[i],
                        style:
                            WorldStyle.text(size * .72, color: WorldStyle.ink)),
                  ),
                ),
              ),
            ),
          ),
        ),
    ];
  }

  Widget _buildWorld(int i) {
    const lefts = [22.0, 30.0, 14.0];
    const tilts = [-1.0, 1.5, -1.5];
    final top = 166.0 + i * 146;

    return Positioned(
      left: lefts[i],
      top: top,
      child: AnimatedBuilder(
        animation: seconds,
        child: RepaintBoundary(
          child: _WorldBlock(
            world: _worlds[i],
            seconds: isStill ? null : seconds,
            onTap: () => _openWorld(i),
          ),
        ),
        builder: (context, child) {
          final leave = _leave;
          final isChosen = _leaving == i;
          // The first half is left for the block to come up again.
          final grow = isChosen && leave > .5 ? 1 + (leave - .5) * .5 : 1.0;
          final aside = _leaving == null || isChosen
              ? 0.0
              : (i.isOdd ? -1 : 1) * leave * leave * 460;
          final sway = isStill ? 0.0 : sin(seconds.value / .7 + i * 1.4) * .6;
          return Opacity(
            opacity: isChosen && leave > .6 ? 1 - (leave - .6) / .4 : 1,
            child: Transform.translate(
              offset: Offset(aside,
                  drop(dropDelay(_worlds.length - 1 - i), top + 260, 18)),
              child: Transform.rotate(
                angle: (tilts[i] + sway) * pi / 180,
                child: Transform.scale(scale: grow, child: child),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WorldBlock extends StatelessWidget {
  final Dashboard world;
  final ValueNotifier<double>? seconds;
  final VoidCallback onTap;

  const _WorldBlock({
    required this.world,
    required this.seconds,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // The last word goes on its own line: "Train Your" / "Brain".
    final title = world.title;
    final split = title.lastIndexOf(' ');
    final lines = "${title.substring(0, split)}\n${title.substring(split + 1)}";

    return GameBlock(
      style: WorldStyle.of(world.puzzleType),
      size: const Size(346, 126),
      radius: 38,
      lip: 14,
      padding: const EdgeInsets.only(left: 24, right: 14),
      label: title,
      onTap: onTap,
      child: Row(
        children: [
          RepaintBoundary(
            child: CustomPaint(
              size: const Size.square(106),
              painter: WorldIconPainter(
                puzzleType: world.puzzleType,
                seconds: seconds,
              ),
            ),
          ),
          const SizedBox(width: 22),
          Expanded(
            child:
                Text(lines, style: WorldStyle.text(33, color: WorldStyle.ink)),
          ),
        ],
      ),
    );
  }
}
