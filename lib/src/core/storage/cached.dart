/// A locally stored value together with the moment the server sent it.
final class Cached<T> {
  const Cached(this.data, this.savedAt);

  final T data;
  final DateTime savedAt;

  bool isOlderThan(Duration age, {DateTime? now}) =>
      (now ?? DateTime.now()).difference(savedAt) >= age;

  Cached<R> map<R>(R Function(T data) convert) =>
      Cached<R>(convert(data), savedAt);
}
