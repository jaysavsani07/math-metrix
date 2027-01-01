import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mathgame/src/core/world_style.dart';
import 'package:mathgame/src/ui/common/game_popup.dart';

/// Moves [child] a little every few seconds.
class Restless extends StatefulWidget {
  static const double _round = 5.2;

  /// Gets the seconds since the start of the round.
  final Matrix4 Function(double seconds) move;
  final Widget child;

  const Restless({Key? key, required this.move, required this.child})
      : super(key: key);

  @override
  State<Restless> createState() => _RestlessState();
}

class _RestlessState extends State<Restless>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: (Restless._round * 1000).round()));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _clock.reset();
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _clock,
      child: widget.child,
      builder: (context, child) => Transform(
        alignment: Alignment.center,
        transform: widget.move(_clock.value * Restless._round),
        child: child,
      ),
    );
  }
}

/// A small white block with a picture, for the top of a page.
class TopButton extends StatelessWidget {
  final String label;
  final String picture;
  final VoidCallback onTap;

  /// Which way the block leans, in degrees.
  final double tilt;

  /// Moves the picture every few seconds.
  final Matrix4 Function(double seconds)? move;

  const TopButton._({
    required this.label,
    required this.picture,
    required this.onTap,
    required this.tilt,
    this.move,
  });

  const TopButton.back({required VoidCallback onTap})
      : this._(
            label: "Back",
            picture: "back",
            onTap: onTap,
            tilt: -3,
            move: _nudge);

  const TopButton.settings({required VoidCallback onTap})
      : this._(
            label: "Settings",
            picture: "gear",
            onTap: onTap,
            tilt: 3,
            move: _turn);

  /// Stays still, so it does not draw attention from the puzzle.
  const TopButton.pause({required VoidCallback onTap})
      : this._(label: "Pause", picture: "pause", onTap: onTap, tilt: -3);

  static Matrix4 _nudge(double seconds) {
    final u = ((seconds - 2.6) / .5).clamp(0.0, 1.0);
    return Matrix4.translationValues(-4 * sin(u * pi), 0, 0);
  }

  /// One tooth further. The gear has six, so each round starts unseen.
  static Matrix4 _turn(double seconds) {
    final u = Curves.easeInOut.transform((seconds / .9).clamp(0.0, 1.0));
    return Matrix4.rotationZ(u * pi / 3);
  }

  @override
  Widget build(BuildContext context) {
    final icon = SvgPicture.asset("assets/images/pictures/$picture.svg",
        width: 38, height: 38);
    final move = this.move;

    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      // Only for a mouse: holding a finger down should just press the block.
      triggerMode: TooltipTriggerMode.manual,
      child: Transform.rotate(
        angle: tilt * pi / 180,
        child: RepaintBoundary(
          child: PopupTile(
            label: label,
            color: WorldStyle.white,
            shade: WorldStyle.whiteShade,
            size: const Size(52, 50),
            radius: 18,
            lip: 7,
            onTap: onTap,
            child: move == null ? icon : Restless(move: move, child: icon),
          ),
        ),
      ),
    );
  }
}
