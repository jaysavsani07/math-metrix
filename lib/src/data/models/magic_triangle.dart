class MagicTriangle {
  late bool is3x3;

  List<MagicTriangleGrid> listGrid;
  List<MagicTriangleInput> listTriangle;
  late int availableDigit;
  int answer;

  MagicTriangle({
    required this.listGrid,
    required this.listTriangle,
    required this.answer,
  }) {
    this.availableDigit = listGrid.length;
    this.is3x3 = listGrid.length == 6 ? true : false;
  }

  /// The places on each side of the small triangle.
  static const List<List<int>> sides = [
    [0, 1, 3],
    [3, 4, 5],
    [5, 2, 0],
  ];

  /// Numbers for the six places that make every side of the small triangle
  /// right.
  List<int> solve() =>
      _place(const [], [for (final digit in listGrid) int.parse(digit.value)])!;

  List<int>? _place(List<int> placed, List<int> left) {
    if (left.isEmpty) {
      final isRight = sides.every((side) =>
          side.fold<int>(0, (sum, place) => sum + placed[place]) == answer);
      return isRight ? placed : null;
    }
    for (final number in left) {
      final result = _place([...placed, number], [...left]..remove(number));
      if (result != null) return result;
    }
    return null;
  }

  bool checkTotal() {
    if (is3x3) {
      int sumOfLeftSide = (int.parse(listTriangle[0].value) +
          int.parse(listTriangle[1].value) +
          int.parse(listTriangle[3].value));
      int sumOfRightSide = (int.parse(listTriangle[0].value) +
          int.parse(listTriangle[2].value) +
          int.parse(listTriangle[5].value));
      int sumOfBottomSide = (int.parse(listTriangle[3].value) +
          int.parse(listTriangle[4].value) +
          int.parse(listTriangle[5].value));
      if (answer == sumOfLeftSide &&
          answer == sumOfRightSide &&
          answer == sumOfBottomSide) {
        return true;
      } else {
        return false;
      }
    } else {
      int sumOfLeftSide = (int.parse(listTriangle[0].value) +
          int.parse(listTriangle[1].value) +
          int.parse(listTriangle[3].value) +
          int.parse(listTriangle[5].value));
      int sumOfRightSide = (int.parse(listTriangle[0].value) +
          int.parse(listTriangle[2].value) +
          int.parse(listTriangle[4].value) +
          int.parse(listTriangle[8].value));
      int sumOfBottomSide = (int.parse(listTriangle[5].value) +
          int.parse(listTriangle[6].value) +
          int.parse(listTriangle[7].value) +
          int.parse(listTriangle[8].value));
      if (answer == sumOfLeftSide &&
          answer == sumOfRightSide &&
          answer == sumOfBottomSide) {
        return true;
      } else {
        return false;
      }
    }
  }
}

class MagicTriangleGrid {
  String value;
  bool isVisible;

  MagicTriangleGrid(this.value, this.isVisible);
}

class MagicTriangleInput {
  bool isActive;
  String value;

  MagicTriangleInput(this.isActive, this.value);
}
