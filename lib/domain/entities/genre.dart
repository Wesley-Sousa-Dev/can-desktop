import 'package:equatable/equatable.dart';

/// Gêneros da Can. São gêneros da Steam: a API devolve os gêneros de cada jogo
/// com o id numérico da Steam e aceita esse id no filtro (?genre=1).
enum GenreId {
  action('action', '1'),
  adventure('adventure', '25'),
  rpg('rpg', '3'),
  strategy('strategy', '2'),
  racing('racing', '9'),
  simulation('simulation', '28');

  const GenreId(this.slug, this.steamGenreId);

  /// Usado nos endereços das telas (/genres/action), os mesmos do site.
  final String slug;

  /// Id do gênero na Steam, como a API o devolve e o aceita no filtro.
  final String steamGenreId;

  static GenreId? fromSlug(String value) {
    for (final genreId in values) {
      if (genreId.slug == value) {
        return genreId;
      }
    }
    return null;
  }

  static GenreId? fromSteamGenreId(String value) {
    for (final genreId in values) {
      if (genreId.steamGenreId == value) {
        return genreId;
      }
    }
    return null;
  }
}

class Genre extends Equatable {
  const Genre({required this.id, required this.name});

  final GenreId id;

  /// Nome em português, como a Can mostra.
  final String name;

  @override
  List<Object?> get props => [id, name];
}
