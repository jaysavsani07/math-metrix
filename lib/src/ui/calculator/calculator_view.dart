import 'package:flutter/material.dart';
import 'package:mathgame/src/ui/calculator/calculator_provider.dart';
import 'package:mathgame/src/ui/play/number_game_view.dart';
import 'package:mathgame/src/ui/play/play_screen.dart';
import 'package:mathgame/src/ui/play/play_stage.dart';
import 'package:tuple/tuple.dart';

class CalculatorView extends StatelessWidget {
  final Tuple2<Color, Color> colorTuple;

  const CalculatorView({
    Key? key,
    required this.colorTuple,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return PlayScreen<CalculatorProvider>(
      create: (vsync, difficulty) =>
          CalculatorProvider(vsync: vsync, difficultyType: difficulty),
      title: "Calculator",
      howToPlay: "Answer before the block lands",
      example: "2+3",
      solution: (game) =>
          "${schoolSigns(game.currentState.question)} = ${game.currentState.answer}",
      builder: (game, best, pause) => NumberGameView(
        game: game,
        question: () => schoolSigns(game.currentState.question),
        answer: () => game.currentState.answer,
        best: best,
        onDigit: game.checkResult,
        onClear: game.clearResult,
        onDelete: game.backPress,
        onPause: pause,
      ),
    );
  }
}
