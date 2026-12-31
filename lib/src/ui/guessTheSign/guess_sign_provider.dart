import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:mathgame/src/core/game_sound.dart';
import 'package:mathgame/src/data/models/sign.dart';
import 'package:mathgame/src/core/app_constant.dart';
import 'package:mathgame/src/ui/app/game_provider.dart';

class GuessSignProvider extends GameProvider<Sign> {
  final DifficultyType difficultyType;

  GuessSignProvider({
    required TickerProvider vsync,
    required this.difficultyType,
  }) : super(
          vsync: vsync,
          gameCategoryType: GameCategoryType.GUESS_SIGN,
          difficultyType: difficultyType,
        ) {
    startGame();
  }

  bool currentStateAccepts(String sign) => currentState.isTrueWith(sign);

  void checkResult(String answer) async {
    if (timerStatus != TimerStatus.pause) {
      result = answer;
      notifyListeners();
      if (currentStateAccepts(result)) {
        GameSound.instance.correct();
        await Future.delayed(Duration(milliseconds: 300));
        loadNewDataIfRequired();
        if (timerStatus != TimerStatus.pause) {
          restartTimer();
        }
        notifyListeners();
      } else {
        wrongAnswer();
      }
    }
  }

  /// Takes a wrong answer away again.
  void clearResult() {
    result = "";
    notifyListeners();
  }
}
