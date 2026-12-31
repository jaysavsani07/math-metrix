import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:mathgame/src/core/game_sound.dart';
import 'package:mathgame/src/data/models/number_pyramid.dart';
import 'package:mathgame/src/core/app_constant.dart';

import 'package:mathgame/src/ui/app/game_provider.dart';

class NumberPyramidProvider extends GameProvider<NumberPyramid> {
  final DifficultyType difficultyType;

  NumberPyramidProvider({
    required TickerProvider vsync,
    required this.difficultyType,
  }) : super(
          vsync: vsync,
          gameCategoryType: GameCategoryType.NUMBER_PYRAMID,
          difficultyType: difficultyType,
        ) {
    startGame();
  }

  void pyramidBoxSelection(NumPyramidCellModel model) {
    if (model.isHint) {
      // you can't select/edit hint cell
      return;
    }
    //first find previously selected index
    var previouslySelectedCell =
        currentState.list.indexWhere((cell) => cell.isActive == true);
    if (!previouslySelectedCell.isNegative) {
      currentState.list[previouslySelectedCell].isActive = false;
    }
    currentState.list[model.id - 1].isActive = true;

    notifyListeners();
  }

  void pyramidBoxInputValue(String value) {
    var currentActiveCellIndex =
        currentState.list.indexWhere((cell) => cell.isActive == true);
    if (currentActiveCellIndex == -1) {
      return;
    }
    if (value != "Done") {
      // a changed brick has yet to be checked again
      currentState.list[currentActiveCellIndex].isDone = false;
      currentState.list[currentActiveCellIndex].isCorrect = false;
    }
    if (value == "Back") {
      // if clear is pressed then empty existing text value and return
      currentState.list[currentActiveCellIndex].text = "";
      notifyListeners();
      return;
    }
    var listOfCellWithValues =
        currentState.list.where((cell) => cell.text.isNotEmpty);

    if (value == "Done") {
      if (listOfCellWithValues.length == currentState.remainingCell) {
        checkCorrectValues();
        return;
      } else {
        return;
      }
    }

    var currentCellValue = currentState.list[currentActiveCellIndex].text;
    if (currentCellValue.isNotEmpty) {
      // check if already have value, then append
      var length = currentState.list[currentActiveCellIndex].text.length;
      if (length == 3) {
        // can't have more then 3 digits
        return;
      }
      currentState.list[currentActiveCellIndex].text = currentCellValue + value;
    } else {
      // fresh value
      currentState.list[currentActiveCellIndex].text = value;
    }

    _countFinishedRow(currentState.list[currentActiveCellIndex]);
    notifyListeners();
  }

  /// Gives a point for the row of [brick] once all its numbers are right. Each
  /// row counts one time, also when the player changes it afterwards.
  void _countFinishedRow(NumPyramidCellModel brick) {
    for (int row = 0; row < 7; row++) {
      final bricks = currentState.bricksOfRow(row);
      if (!bricks.contains(brick)) continue;
      final isFinished = bricks.every((cell) =>
          cell.isHint || int.tryParse(cell.text) == cell.numberOnCell);
      if (isFinished && currentState.finishedRows.add(row)) {
        addPartScore();
        GameSound.instance.correct();
      }
      return;
    }
  }

  Future<void> checkCorrectValues() async {
    for (int i = 0; i < currentState.list.length; i++) {
      if (!currentState.list[i].isHint) {
        if (!(currentState.list[i].numberOnCell ==
            int.parse(currentState.list[i].text))) {
          currentState.list[i].isCorrect = false;
          currentState.list[i].isDone = true;
        } else {
          currentState.list[i].isCorrect = true;
          currentState.list[i].isDone = true;
        }
      }
    }
    var correctVal = currentState.list.where((cell) => cell.isCorrect == true);

    if (correctVal.length == currentState.remainingCell) {
      GameSound.instance.correct();
      notifyListeners();
      await nextPuzzleAfter(const Duration(milliseconds: 500));
    } else {
      GameSound.instance.wrong();
      // go on with the first wrong brick
      pyramidBoxSelection(currentState.list
          .firstWhere((cell) => !cell.isHint && !cell.isCorrect));
    }
  }
}
