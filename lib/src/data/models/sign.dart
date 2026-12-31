class Sign {
  String firstDigit;
  String sign;
  String secondDigit;
  String answer;

  Sign({
    required this.firstDigit,
    required this.sign,
    required this.secondDigit,
    required this.answer,
  });

  /// Whether [other] makes the sum true. A few sums have two right signs,
  /// such as 6 * 1 = 6 and 6 / 1 = 6.
  bool isTrueWith(String other) =>
      other == sign ||
      (_valueOf("$firstDigit $other $secondDigit") - int.parse(answer)).abs() <
          1e-9;

  /// The value of a sum like "2 + 4 / 2"; times and divide go first.
  static double _valueOf(String sum) {
    final parts = sum.split(" ");
    double total = 0;
    double term = double.parse(parts.first);
    for (int i = 1; i + 1 < parts.length; i += 2) {
      final number = double.parse(parts[i + 1]);
      switch (parts[i]) {
        case "*":
          term *= number;
          break;
        case "/":
          term /= number;
          break;
        default:
          total += term;
          term = parts[i] == "-" ? -number : number;
      }
    }
    return total + term;
  }

  @override
  String toString() {
    return 'SignQandS{firstDigit: $firstDigit, sign: $sign, secondDigit: $secondDigit, answer: $answer} \n';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Sign &&
          runtimeType == other.runtimeType &&
          firstDigit == other.firstDigit &&
          sign == other.sign &&
          secondDigit == other.secondDigit;

  @override
  int get hashCode =>
      firstDigit.hashCode ^ sign.hashCode ^ secondDigit.hashCode;
}
