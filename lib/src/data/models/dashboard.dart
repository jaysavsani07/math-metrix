import 'package:flutter/cupertino.dart';
import 'package:mathgame/src/core/app_constant.dart';
import 'package:tuple/tuple.dart';

class Dashboard {
  final String title;
  final PuzzleType puzzleType;
  final Tuple2<Color, Color> colorTuple;

  Dashboard({
    required this.puzzleType,
    required this.colorTuple,
    required this.title,
  });
}
