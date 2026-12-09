import 'package:equatable/equatable.dart';

/// Gêneros que a Can Games API reconhece nos dados da Steam.
enum GenreId {
  action,
  adventure,
  rpg,
  strategy,
  racing,
  simulation;

  /// O id que a API usa é o próprio nome do valor ("action", "rpg"...).
  String get apiValue => name;

  static GenreId? fromApiValue(String value) {
    for (final genreId in values) {
      if (genreId.apiValue == value) {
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
