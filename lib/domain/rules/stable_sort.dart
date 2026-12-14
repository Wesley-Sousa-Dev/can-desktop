/// Ordena sem desfazer os empates. O List.sort do Dart não garante isso, e a
/// ordem em que a API devolve os jogos (a "recomendada") precisa ficar entre
/// os empates de qualquer outra ordem.
List<T> stableSorted<T>(Iterable<T> items, int Function(T first, T second) compare) {
  final indexedItems = items.indexed.toList();
  indexedItems.sort((first, second) {
    final comparison = compare(first.$2, second.$2);
    return comparison != 0 ? comparison : first.$1.compareTo(second.$1);
  });
  return [for (final (_, item) in indexedItems) item];
}
