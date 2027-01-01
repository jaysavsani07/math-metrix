import 'dart:math';

import 'package:flutter/material.dart';
import 'package:mathgame/src/core/app_assets.dart';
import 'package:mathgame/src/core/game_sound.dart';
import 'package:mathgame/src/core/world_style.dart';
import 'package:mathgame/src/ui/common/game_popup.dart';
import 'package:store_redirect/store_redirect.dart';

/// Pop-up about our other game, with a button to its store page.
class MathRiddleView extends StatefulWidget {
  final VoidCallback onBack;

  const MathRiddleView({Key? key, required this.onBack}) : super(key: key);

  @override
  State<MathRiddleView> createState() => _MathRiddleViewState();
}

class _MathRiddleViewState extends State<MathRiddleView>
    with SingleTickerProviderStateMixin {
  /// One slow round of the picture's sway.
  late final AnimationController _sway =
      AnimationController(vsync: this, duration: const Duration(seconds: 3));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _sway.reset();
    } else if (!_sway.isAnimating) {
      _sway.repeat();
    }
  }

  @override
  void dispose() {
    _sway.dispose();
    super.dispose();
  }

  void _openStore() {
    GameSound.instance.play(GameEffect.tap);
    StoreRedirect.redirect(
        androidAppId: "com.mathgame.riddles.puzzles.brain.teasers");
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return GamePopup(
      title: "Math Riddle",
      color: WorldStyle.lilac,
      shade: WorldStyle.lilacShade,
      padding: const EdgeInsets.fromLTRB(24, 58, 24, 26),
      onBack: widget.onBack,
      child: Column(
        children: [
          Container(
            width: 176,
            height: 176,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xffF3EDFF),
              borderRadius: BorderRadius.circular(46),
            ),
            child: AnimatedBuilder(
              animation: _sway,
              builder: (context, child) {
                final turn = sin(_sway.value * 2 * pi);
                return Transform.translate(
                  offset: Offset(0, turn * 5),
                  child: Transform.rotate(angle: turn * .06, child: child),
                );
              },
              child: Image.asset(AppAssets.icAppMathRiddle,
                  width: 160, height: 160, cacheWidth: 640),
            ),
          ),
          const SizedBox(height: 22),
          Text("Like puzzles?",
              style: WorldStyle.text(24, color: WorldStyle.ink)),
          const SizedBox(height: 8),
          Text("Try our other game, full of number riddles",
              textAlign: TextAlign.center,
              style: WorldStyle.text(18, color: WorldStyle.ink, weight: 600)
                  .copyWith(height: 1.35)),
          const SizedBox(height: 22),
          PopupTile(
            label: "Get the game",
            color: WorldStyle.yellow,
            shade: WorldStyle.yellowShade,
            size: const Size(266, 78),
            radius: 32,
            lip: 12,
            onTap: _openStore,
            child: Text("Get the game",
                style: WorldStyle.text(28, color: WorldStyle.ink)),
          ),
        ],
      ),
    );
  }
}
