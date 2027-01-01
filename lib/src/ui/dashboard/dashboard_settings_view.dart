import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mathgame/src/core/app_assets.dart';
import 'package:mathgame/src/core/app_constant.dart';
import 'package:mathgame/src/core/game_sound.dart';
import 'package:mathgame/src/core/world_style.dart';
import 'package:mathgame/src/ui/app/theme_provider.dart';
import 'package:mathgame/src/ui/common/game_popup.dart';
import 'package:mathgame/src/ui/common/math_riddle_view.dart';
import 'package:mathgame/src/ui/common/sound_switch.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

/// Opens the settings from a page's top bar.
void showSettings(BuildContext context) {
  GameSound.instance.play(GameEffect.tap);
  showGamePopup(context, const DashboardSettingsView());
}

/// Pop-up with everything that is not a game: speed, music, sounds, the Math
/// Riddle link and the app version.
class DashboardSettingsView extends StatefulWidget {
  const DashboardSettingsView({Key? key}) : super(key: key);

  @override
  State<DashboardSettingsView> createState() => _DashboardSettingsViewState();
}

class _DashboardSettingsViewState extends State<DashboardSettingsView> {
  final Future<PackageInfo> _packageInfo = PackageInfo.fromPlatform();
  bool _isRiddleOpen = false;

  void _showRiddle(bool value) => setState(() => _isRiddleOpen = value);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isRiddleOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _showRiddle(false);
      },
      child: _isRiddleOpen
          ? MathRiddleView(onBack: () => _showRiddle(false))
          : _buildSettings(context),
    );
  }

  Widget _buildSettings(BuildContext context) {
    final theme = context.watch<ThemeProvider>();

    return GamePopup(
      title: "Settings",
      color: WorldStyle.yellow,
      shade: WorldStyle.yellowShade,
      padding: const EdgeInsets.fromLTRB(20, 50, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text("Speed",
                style: WorldStyle.text(22, color: WorldStyle.ink)),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildSpeed(theme, "Easy", "turtle", DifficultyType.LOW),
              _buildSpeed(theme, "Medium", "rabbit", DifficultyType.MEDIUM),
              _buildSpeed(theme, "Hard", "rocket", DifficultyType.HIGH),
            ],
          ),
          const SizedBox(height: 10),
          Center(
            child: Semantics(
              liveRegion: true,
              child: Text(_speedText(theme.difficultyType),
                  style:
                      WorldStyle.text(17, color: WorldStyle.ink, weight: 600)),
            ),
          ),
          const SizedBox(height: 18),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SoundSwitch.music(),
              SoundSwitch.sounds(),
            ],
          ),
          const SizedBox(height: 18),
          //TODO Remove this when ios version of Math Riddle is live on App Store.
          if (defaultTargetPlatform == TargetPlatform.android) ...[
            _buildRiddleButton(),
            const SizedBox(height: 18),
          ],
          Center(
            child: FutureBuilder<PackageInfo>(
              future: _packageInfo,
              builder: (context, snapshot) => Text(
                "Math Matrix by Nividata"
                "${snapshot.hasData ? "  v${snapshot.data!.version}" : ""}",
                style: WorldStyle.text(14, color: WorldStyle.ink, weight: 500),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _speedText(DifficultyType type) {
    switch (type) {
      case DifficultyType.LOW:
        return "More time to answer";
      case DifficultyType.MEDIUM:
        return "Less time to answer";
      case DifficultyType.HIGH:
        return "Very little time to answer";
    }
  }

  static Widget _picture(String name, double size) => SvgPicture.asset(
        "assets/images/pictures/$name.svg",
        width: size,
        height: size,
      );

  Widget _buildSpeed(
      ThemeProvider theme, String name, String picture, DifficultyType type) {
    final isChosen = theme.difficultyType == type;
    return PopupTile(
      label: name,
      isSelected: isChosen,
      isDown: isChosen,
      color: isChosen ? WorldStyle.yellow : WorldStyle.idle,
      shade: isChosen ? WorldStyle.yellowShade : WorldStyle.idleShade,
      size: const Size(90, 104),
      radius: 24,
      onTap: () {
        GameSound.instance.play(GameEffect.tap);
        theme.changeDifficulty(type);
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Hop(isOn: isChosen, child: _picture(picture, 54)),
          const SizedBox(height: 6),
          Text(name, style: WorldStyle.text(19, color: WorldStyle.ink)),
        ],
      ),
    );
  }

  Widget _buildRiddleButton() {
    return PopupTile(
      label: "More games: Math Riddle",
      color: WorldStyle.lilac,
      shade: WorldStyle.lilacShade,
      size: const Size(290, 76),
      onTap: () {
        GameSound.instance.play(GameEffect.tap);
        _showRiddle(true);
      },
      child: Padding(
        padding: const EdgeInsets.only(left: 10, right: 10),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Image.asset(AppAssets.icAppMathRiddle, cacheWidth: 232),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("More games",
                      style: WorldStyle.text(15,
                          color: WorldStyle.ink, weight: 600)),
                  const SizedBox(height: 2),
                  Text("Math Riddle",
                      style: WorldStyle.text(22, color: WorldStyle.ink)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                size: 38, color: WorldStyle.ink),
          ],
        ),
      ),
    );
  }
}
