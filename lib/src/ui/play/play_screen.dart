import 'package:flutter/material.dart';
import 'package:mathgame/src/core/app_constant.dart';
import 'package:mathgame/src/core/world_style.dart';
import 'package:mathgame/src/ui/app/game_provider.dart';
import 'package:mathgame/src/ui/app/theme_provider.dart';
import 'package:mathgame/src/ui/dashboard/dashboard_provider.dart';
import 'package:mathgame/src/ui/play/play_pages.dart';
import 'package:provider/provider.dart';
import 'package:vsync_provider/vsync_provider.dart';

/// Creates the game [T] and puts its how-to-play, pause and game-over pages
/// around the view made by [builder].
class PlayScreen<T extends GameProvider> extends StatelessWidget {
  final T Function(TickerProvider vsync, DifficultyType difficulty) create;
  final String title;
  final String howToPlay;
  final String example;

  /// Takes the place of [example] when text cannot show it.
  final Widget? exampleView;

  /// A worked sum on the how-to-play page, with its steps below it.
  final String? sum;
  final String sumSteps;

  /// What a right answer brings, as told on the how-to-play page.
  final String reward;

  /// The points of a right answer on that page, when they are not simply the
  /// score of the game.
  final String? rewardSign;

  /// The last line on that page, when it is not the usual wrong answer.
  final String? penalty;
  final String? penaltySign;
  final WorldStyle penaltyStyle;

  /// Whether a wrong answer without any points ends the game.
  final bool endsAtZero;

  /// The puzzle that ended the game, with its answer, as text or as a picture.
  final String Function(T game)? solution;
  final Widget Function(T game)? solutionView;
  final Widget Function(T game, int Function() best, VoidCallback pause)
      builder;

  const PlayScreen({
    Key? key,
    required this.create,
    required this.title,
    required this.howToPlay,
    this.example = "",
    this.exampleView,
    this.solution,
    this.solutionView,
    required this.builder,
    this.sum,
    this.sumSteps = "",
    this.reward = "Right answer",
    this.rewardSign,
    this.penalty,
    this.penaltySign,
    this.penaltyStyle = WorldStyle.brain,
    this.endsAtZero = false,
  })  : assert((solution == null) != (solutionView == null)),
        super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        const VsyncProvider(),
        ChangeNotifierProvider<T>(
          create: (context) => create(VsyncProvider.of(context),
              context.read<ThemeProvider>().difficultyType),
        ),
      ],
      child: Builder(builder: (context) {
        final game = context.read<T>();
        final dashboard = context.read<DashboardProvider>();
        final category = dashboard.list
            .firstWhere((e) => e.gameCategoryType == game.gameCategoryType);
        int best() => category.scoreboard.highestScore;

        return PlayPages<T>(
          title: title,
          icon: category.icon,
          howToPlay: howToPlay,
          example: exampleView ??
              Text(example, style: WorldStyle.text(26, color: WorldStyle.ink)),
          sum: sum,
          sumSteps: sumSteps,
          reward: reward,
          rewardSign: rewardSign,
          penalty: penalty,
          penaltySign: penaltySign,
          penaltyStyle: penaltyStyle,
          endsAtZero: endsAtZero,
          best: best,
          solution: () =>
              solutionView?.call(game) ??
              Text(solution!(game),
                  style: WorldStyle.text(28, color: WorldStyle.ink)),
          child: builder(game, best, () {
            if (game.timerStatus == TimerStatus.play) game.pauseResumeGame();
          }),
        );
      }),
    );
  }
}
