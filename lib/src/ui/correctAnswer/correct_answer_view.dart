import 'package:flutter/material.dart';
import 'package:mathgame/src/data/models/correct_answer.dart';
import 'package:mathgame/src/ui/correctAnswer/correct_answer_provider.dart';
import 'package:mathgame/src/ui/play/choice_game_view.dart';
import 'package:mathgame/src/ui/play/play_screen.dart';
import 'package:mathgame/src/ui/play/play_stage.dart';
import 'package:tuple/tuple.dart';

class CorrectAnswerView extends StatelessWidget {
  final Tuple2<Color, Color> colorTuple;

  const CorrectAnswerView({
    Key? key,
    required this.colorTuple,
  }) : super(key: key);

  /// The parts of the sum in reading order, with null for the missing number.
  static List<String?> _parts(Question question) {
    String? number(Operand operand) =>
        operand.isQuestionMark ? null : operand.value;
    return [
      number(question.firstOperand),
      question.firstOperator,
      number(question.secondOperand),
      if (question.secondOperator != null) ...[
        question.secondOperator,
        number(question.thirdOperand!),
      ],
      "=",
      "${question.answer}",
    ];
  }

  static GapSum _sum(CorrectAnswer puzzle) {
    final parts = _parts(puzzle.question);
    final gap = parts.indexOf(null);
    return GapSum(
      schoolSigns(parts.take(gap).join(" ")),
      schoolSigns(parts.skip(gap + 1).join(" ")),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PlayScreen<CorrectAnswerProvider>(
      create: (vsync, difficulty) =>
          CorrectAnswerProvider(vsync: vsync, difficultyType: difficulty),
      title: "Correct answer",
      howToPlay: "Tap the missing number before the block lands",
      example: "?+3",
      endsAtZero: true,
      solution: (game) => schoolSigns(_parts(game.currentState.question)
          .map((part) => part ?? "${game.currentState.answer}")
          .join(" ")),
      builder: (game, best, pause) => ChoiceGameView(
        game: game,
        sum: () => _sum(game.currentState),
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
