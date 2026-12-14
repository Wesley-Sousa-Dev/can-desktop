import '../../core/formatting/currency_format.dart';
import '../../core/formatting/text_format.dart';
import '../../domain/entities/collection_entry.dart';
import '../../domain/entities/game.dart';
import '../../domain/entities/game_installation.dart';
import '../../domain/entities/genre.dart';
import '../../domain/entities/money.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/user_profile.dart';
import '../datasources/genre_local_data_source.dart';
import '../models/api_models.dart';

// Traduz o formato da Can Games API para as entidades do domínio. Tudo o que
// a API pode mandar incompleto é tratado aqui, para a interface não precisar
// desconfiar dos dados.

// A API devolve os gêneros da Steam, com o id numérico dela. Só os gêneros da
// Can entram, com os nomes da Can; os outros (Indie, Casual...) ficam de fora.
List<Genre> _toGenres(ApiGameModel apiGame) {
  final genreIds = <GenreId>{for (final apiGenre in apiGame.genres) ?GenreId.fromSteamGenreId(apiGenre.id)};
  return [for (final genreId in genreIds) canGenres[genreId]!];
}

// A moeda só importa quando há preço. Jogos gratuitos e sem moeda informada ficam em reais.
String _toCurrencyCode(ApiGameModel apiGame) {
  final currency = apiGame.price.currency.trim().toUpperCase();
  return currency.isEmpty ? brazilianRealCode : currency;
}

// O priceInCents da API já vem com desconto, na moeda de price.currency. O
// preço cheio sai de price.original, que vem na mesma moeda, em unidades.
int? toFullPriceInCents(ApiGameModel apiGame) {
  final currentPriceInCents = apiGame.priceInCents;
  if (currentPriceInCents == null) {
    return null;
  }
  final originalPrice = apiGame.price.original;
  if (apiGame.discountPercent > 0 && originalPrice != null) {
    final originalPriceInCents = (originalPrice * 100).round();
    return originalPriceInCents > currentPriceInCents ? originalPriceInCents : currentPriceInCents;
  }
  return currentPriceInCents;
}

final RegExp _isoDatePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

// A API devolve "" quando não consegue ler a data da Steam; só datas
// completas ("2011-08-02") entram.
String? _toReleaseDate(ApiGameModel apiGame) {
  final releaseDate = apiGame.releaseDate.trim();
  return _isoDatePattern.hasMatch(releaseDate) && DateTime.tryParse(releaseDate) != null ? releaseDate : null;
}

ReviewSummary? _toReviewSummary(ApiGameModel apiGame) {
  final positivePercent = apiGame.reviewSummary?.positivePercent;
  final totalReviews = apiGame.reviewSummary?.totalReviews;
  if (positivePercent == null || totalReviews == null || totalReviews <= 0) {
    return null;
  }
  return ReviewSummary(positivePercent: positivePercent.clamp(0, 100), totalReviews: totalReviews);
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
    // Sem preço, um desconto sozinho não significa nada para quem compra.
    discountPercent: fullPriceInCents == null ? 0 : apiGame.discountPercent,
    currencyCode: _toCurrencyCode(apiGame),
    coverImageUrl: apiGame.coverImageUrl,
    releaseDate: _toReleaseDate(apiGame),
    reviewSummary: _toReviewSummary(apiGame),
    tags: apiGame.tags,
    publisher: apiGame.publisher,
    screenshotUrls: apiGame.screenshotUrls,
  );
}

// Rótulos que a Steam usa nos requisitos, em português e em inglês (depende de
// como a desenvolvedora preencheu), com o nome que a Can mostra. As chaves
// ficam sem acento e em minúsculas, como normalizeForSearch as deixa.
const Map<String, String> _requirementLabels = {
  'so': 'Sistema operacional',
  'os': 'Sistema operacional',
  'sistema operacional': 'Sistema operacional',
  'operating system': 'Sistema operacional',
  'processador': 'Processador',
  'processor': 'Processador',
  'cpu': 'Processador',
  'memoria': 'Memória',
  'memory': 'Memória',
  'ram': 'Memória',
  'placa de video': 'Placa de vídeo',
  'graficos': 'Placa de vídeo',
  'graphics': 'Placa de vídeo',
  'video card': 'Placa de vídeo',
  'gpu': 'Placa de vídeo',
  'armazenamento': 'Armazenamento',
  'espaco em disco': 'Armazenamento',
  'storage': 'Armazenamento',
  'hard drive': 'Armazenamento',
  'hard disk space': 'Armazenamento',
  'disk space': 'Armazenamento',
  'placa de som': 'Placa de som',
  'sound card': 'Placa de som',
  'sound': 'Placa de som',
  'rede': 'Rede',
  'network': 'Rede',
  'directx': 'DirectX',
  'outras observacoes': 'Outras observações',
  'observacoes adicionais': 'Outras observações',
  'additional notes': 'Outras observações',
  'other requirements': 'Outras observações',
};

// "Rótulo: valor", com o rótulo curto e sem dois-pontos. Exigir espaço depois
// dos dois-pontos evita partir endereços como "https://...".
final RegExp _labeledRequirementPattern = RegExp(r'^([^:]{1,40}):\s+(.+)$');

/// Lê o texto de requisitos da API (um item por linha, "Rótulo: valor") e
/// troca os rótulos conhecidos pelos da Can. Linhas sem rótulo, como
/// "Requer um processador de 64 bits", entram com o rótulo vazio.
List<RequirementItem> parseRequirementItems(String requirementsText) {
  final items = <RequirementItem>[];
  for (final rawLine in requirementsText.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty) {
      continue;
    }
    final match = _labeledRequirementPattern.firstMatch(line);
    if (match == null) {
      items.add(RequirementItem(label: '', value: line));
      continue;
    }
    // A Steam marca rótulos com "*" (nota de rodapé) e "®" (DirectX®).
    final rawLabel = match.group(1)!.replaceAll(RegExp('[*®™]'), '').trim();
    final label = _requirementLabels[normalizeForSearch(rawLabel)] ?? rawLabel;
    items.add(RequirementItem(label: label, value: match.group(2)!.trim()));
  }
  return items;
}

// A Steam guarda requisitos de plataformas que o jogo já não tem (o LIMBO
// traz os do Linux sem estar à venda para Linux), então só entram as
// plataformas em que o jogo está disponível. Sem plataformas informadas, entram todas.
List<PlatformRequirements> _toSystemRequirements(ApiGameDetailsModel apiDetails, List<Platform> availablePlatforms) {
  final requirementsByPlatform = {
    Platform.windows: apiDetails.windowsRequirements,
    Platform.macos: apiDetails.macRequirements,
    Platform.linux: apiDetails.linuxRequirements,
  };
  return [
    for (final MapEntry(key: platform, value: apiRequirements) in requirementsByPlatform.entries)
      if ((availablePlatforms.isEmpty || availablePlatforms.contains(platform)) &&
          (apiRequirements.minimum.trim().isNotEmpty || apiRequirements.recommended.trim().isNotEmpty))
        PlatformRequirements(
          platform: platform,
          minimum: parseRequirementItems(apiRequirements.minimum),
          recommended: parseRequirementItems(apiRequirements.recommended),
        ),
  ];
}

GameDetails toGameDetails(ApiGameDetailsModel apiDetails) {
  final showcase = toGameShowcase(apiDetails.game);
  final platforms = [for (final platform in apiDetails.platforms) ?Platform.fromApiValue(platform)];
  return GameDetails(
    id: showcase.id,
    title: showcase.title,
    shortDescription: showcase.shortDescription,
    developer: showcase.developer,
    genres: showcase.genres,
    priceInCents: showcase.priceInCents,
    currentPriceInCents: showcase.currentPriceInCents,
    discountPercent: showcase.discountPercent,
    currencyCode: showcase.currencyCode,
    coverImageUrl: showcase.coverImageUrl,
    releaseDate: showcase.releaseDate,
    reviewSummary: showcase.reviewSummary,
    tags: showcase.tags,
    publisher: showcase.publisher,
    screenshotUrls: showcase.screenshotUrls,
    aboutSections: [
      for (final section in apiDetails.aboutSections)
        if (section.text.trim().isNotEmpty) GameAboutSection(title: section.title, text: section.text),
    ],
    platforms: platforms,
    // Um Set, porque duas categorias da Steam podem virar o mesmo recurso.
    features: {for (final feature in apiDetails.features) ?GameFeature.fromApiValue(feature)}.toList(),
    accessibilityFeatures: {
      for (final feature in apiDetails.accessibilityFeatures) ?AccessibilityFeature.fromApiValue(feature),
    }.toList(),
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
    systemRequirements: _toSystemRequirements(apiDetails, platforms),
  );
}

/// Instalador de GET /library/packages. Sem executável ou sem SHA-256, o
/// pacote não pode ser instalado com segurança e é ignorado.
GamePackage? toGamePackage(JsonMap json) {
  final gamePackage = GamePackage(
    gameId: readString(json, 'gameId'),
    version: readString(json, 'version'),
    executable: readString(json, 'executable'),
    sizeInBytes: readInt(json, 'sizeInBytes'),
    sha256: readString(json, 'sha256').toLowerCase(),
  );
  final isComplete =
      gamePackage.gameId.isNotEmpty && gamePackage.executable.isNotEmpty && gamePackage.sha256.isNotEmpty;
  return isComplete ? gamePackage : null;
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
    totals: [
      for (final total in apiOrder.totalsByCurrency)
        MoneyAmount(amountInCents: total.totalInCents, currencyCode: total.currency),
    ],
  );
}

/// Corpo de POST /cart e POST /wishlist: a API guarda o jogo para somar o
/// pedido depois. A moeda vai junto, porque ela soma cada moeda separada.
JsonMap toCollectionGameSnapshot(Game game) {
  return {
    'id': game.id,
    'title': game.title,
    'priceInCents': game.currentPriceInCents,
    'price': {'currency': game.currencyCode},
  };
}
