import 'package:flutter/material.dart';
import 'package:mathgame/src/core/world_style.dart';
import 'package:mathgame/src/ui/guessTheSign/guess_sign_provider.dart';
import 'package:mathgame/src/ui/play/choice_game_view.dart';
import 'package:mathgame/src/ui/play/play_screen.dart';
import 'package:mathgame/src/ui/play/play_stage.dart';
import 'package:tuple/tuple.dart';

class GuessSignView extends StatelessWidget {
  final Tuple2<Color, Color> colorTuple;

  const GuessSignView({
    Key? key,
    required this.colorTuple,
  }) : super(key: key);

  static const WorldStyle _sky = WorldStyle(
    background: Color(0xff5FD3FF),
    shade: Color(0xff2683AD),
    block: Color(0xff5FD3FF),
    blockShade: Color(0xff2683AD),
  );

  @override
  Widget build(BuildContext context) {
    return PlayScreen<GuessSignProvider>(
      create: (vsync, difficulty) =>
          GuessSignProvider(vsync: vsync, difficultyType: difficulty),
      title: "Guess the sign?",
      howToPlay: "Tap the missing sign before the block lands",
      example: "4?2",
      endsAtZero: true,
      solution: (game) {
        final sum = game.currentState;
        return schoolSigns(
            "${sum.firstDigit} ${sum.sign} ${sum.secondDigit} = ${sum.answer}");
      },
      builder: (game, best, pause) => ChoiceGameView(
        game: game,
        sum: () => GapSum(
          schoolSigns(game.currentState.firstDigit),
          schoolSigns(
              "${game.currentState.secondDigit} = ${game.currentState.answer}"),
        ),
        choices: () => const ["+", "-", "*", "/"],
        tileStyles: const [
          WorldStyle.math,
          WorldStyle.brain,
          _sky,
          WorldStyle.memory,
        ],
        isRight: game.currentStateAccepts,
        best: best,
        onChoice: game.checkResult,
        onClear: game.clearResult,
        onPause: pause,
      ),
    );
  }
}
