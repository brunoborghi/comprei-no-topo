/// Exact rational over the decimal representation received from the model.
/// Conversion to double belongs at the presentation boundary only.
final class Amount implements Comparable<Amount> {
  final BigInt numerator, denominator;
  Amount._(this.numerator, this.denominator);
  factory Amount._reduce(BigInt n, BigInt d) {
    final gcd = n.gcd(d);
    return Amount._(n ~/ gcd, d ~/ gcd);
  }
  static final zero = Amount.of(0),
      one = Amount.of(1),
      hundred = Amount.of(100);
  factory Amount.of(num value) {
    if (!value.isFinite) throw ArgumentError('Número inválido');
    final parts = value.toString().toLowerCase().split('e');
    final digits = parts.first.split('.');
    final scale =
        (digits.length == 2 ? digits.last.length : 0) -
        (parts.length == 2 ? int.parse(parts.last) : 0);
    final n = BigInt.parse(digits.join(), radix: 10);
    final factor = BigInt.from(10).pow(scale.abs());
    return scale < 0
        ? Amount._(n * factor, BigInt.one)
        : Amount._reduce(n, factor);
  }
  static Amount? read(num? n) => n != null && n.isFinite ? Amount.of(n) : null;
  static Amount sum(Iterable<Amount> values) =>
      values.fold(zero, (a, b) => a + b);
  Amount operator +(Amount b) => Amount._reduce(
    numerator * b.denominator + b.numerator * denominator,
    denominator * b.denominator,
  );
  Amount operator -(Amount b) => Amount._reduce(
    numerator * b.denominator - b.numerator * denominator,
    denominator * b.denominator,
  );
  Amount operator *(Amount b) =>
      Amount._reduce(numerator * b.numerator, denominator * b.denominator);
  Amount over(Amount b) {
    if (!b.positive) throw ArgumentError('Base não positiva');
    return Amount._reduce(numerator * b.denominator, denominator * b.numerator);
  }

  bool get positive => numerator > BigInt.zero;
  @override
  int compareTo(Amount other) =>
      (numerator * other.denominator).compareTo(other.numerator * denominator);
  @override
  bool operator ==(Object other) =>
      other is Amount &&
      numerator == other.numerator &&
      denominator == other.denominator;
  @override
  int get hashCode => Object.hash(numerator, denominator);
}
