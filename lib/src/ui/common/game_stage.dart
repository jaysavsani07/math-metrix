import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:mathgame/src/core/game_sound.dart';
import 'package:mathgame/src/core/world_style.dart';
import 'package:mathgame/src/ui/dashboard/dashboard_provider.dart';
import 'package:mathgame/src/ui/common/top_button.dart';
import 'package:mathgame/src/ui/common/trophy_badge.dart';
import 'package:mathgame/src/ui/dashboard/game_background.dart';
import 'package:provider/provider.dart';

/// The clock behind a page of falling blocks. Every movement on the page is
/// worked out from [seconds]. When the player has asked their phone for less
/// movement, [isStill] is true and the clock does not run.
mixin GameClock<T extends StatefulWidget>
    on State<T>, SingleTickerProviderStateMixin<T> {
  static const double _dropSeconds = .48;

  final ValueNotifier<double> seconds = ValueNotifier(0);
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;
  bool isStill = false;
  double _enteredAt = 0;
  int _landed = 0;

  /// How many blocks fall in. They land one after another.
  int get blockCount;

  /// When the [order]th block starts to fall, in seconds after [enter].
  double dropDelay(int order) => .12 + order * .13;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final step = (elapsed - _lastTick).inMicroseconds / 1000000;
      _lastTick = elapsed;
      // The clock pauses while another page covers this one. Limiting the step
      // stops it from jumping ahead, and skipping the drop, on return.
      seconds.value += min(step, .1);
      _playLandings();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    isStill = MediaQuery.disableAnimationsOf(context);
    if (isStill) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    seconds.dispose();
    super.dispose();
  }

  /// Lets everything drop in again.
  void enter() {
    _enteredAt = seconds.value;
    _landed = 0;
  }

  /// A thud for each block that touches down.
  void _playLandings() {
    while (_landed < blockCount &&
        seconds.value - _enteredAt >= dropDelay(_landed) + .75 * _dropSeconds) {
      GameSound.instance.play(GameEffect.land, semitones: _landed * 2);
      _landed++;
    }
  }

  /// How far above its place something still is while it drops in.
  double drop(double delay, double height, double bounce) {
    if (isStill) return 0;
    final u =
        ((seconds.value - _enteredAt - delay) / _dropSeconds).clamp(0.0, 1.0);
    if (u == 1) return 0;
    final settle = u > .75 ? sin((u - .75) / .25 * pi) * bounce : 0;
    return -(1 - u * u) * height - settle;
  }

  /// 0..1 over [length] seconds from [startedAt]; 0 while it is null.
  double progress(double? startedAt, double length) =>
      startedAt == null || isStill
          ? 0
          : ((seconds.value - startedAt) / length).clamp(0.0, 1.0);
}

/// A full page in the colours of [style]: background, [topBar], and [child]
/// laid out in a box of [stage] size that is centred and scaled to the screen.
class GameScaffold extends StatelessWidget {
  final WorldStyle style;
  final Size stage;
  final Widget topBar;
  final Widget child;
  final ValueNotifier<double>? seconds;

  const GameScaffold({
    Key? key,
    required this.style,
    required this.stage,
    required this.topBar,
    required this.child,
    this.seconds,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: style.shade,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: style.background,
        body: Stack(
          fit: StackFit.expand,
          children: [
            GameBackground(
              color: style.background,
              hillColor: style.shade,
              hillHeight: MediaQuery.sizeOf(context).height * .14,
              seconds: seconds,
            ),
            SafeArea(
              child: Column(
                children: [
                  topBar,
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 12),
                      child: FittedBox(
                        child: MediaQuery.withNoTextScaling(
                          child: SizedBox.fromSize(size: stage, child: child),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The total score, with a back arrow before it or a settings button after it.
class GameTopBar extends StatelessWidget {
  final VoidCallback? onBack;
  final VoidCallback? onSettings;

  const GameTopBar({Key? key, this.onBack, this.onSettings}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: SizedBox(
        height: 62,
        child: Row(
          children: [
            if (onBack != null)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: TopButton.back(onTap: onBack!),
              ),
            Consumer<DashboardProvider>(
              builder: (context, model, child) =>
                  TrophyBadge.total(score: model.overallScore),
            ),
            const Spacer(),
            if (onSettings != null) TopButton.settings(onTap: onSettings!),
          ],
        ),
      ),
    );
  }
}

/// A thick block in the colour of [style] that sinks while it is touched.
class GameBlock extends StatefulWidget {
  final WorldStyle style;
  final Size size;
  final double radius;
  final double lip;
  final EdgeInsets padding;
  final String label;
  final VoidCallback onTap;
  final Widget child;

  const GameBlock({
    Key? key,
    required this.style,
    required this.size,
    required this.radius,
    required this.lip,
    required this.padding,
    required this.label,
    required this.onTap,
    required this.child,
  }) : super(key: key);

  @override
  State<GameBlock> createState() => _GameBlockState();
}

class _GameBlockState extends State<GameBlock> {
  static const double _pressedLip = 4;
  bool _isTouched = false;

  void _setTouched(bool value) => setState(() => _isTouched = value);

  @override
  Widget build(BuildContext context) {
    final lip = _isTouched ? _pressedLip : widget.lip;
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setTouched(true),
        onTapCancel: () => _setTouched(false),
        onTapUp: (_) => _setTouched(false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: Duration(
              milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 90),
          width: widget.size.width,
          height: widget.size.height,
          margin: EdgeInsets.only(top: widget.lip - lip, bottom: lip),
          padding: widget.padding,
          decoration: BoxDecoration(
            color: widget.style.block,
            borderRadius: BorderRadius.circular(widget.radius),
            boxShadow: [
              BoxShadow(
                color: widget.style.blockShade,
                offset: Offset(0, lip),
              ),
            ],
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
