// Formato das respostas da Can Games API (repositório can-api). Fica separado
// das entidades do domínio: data/mappers/game_mapper.dart traduz um no outro,
// então uma mudança na API só mexe no mapeamento.
//
// A leitura é defensiva: um campo que falta vira vazio, e não um erro.

typedef JsonMap = Map<String, Object?>;

String readString(JsonMap json, String key) {
  final value = json[key];
  return value is String ? value : (value == null ? '' : '$value');
}

String? readNullableString(JsonMap json, String key) {
  final value = json[key];
  return value is String ? value : null;
}

int readInt(JsonMap json, String key) {
  final value = json[key];
  return value is num ? value.round() : 0;
}

int? readNullableInt(JsonMap json, String key) {
  final value = json[key];
  return value is num ? value.round() : null;
}

double? readNullableDouble(JsonMap json, String key) {
  final value = json[key];
  return value is num ? value.toDouble() : null;
}

bool? readNullableBool(JsonMap json, String key) {
  final value = json[key];
  return value is bool ? value : null;
}

List<String> readStringList(JsonMap json, String key) {
  final value = json[key];
  return value is List ? value.whereType<String>().toList() : const [];
}

List<JsonMap> readObjectList(JsonMap json, String key) {
  final value = json[key];
  return value is List ? value.whereType<JsonMap>().toList() : const [];
}

JsonMap readObject(JsonMap json, String key) {
  final value = json[key];
  return value is JsonMap ? value : const {};
}

class ApiGenreModel {
  const ApiGenreModel({required this.id, required this.name});

  factory ApiGenreModel.fromJson(JsonMap json) =>
      ApiGenreModel(id: readString(json, 'id'), name: readString(json, 'name'));

  final String id;
  final String name;
}

/// Valores na unidade da moeda (não em centavos).
class ApiPriceModel {
  const ApiPriceModel({required this.current, required this.original, required this.currency});

  factory ApiPriceModel.fromJson(JsonMap json) {
    return ApiPriceModel(
      current: readNullableDouble(json, 'current'),
      original: readNullableDouble(json, 'original'),
      currency: readString(json, 'currency'),
    );
  }

  final double? current;
  final double? original;
  final String currency;
}

class ApiReviewSummaryModel {
  const ApiReviewSummaryModel({required this.positivePercent, required this.totalReviews});

  factory ApiReviewSummaryModel.fromJson(JsonMap json) {
    return ApiReviewSummaryModel(
      positivePercent: readNullableInt(json, 'positivePercent'),
      totalReviews: readNullableInt(json, 'totalReviews'),
    );
  }

  final int? positivePercent;
  final int? totalReviews;
}

class ApiGameModel {
  const ApiGameModel({
    required this.id,
    required this.steamAppId,
    required this.title,
    required this.shortDescription,
    required this.developer,
    required this.genres,
    required this.priceInCents,
    required this.discountPercent,
    required this.coverImageUrl,
    required this.tags,
    required this.publisher,
    required this.screenshotUrls,
    required this.price,
    required this.releaseDate,
    required this.reviewSummary,
  });

  factory ApiGameModel.fromJson(JsonMap json) {
    return ApiGameModel(
      id: readString(json, 'id'),
      steamAppId: readNullableString(json, 'steamAppId'),
      title: readString(json, 'title'),
      shortDescription: readString(json, 'shortDescription'),
      developer: readString(json, 'developer'),
      genres: readObjectList(json, 'genres').map(ApiGenreModel.fromJson).toList(),
      priceInCents: readNullableInt(json, 'priceInCents'),
      discountPercent: readInt(json, 'discountPercent'),
      coverImageUrl: readNullableString(json, 'coverImageUrl'),
      tags: readStringList(json, 'tags'),
      publisher: readString(json, 'publisher'),
      screenshotUrls: readStringList(json, 'screenshotUrls'),
      price: ApiPriceModel.fromJson(readObject(json, 'price')),
      releaseDate: readString(json, 'releaseDate'),
      reviewSummary: json['reviewSummary'] is JsonMap
          ? ApiReviewSummaryModel.fromJson(json['reviewSummary']! as JsonMap)
          : null,
    );
  }

  final String id;
  final String? steamAppId;
  final String title;
  final String shortDescription;
  final String developer;
  final List<ApiGenreModel> genres;

  /// Preço a pagar, já com desconto, em centavos da moeda de [price]. Vem da
  /// Steam em reais; sem ele, da CheapShark em dólares (sem conversão).
  final int? priceInCents;
  final int discountPercent;
  final String? coverImageUrl;
  final List<String> tags;
  final String publisher;
  final List<String> screenshotUrls;
  final ApiPriceModel price;

  /// "2011-08-02", ou vazio quando a API não consegue ler a data da Steam.
  final String releaseDate;

  /// Nulo quando a CheapShark não traz as análises da Steam.
  final ApiReviewSummaryModel? reviewSummary;
}

class ApiAboutSectionModel {
  const ApiAboutSectionModel({required this.title, required this.text});

  factory ApiAboutSectionModel.fromJson(JsonMap json) {
    return ApiAboutSectionModel(title: readString(json, 'title'), text: readString(json, 'text'));
  }

  final String title;
  final String text;
}

class ApiLanguageSupportModel {
  const ApiLanguageSupportModel({
    required this.language,
    required this.hasInterface,
    required this.hasAudio,
    required this.hasSubtitles,
  });

  factory ApiLanguageSupportModel.fromJson(JsonMap json) {
    return ApiLanguageSupportModel(
      language: readString(json, 'language'),
      hasInterface: readNullableBool(json, 'hasInterface'),
      hasAudio: readNullableBool(json, 'hasAudio'),
      hasSubtitles: readNullableBool(json, 'hasSubtitles'),
    );
  }

  final String language;

  /// Nulo quando a Steam não informa. Hoje ela só marca a dublagem completa.
  final bool? hasInterface;
  final bool? hasAudio;
  final bool? hasSubtitles;
}

/// Requisitos de uma plataforma como texto, já sem o HTML da Steam: um item
/// por linha, quase sempre no formato "Rótulo: valor". Vazio quando a Steam não informa.
class ApiPlatformRequirementsModel {
  const ApiPlatformRequirementsModel({required this.minimum, required this.recommended});

  /// [platformName] é o trecho da chave da API: "Windows", "Mac" ou "Linux"
  /// (minimumWindowsRequirements, recommendedMacRequirements...).
  factory ApiPlatformRequirementsModel.fromJson(JsonMap json, String platformName) {
    return ApiPlatformRequirementsModel(
      minimum: readString(json, 'minimum${platformName}Requirements'),
      recommended: readString(json, 'recommended${platformName}Requirements'),
    );
  }

  final String minimum;
  final String recommended;
}

class ApiGameDetailsModel {
  const ApiGameDetailsModel({
    required this.game,
    required this.aboutSections,
    required this.platforms,
    required this.features,
    required this.accessibilityFeatures,
    required this.languages,
    required this.ageRating,
    required this.ageRatingDescriptors,
    required this.windowsRequirements,
    required this.macRequirements,
    required this.linuxRequirements,
  });

  factory ApiGameDetailsModel.fromJson(JsonMap json) {
    return ApiGameDetailsModel(
      game: ApiGameModel.fromJson(json),
      aboutSections: readObjectList(json, 'aboutSections').map(ApiAboutSectionModel.fromJson).toList(),
      platforms: readStringList(json, 'platforms'),
      features: readStringList(json, 'features'),
      accessibilityFeatures: readStringList(json, 'accessibilityFeatures'),
      languages: readObjectList(json, 'languages').map(ApiLanguageSupportModel.fromJson).toList(),
      ageRating: readNullableString(json, 'ageRating'),
      ageRatingDescriptors: readStringList(json, 'ageRatingDescriptors'),
      windowsRequirements: ApiPlatformRequirementsModel.fromJson(json, 'Windows'),
      macRequirements: ApiPlatformRequirementsModel.fromJson(json, 'Mac'),
      linuxRequirements: ApiPlatformRequirementsModel.fromJson(json, 'Linux'),
    );
  }

  final ApiGameModel game;
  final List<ApiAboutSectionModel> aboutSections;
  final List<String> platforms;
  final List<String> features;
  final List<String> accessibilityFeatures;
  final List<ApiLanguageSupportModel> languages;

  /// Classificação do DEJUS informada pela Steam: "l" (livre), "6", "10"...
  final String? ageRating;
  final List<String> ageRatingDescriptors;
  final ApiPlatformRequirementsModel windowsRequirements;
  final ApiPlatformRequirementsModel macRequirements;
  final ApiPlatformRequirementsModel linuxRequirements;
}

class ApiCollectionEntryModel {
  const ApiCollectionEntryModel({required this.gameId, required this.addedAt, required this.lastPlayedAt});

  factory ApiCollectionEntryModel.fromJson(JsonMap json) {
    return ApiCollectionEntryModel(
      gameId: readString(json, 'gameId'),
      addedAt: readString(json, 'addedAt'),
      lastPlayedAt: readNullableString(json, 'lastPlayedAt'),
    );
  }

  final String gameId;
  final String addedAt;
  final String? lastPlayedAt;
}

class ApiOrderTotalModel {
  const ApiOrderTotalModel({required this.currency, required this.totalInCents});

  factory ApiOrderTotalModel.fromJson(JsonMap json) {
    return ApiOrderTotalModel(currency: readString(json, 'currency'), totalInCents: readInt(json, 'totalInCents'));
  }

  final String currency;
  final int totalInCents;
}

class ApiOrderModel {
  const ApiOrderModel({
    required this.id,
    required this.gameIds,
    required this.paymentMethod,
    required this.createdAt,
    required this.totalsByCurrency,
  });

  factory ApiOrderModel.fromJson(JsonMap json) {
    return ApiOrderModel(
      id: readString(json, 'id'),
      gameIds: readStringList(json, 'gameIds'),
      paymentMethod: readString(json, 'paymentMethod'),
      createdAt: readString(json, 'createdAt'),
      totalsByCurrency: readObjectList(json, 'totalsByCurrency').map(ApiOrderTotalModel.fromJson).toList(),
    );
  }

  final String id;
  final List<String> gameIds;
  final String paymentMethod;
  final String createdAt;

  /// Um total por moeda do carrinho, sem conversão. Os campos "total" e
  /// "currency" da API ficam nulos quando há mais de uma moeda, então a Can não os usa.
  final List<ApiOrderTotalModel> totalsByCurrency;
}
