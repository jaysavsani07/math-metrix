import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mathgame/src/core/world_style.dart';
import 'package:mathgame/src/ui/common/top_button.dart';

/// The gold cup. Grey while there is no score to be proud of yet.
class TrophyCup extends StatelessWidget {
  final double size;
  final bool isWon;

  const TrophyCup({Key? key, required this.size, this.isWon = true})
      : super(key: key);

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
      "assets/images/pictures/${isWon ? "trophy" : "trophy_empty"}.svg",
      width: size,
      height: size);
}

/// A score next to a cup, on a white block.
class TrophyBadge extends StatefulWidget {
  final int score;

  /// What a screen reader says.
  final String label;
  final double height;
  final double radius;
  final double lip;
  final double cupSize;
  final double fontSize;
  final EdgeInsets padding;
  final bool isWon;

  /// Whether the cup shakes every few seconds.
  final bool isRestless;

  /// Turns the block green, with a jump at the moment it becomes true.
  final bool isRecord;

  /// The total score, at the top of a page.
  const TrophyBadge.total({Key? key, required this.score})
      : label = "Total score $score",
        height = 50,
        radius = 18,
        lip = 7,
        cupSize = 34,
        fontSize = 26,
        padding = const EdgeInsets.only(left: 10, right: 16),
        isWon = true,
        isRestless = true,
        isRecord = false,
        super(key: key);

  /// The best score of a game, on its block.
  const TrophyBadge.game({Key? key, required this.score})
      : label = "Best score $score",
        height = 34,
        radius = 17,
        lip = 0,
        cupSize = 25,
        fontSize = 20,
        padding = const EdgeInsets.only(left: 7, right: 12),
        isWon = score > 0,
        isRestless = false,
        isRecord = false,
        super(key: key);

  /// The best score while playing.
  const TrophyBadge.best({
    Key? key,
    required this.score,
    required this.isRecord,
  })  : label = "Best $score",
        height = 40,
        radius = 15,
        lip = 5,
        cupSize = 27,
        fontSize = 21,
        padding = const EdgeInsets.only(left: 8, right: 12),
        isWon = true,
        isRestless = false,
        super(key: key);

  @override
  State<TrophyBadge> createState() => _TrophyBadgeState();
}

class _TrophyBadgeState extends State<TrophyBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _jump = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 420), value: 1);

  static Matrix4 _shake(double seconds) {
    final u = ((seconds - 4) / .7).clamp(0.0, 1.0);
    return Matrix4.rotationZ(sin(u * pi * 4) * .19 * (1 - u));
  }

  @override
  void didUpdateWidget(TrophyBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRecord &&
        !oldWidget.isRecord &&
        !MediaQuery.disableAnimationsOf(context)) {
      _jump.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _jump.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cup = TrophyCup(size: widget.cupSize, isWon: widget.isWon);
    return Semantics(
      label: widget.label,
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _jump,
        builder: (context, child) => Transform.scale(
            scale: 1 + .28 * sin(_jump.value * pi), child: child),
        child: Container(
          height: widget.height,
          margin: EdgeInsets.only(bottom: widget.lip),
          padding: widget.padding,
          decoration: BoxDecoration(
            color: widget.isRecord ? WorldStyle.mint : WorldStyle.white,
            borderRadius: BorderRadius.circular(widget.radius),
            boxShadow: [
              if (widget.lip > 0)
                BoxShadow(
                  color: widget.isRecord
                      ? WorldStyle.mintShade
                      : WorldStyle.whiteShade,
                  offset: Offset(0, widget.lip),
                ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              widget.isRestless ? Restless(move: _shake, child: cup) : cup,
              const SizedBox(width: 7),
              Text("${widget.score}",
                  style:
                      WorldStyle.text(widget.fontSize, color: WorldStyle.ink)),
            ],
          ),
        ),
      ),
    );
  }
}
