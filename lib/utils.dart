extension IterableExtensions<T> on Iterable<T> {
  Iterable<R> mapIndexed<R>(R Function(int index, T item) f) sync* {
    int index = 0;
    for (final item in this) {
      yield f(index++, item);
    }
  }

  void forEachIndexed(void Function(int index, T item) f) {
    int index = 0;
    for (final item in this) {
      f(index++, item);
    }
  }
}
