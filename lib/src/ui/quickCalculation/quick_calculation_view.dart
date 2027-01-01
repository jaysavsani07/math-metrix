import 'package:flutter/material.dart';
import 'package:mathgame/src/ui/app/time_provider.dart';
import 'package:mathgame/src/ui/play/play_screen.dart';
import 'package:mathgame/src/ui/play/play_stage.dart';
import 'package:mathgame/src/ui/play/queue_game_view.dart';
import 'package:mathgame/src/ui/quickCalculation/quick_calculation_provider.dart';
import 'package:tuple/tuple.dart';

class QuickCalculationView extends StatelessWidget {
  final Tuple2<Color, Color> colorTuple;

  const QuickCalculationView({
    Key? key,
    required this.colorTuple,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return PlayScreen<QuickCalculationProvider>(
      create: (vsync, difficulty) =>
          QuickCalculationProvider(vsync: vsync, difficultyType: difficulty),
      title: "Quick calculation",
      howToPlay: "One long clock! Solve as many as you can",
      example: "2+3",
      reward: "Right answer, and a little more time",
      solution: (game) =>
          "${schoolSigns(game.currentState.question)} = ${game.currentState.answer}",
      builder: (game, best, pause) => QueueGameView(
        game: game,
        // The game always keeps one more question ready in its list.
        item: (ahead) {
          final puzzle = game.list[game.index + ahead];
          return QueueItem(schoolSigns(puzzle.question), puzzle.answer);
        },
        best: best,
        onDigit: game.checkResult,
        onClear: game.clearResult,
        onDelete: game.backPress,
        onPause: pause,
        bonus: "+${_seconds(game.totalTime * TimeProvider.bonus)} s",
      ),
    );
  }

  static String _seconds(double time) =>
      time.toStringAsFixed(1).replaceFirst(".0", "");
}
