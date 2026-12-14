import 'package:can_desktop/data/datasources/genre_local_data_source.dart';
import 'package:can_desktop/domain/entities/game.dart';
import 'package:can_desktop/domain/entities/genre.dart';

/// Jogo de teste: só os campos que cada teste precisa mudar.
GameShowcase buildGame({
  String id = '1',
  String title = 'Jogo',
  int? priceInCents = 5000,
  int? currentPriceInCents = 5000,
  int discountPercent = 0,
  String currencyCode = 'BRL',
  String? releaseDate,
  ReviewSummary? reviewSummary,
  List<GenreId> genreIds = const [],
  List<String> tags = const [],
  List<String> screenshotUrls = const [],
  String developer = 'Estúdio',
}) {
  return GameShowcase(
    id: id,
    title: title,
    shortDescription: '',
    developer: developer,
    genres: [for (final genreId in genreIds) canGenres[genreId]!],
    priceInCents: priceInCents,
    currentPriceInCents: currentPriceInCents,
    discountPercent: discountPercent,
    currencyCode: currencyCode,
    releaseDate: releaseDate,
    reviewSummary: reviewSummary,
    coverImageUrl: null,
    tags: tags,
    publisher: '',
    screenshotUrls: screenshotUrls,
  );
}
