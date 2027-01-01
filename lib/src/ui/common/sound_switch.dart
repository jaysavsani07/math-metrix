import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mathgame/src/core/game_sound.dart';
import 'package:mathgame/src/core/world_style.dart';
import 'package:mathgame/src/ui/common/game_popup.dart';

/// Turns the music or the sounds on and off.
class SoundSwitch extends StatelessWidget {
  final String name;
  final String picture;
  final bool isMusic;

  /// Shows only the picture.
  final bool isSmall;

  const SoundSwitch.music({Key? key, this.isSmall = false})
      : name = "Music",
        picture = "music",
        isMusic = true,
        super(key: key);

  const SoundSwitch.sounds({Key? key, this.isSmall = false})
      : name = "Sounds",
        picture = "sound",
        isMusic = false,
        super(key: key);

  @override
  Widget build(BuildContext context) {
    final sound = GameSound.instance;
    return ValueListenableBuilder<bool>(
      valueListenable: isMusic ? sound.isMusicOn : sound.isOn,
      builder: (context, isOn, _) => PopupTile(
        label: name,
        isToggled: isOn,
        color: isOn ? WorldStyle.mint : WorldStyle.idle,
        shade: isOn ? WorldStyle.mintShade : WorldStyle.idleShade,
        size: isSmall ? const Size(88, 60) : const Size(139, 88),
        radius: isSmall ? 21 : 26,
        onTap: () {
          sound.play(GameEffect.tap);
          isMusic ? sound.setMusicOn(!isOn) : sound.setOn(!isOn);
        },
        child: isSmall
            ? _buildPicture(isOn, 36)
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildPicture(isOn, 46),
                  const SizedBox(width: 8),
                  _buildText(isOn),
                ],
              ),
      ),
    );
  }

  Widget _buildPicture(bool isOn, double size) {
    return Hop(
      isOn: isOn,
      child: Opacity(
        opacity: isOn ? 1 : .45,
        child: SvgPicture.asset(
          "assets/images/pictures/${picture}_${isOn ? "on" : "off"}.svg",
          width: size,
          height: size,
        ),
      ),
    );
  }

  Widget _buildText(bool isOn) {
    return SizedBox(
      width: 66,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name,
              style: WorldStyle.text(17, color: WorldStyle.ink, weight: 700)),
          const SizedBox(height: 2),
          Text(isOn ? "On" : "Off",
              style: WorldStyle.text(24, color: WorldStyle.ink)),
        ],
      ),
    );
  }
}

/// Lets [child] grow for a moment each time [isOn] changes.
class Hop extends StatefulWidget {
  final bool isOn;
  final Widget child;

  const Hop({Key? key, required this.isOn, required this.child})
      : super(key: key);

  @override
  State<Hop> createState() => _HopState();
}

class _HopState extends State<Hop> with SingleTickerProviderStateMixin {
  late final AnimationController _hop = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 240), value: 1);

  @override
  void didUpdateWidget(Hop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isOn != oldWidget.isOn &&
        !MediaQuery.disableAnimationsOf(context)) {
      _hop.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _hop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _hop,
      builder: (context, child) =>
          Transform.scale(scale: 1 + .2 * sin(_hop.value * pi), child: child),
      child: widget.child,
    );
  }
}
