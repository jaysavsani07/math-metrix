import 'package:flutter/material.dart';
import 'package:mathgame/src/ui/play/choice_game_view.dart';
import 'package:mathgame/src/ui/play/play_screen.dart';
import 'package:mathgame/src/ui/squareRoot/square_root_provider.dart';
import 'package:tuple/tuple.dart';

class SquareRootView extends StatelessWidget {
  final Tuple2<Color, Color> colorTuple;

  const SquareRootView({
    Key? key,
    required this.colorTuple,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return PlayScreen<SquareRootProvider>(
      create: (vsync, difficulty) =>
          SquareRootProvider(vsync: vsync, difficultyType: difficulty),
      title: "Square root",
      howToPlay: "Which number times itself makes 9? It is 3",
      example: "√9",
      endsAtZero: true,
      solution: (game) {
        final root = game.currentState.answer;
        return "$root × $root = ${game.currentState.question}";
      },
      builder: (game, best, pause) => ChoiceGameView(
        game: game,
        sum: () => GapSum("=", "", root: game.currentState.question),
        choices: () => [
          game.currentState.firstAns,
          game.currentState.secondAns,
          game.currentState.thirdAns,
          game.currentState.fourthAns,
        ],
        isRight: (choice) => int.parse(choice) == game.currentState.answer,
        best: best,
        onChoice: game.checkResult,
        onClear: game.clearResult,
        onPause: pause,
      ),
    );
  }
}
