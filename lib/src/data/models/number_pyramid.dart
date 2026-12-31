class NumberPyramid {
  int id;
  List<NumPyramidCellModel> list;
  int remainingCell;

  /// The rows that already brought a point, counted from the bottom.
  final Set<int> finishedRows = {};

  NumberPyramid(this.id, this.list, this.remainingCell);

  /// The bricks of [row], which is one shorter than the row under it.
  List<NumPyramidCellModel> bricksOfRow(int row) {
    int start = 0;
    for (int i = 0; i < row; i++) {
      start += 7 - i;
    }
    return list.sublist(start, start + 7 - row);
  }
}

class NumPyramidCellModel {
  int id;
  String text;
  int numberOnCell;
  bool isActive;
  bool isCorrect;
  bool isHidden;
  bool isHint;
  bool isDone;

  NumPyramidCellModel(this.id, this.text, this.numberOnCell, this.isActive,
      this.isCorrect, this.isHidden, this.isHint, this.isDone);
}
