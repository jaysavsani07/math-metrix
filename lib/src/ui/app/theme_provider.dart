import 'package:flutter/material.dart';
import 'package:mathgame/src/core/app_constant.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  DifficultyType difficultyType = DifficultyType.MEDIUM;

  final SharedPreferences sharedPreferences;

  ThemeProvider({required this.sharedPreferences}) {
    difficultyType =
        DifficultyType.values[sharedPreferences.getInt("difficulty") ?? 2];
  }

  Future<void> changeDifficulty(DifficultyType difficultyType) async {
    this.difficultyType = difficultyType;
    notifyListeners();
    await sharedPreferences.setInt("difficulty", difficultyType.index);
  }
}
