import 'package:flutter/material.dart';
import 'package:mathgame/src/core/app_constant.dart';

/// Colours and text style of the game screens. Each puzzle type is a world
/// with its own background and its own block colour.
class WorldStyle {
  final Color background;
  final Color shade;
  final Color block;
  final Color blockShade;

  const WorldStyle({
    required this.background,
    required this.shade,
    required this.block,
    required this.blockShade,
  });

  static const Color yellow = Color(0xffFFD23F);
  static const Color yellowShade = Color(0xffB98500);
  static const Color mint = Color(0xff8FF0C8);
  static const Color mintShade = Color(0xff3E9C78);
  static const Color coral = Color(0xffFFA08A);
  static const Color coralShade = Color(0xffB8503A);
  static const Color white = Color(0xffFFFFFF);
  static const Color whiteShade = Color(0xffA9B6E8);
  static const Color lilac = Color(0xffE6D8FF);
  static const Color lilacShade = Color(0xffA98BDD);
  static const Color ink = Color(0xff17204A);

  /// For what is not chosen, or switched off.
  static const Color idle = Color(0xffE6EBFC);
  static const Color idleShade = Color(0xffB9C4EC);

  static const WorldStyle math = WorldStyle(
    background: Color(0xff2456D6),
    shade: Color(0xff1B44AE),
    block: yellow,
    blockShade: yellowShade,
  );
  static const WorldStyle memory = WorldStyle(
    background: Color(0xff8E2CC9),
    shade: Color(0xff6D1C9C),
    block: mint,
    blockShade: mintShade,
  );
  static const WorldStyle brain = WorldStyle(
    background: Color(0xffC2218F),
    shade: Color(0xff92166B),
    block: coral,
    blockShade: coralShade,
  );

  static WorldStyle of(PuzzleType puzzleType) {
    switch (puzzleType) {
      case PuzzleType.MATH_PUZZLE:
        return math;
      case PuzzleType.MEMORY_PUZZLE:
        return memory;
      case PuzzleType.BRAIN_PUZZLE:
        return brain;
    }
  }

  static TextStyle text(
    double size, {
    Color color = Colors.white,
    double weight = 800,
  }) =>
      TextStyle(
        fontFamily: 'Rubik',
        // Rubik is one variable font file, so the weight is set on its axis.
        fontVariations: [FontVariation('wght', weight)],
        fontSize: size,
        height: 1.1,
        letterSpacing: 0,
        color: color,
      );
}
