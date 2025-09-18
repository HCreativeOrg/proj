class Either<T1, T2> {
  final T1? _value1;
  final T2? _value2;

  Either.first(this._value1) : _value2 = null;
  Either.second(this._value2) : _value1 = null;

  bool get isFirst => _value1 != null;
  bool get isSecond => _value2 != null;

  T1 get first {
    if (_value1 == null) {
      throw StateError('No value present in first');
    }
    return _value1;
  }

  T2 get second {
    if (_value2 == null) {
      throw StateError('No value present in second');
    }
    return _value2;
  }
}