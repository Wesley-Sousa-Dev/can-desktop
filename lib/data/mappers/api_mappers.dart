import '../../domain/entities/collection_entry.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/genre.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/user_profile.dart';
import '../datasources/genre_local_data_source.dart';
import '../models/api_models.dart';

// Traduz o formato da Can Games API para as entidades do domínio. Tudo o que
// a API pode mandar incompleto é tratado aqui, para a interface não precisar
// desconfiar dos dados.

// A API pode repetir um gênero com nomes diferentes ("Action" e "Ação"); os
// nomes exibidos são sempre os da Can.
List<Genre> _toGenres(ApiGameModel apiGame) {
  final genreIds = <GenreId>{for (final apiGenre in apiGame.genres) ?GenreId.fromApiValue(apiGenre.id)};
  return [for (final genreId in genreIds) canGenres[genreId]!];
}

// O priceInCents da API já vem com desconto. O preço cheio sai de price.original,
// que só vale quando a moeda é o real.
int? toFullPriceInCents(ApiGameModel apiGame) {
  final currentPriceInCents = apiGame.priceInCents;
  if (currentPriceInCents == null) {
    return null;
  }
  final originalPrice = apiGame.price.original;
  if (apiGame.discountPercent > 0 && apiGame.price.currency == 'BRL' && originalPrice != null) {
    final originalPriceInCents = (originalPrice * 100).round();
    return originalPriceInCents > currentPriceInCents ? originalPriceInCents : currentPriceInCents;
  }
  return currentPriceInCents;
}

GameShowcase toGameShowcase(ApiGameModel apiGame) {
  final fullPriceInCents = toFullPriceInCents(apiGame);
  return GameShowcase(
    id: apiGame.id,
    title: apiGame.title,
    shortDescription: apiGame.shortDescription,
    developer: apiGame.developer,
    genres: _toGenres(apiGame),
    priceInCents: fullPriceInCents,
    currentPriceInCents: apiGame.priceInCents,
    // Sem preço em reais, um desconto sozinho não significa nada para quem compra.
    discountPercent: fullPriceInCents == null ? 0 : apiGame.discountPercent,
    coverImageUrl: apiGame.coverImageUrl,
    tags: apiGame.tags,
    publisher: apiGame.publisher,
    screenshotUrls: apiGame.screenshotUrls,
  );
}

SystemRequirements _toSystemRequirements(ApiSystemRequirementsModel apiRequirements) {
  return SystemRequirements(
    operatingSystem: apiRequirements.operatingSystem,
    processor: apiRequirements.processor,
    memory: apiRequirements.memory,
    graphics: apiRequirements.graphics,
    storage: apiRequirements.storage,
  );
}

GameDetails toGameDetails(ApiGameDetailsModel apiDetails) {
  final showcase = toGameShowcase(apiDetails.game);
  return GameDetails(
    id: showcase.id,
    title: showcase.title,
    shortDescription: showcase.shortDescription,
    developer: showcase.developer,
    genres: showcase.genres,
    priceInCents: showcase.priceInCents,
    currentPriceInCents: showcase.currentPriceInCents,
    discountPercent: showcase.discountPercent,
    coverImageUrl: showcase.coverImageUrl,
    tags: showcase.tags,
    publisher: showcase.publisher,
    screenshotUrls: showcase.screenshotUrls,
    aboutSections: [
      for (final section in apiDetails.aboutSections)
        if (section.text.trim().isNotEmpty) GameAboutSection(title: section.title, text: section.text),
    ],
    platforms: [for (final platform in apiDetails.platforms) ?Platform.fromApiValue(platform)],
    features: [for (final feature in apiDetails.features) ?GameFeature.fromApiValue(feature)],
    accessibilityFeatures: apiDetails.accessibilityFeatures,
    languages: [
      for (final language in apiDetails.languages)
        LanguageSupport(
          language: language.language,
          hasInterface: language.hasInterface,
          hasAudio: language.hasAudio,
          hasSubtitles: language.hasSubtitles,
        ),
    ],
    ageRating: AgeRating.fromApiValue(apiDetails.ageRating),
    ageRatingDescriptors: apiDetails.ageRatingDescriptors,
    minimumRequirements: _toSystemRequirements(apiDetails.minimumRequirements),
    recommendedRequirements: _toSystemRequirements(apiDetails.recommendedRequirements),
  );
}

UserProfile toUserProfile(JsonMap json) {
  return UserProfile(
    id: readString(json, 'id'),
    fullName: readString(json, 'fullName'),
    nickname: readString(json, 'nickname'),
    birthDate: readString(json, 'birthDate'),
    address: readString(json, 'address'),
    email: readString(json, 'email'),
    createdAt: readString(json, 'createdAt'),
  );
}

CollectionEntry toCollectionEntry(ApiCollectionEntryModel apiEntry) {
  return CollectionEntry(gameId: apiEntry.gameId, addedAt: apiEntry.addedAt, lastPlayedAt: apiEntry.lastPlayedAt);
}

Order toOrder(ApiOrderModel apiOrder, PaymentMethod requestedPaymentMethod) {
  return Order(
    id: apiOrder.id,
    gameIds: apiOrder.gameIds,
    paymentMethod: PaymentMethod.fromApiValue(apiOrder.paymentMethod) ?? requestedPaymentMethod,
    createdAt: apiOrder.createdAt,
    totalInCents: (apiOrder.total * 100).round(),
  );
}

/// Corpo de POST /cart e POST /wishlist: a API guarda o jogo para somar o pedido depois.
JsonMap toCollectionGameSnapshot(Game game) {
  return {'id': game.id, 'title': game.title, 'priceInCents': game.currentPriceInCents};
}
