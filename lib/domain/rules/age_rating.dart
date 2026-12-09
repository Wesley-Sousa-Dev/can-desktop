import '../entities/game.dart';

// Textos oficiais da Classificação Indicativa brasileira.
String describeAgeRating(AgeRating ageRating) {
  if (ageRating == AgeRating.free) {
    return 'Livre para todos os públicos';
  }
  return 'Não recomendado para menores de ${ageRating.label} anos';
}
