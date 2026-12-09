import 'package:equatable/equatable.dart';

/// Coleções da conta. O nome é também o caminho da rota na API (/cart, /wishlist, /library).
enum CollectionName {
  cart,
  wishlist,
  library;

  String get apiPath => '/$name';
}

/// Um jogo dentro de uma coleção do usuário: carrinho, lista de desejos ou biblioteca.
class CollectionEntry extends Equatable {
  const CollectionEntry({required this.gameId, required this.addedAt, this.lastPlayedAt});

  final String gameId;

  /// Momento em que o jogo entrou na coleção, em ISO 8601 com horário.
  final String addedAt;

  /// Só na biblioteca: a última vez que o jogo foi aberto. Fica nulo se nunca foi.
  final String? lastPlayedAt;

  CollectionEntry copyWith({String? lastPlayedAt}) {
    return CollectionEntry(gameId: gameId, addedAt: addedAt, lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt);
  }

  @override
  List<Object?> get props => [gameId, addedAt, lastPlayedAt];
}
