import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mathgame/src/core/game_sound.dart';
import 'package:mathgame/src/core/world_style.dart';

/// A thick tile on a board. It pops in by [order] when the board is new, stays
/// pressed and yellow while chosen, and shrinks away when it is done.
class BoardTile extends StatelessWidget {
  final String text;
  final Size size;
  final double radius;
  final double lip;
  final double fontSize;
  final Color face;
  final Color shade;
  final bool isChosen;
  final bool isWrong;
  final bool isGone;

  /// Milliseconds before it pops in.
  final int order;
  final VoidCallback onTap;

  const BoardTile({
    Key? key,
    required this.text,
    required this.size,
    required this.radius,
    required this.lip,
    required this.fontSize,
    required this.isChosen,
    required this.isGone,
    required this.order,
    required this.onTap,
    this.face = WorldStyle.white,
    this.shade = WorldStyle.whiteShade,
    this.isWrong = false,
  }) : super(key: key);

  void _tap() {
    HapticFeedback.selectionClick();
    GameSound.instance.play(GameEffect.tap);
    onTap();
  }

  @override
  Widget build(BuildContext context) {
    final isStill = MediaQuery.disableAnimationsOf(context);
    final depth = isChosen ? lip * .2 : lip;
    final total = order + 220;

    final tile = Padding(
      padding: EdgeInsets.only(top: lip - depth, bottom: depth),
      child: Container(
        width: size.width,
        height: size.height,
        padding: const EdgeInsets.symmetric(horizontal: 5),
        decoration: BoxDecoration(
          color: isWrong
              ? const Color(0xffF2405A)
              : (isChosen ? WorldStyle.yellow : face),
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: isWrong
                  ? const Color(0xff8E1A2B)
                  : (isChosen ? WorldStyle.yellowShade : shade),
              offset: Offset(0, depth),
            ),
          ],
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(text,
                style: WorldStyle.text(fontSize,
                    color: isWrong ? Colors.white : WorldStyle.ink)),
          ),
        ),
      ),
    );

    return IgnorePointer(
      ignoring: isGone,
      child: Semantics(
        button: true,
        selected: isChosen,
        label: text,
        hidden: isGone,
        excludeSemantics: true,
        onTap: isGone ? null : _tap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _tap(),
          child: AnimatedScale(
            scale: isGone ? 0 : 1,
            duration: Duration(milliseconds: isStill ? 0 : 260),
            curve: Curves.easeInBack,
            child: isStill
                ? tile
                : TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: Duration(milliseconds: total),
                    curve:
                        Interval(order / total, 1, curve: Curves.easeOutBack),
                    builder: (context, scale, child) =>
                        Transform.scale(scale: scale, child: child),
                    child: tile,
                  ),
          ),
        ),
      ),
    );
  }
}
