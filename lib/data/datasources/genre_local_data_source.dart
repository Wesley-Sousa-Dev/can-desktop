import '../../domain/entities/genre.dart';

// Nomes em português dos gêneros que a API reconhece. A Steam não tem
// "quebra-cabeça" nem "terror" como gênero (só como marcador), então eles não entram.
const Map<GenreId, Genre> canGenres = {
  GenreId.action: Genre(id: GenreId.action, name: 'Ação'),
  GenreId.adventure: Genre(id: GenreId.adventure, name: 'Aventura'),
  GenreId.rpg: Genre(id: GenreId.rpg, name: 'RPG'),
  GenreId.strategy: Genre(id: GenreId.strategy, name: 'Estratégia'),
  GenreId.racing: Genre(id: GenreId.racing, name: 'Corrida'),
  GenreId.simulation: Genre(id: GenreId.simulation, name: 'Simulação'),
};
