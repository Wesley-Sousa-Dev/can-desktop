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

bool readBool(JsonMap json, String key) => json[key] == true;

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
    );
  }

  final String id;
  final String? steamAppId;
  final String title;
  final String shortDescription;
  final String developer;
  final List<ApiGenreModel> genres;

  /// Preço a pagar, já com desconto, em centavos de real. Nulo quando a fonte não traz o preço em reais.
  final int? priceInCents;
  final int discountPercent;
  final String? coverImageUrl;
  final List<String> tags;
  final String publisher;
  final List<String> screenshotUrls;
  final ApiPriceModel price;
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
      hasInterface: readBool(json, 'hasInterface'),
      hasAudio: readBool(json, 'hasAudio'),
      hasSubtitles: readBool(json, 'hasSubtitles'),
    );
  }

  final String language;
  final bool hasInterface;
  final bool hasAudio;
  final bool hasSubtitles;
}

class ApiSystemRequirementsModel {
  const ApiSystemRequirementsModel({
    required this.operatingSystem,
    required this.processor,
    required this.memory,
    required this.graphics,
    required this.storage,
  });

  factory ApiSystemRequirementsModel.fromJson(JsonMap json) {
    return ApiSystemRequirementsModel(
      operatingSystem: readString(json, 'operatingSystem'),
      processor: readString(json, 'processor'),
      memory: readString(json, 'memory'),
      graphics: readString(json, 'graphics'),
      storage: readString(json, 'storage'),
    );
  }

  final String operatingSystem;
  final String processor;
  final String memory;
  final String graphics;
  final String storage;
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
    required this.minimumRequirements,
    required this.recommendedRequirements,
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
      minimumRequirements: ApiSystemRequirementsModel.fromJson(readObject(json, 'minimumRequirements')),
      recommendedRequirements: ApiSystemRequirementsModel.fromJson(readObject(json, 'recommendedRequirements')),
    );
  }

  final ApiGameModel game;
  final List<ApiAboutSectionModel> aboutSections;
  final List<String> platforms;
  final List<String> features;
  final List<String> accessibilityFeatures;
  final List<ApiLanguageSupportModel> languages;
  final String? ageRating;
  final List<String> ageRatingDescriptors;
  final ApiSystemRequirementsModel minimumRequirements;
  final ApiSystemRequirementsModel recommendedRequirements;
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

class ApiOrderModel {
  const ApiOrderModel({
    required this.id,
    required this.gameIds,
    required this.paymentMethod,
    required this.createdAt,
    required this.total,
  });

  factory ApiOrderModel.fromJson(JsonMap json) {
    return ApiOrderModel(
      id: readString(json, 'id'),
      gameIds: readStringList(json, 'gameIds'),
      paymentMethod: readString(json, 'paymentMethod'),
      createdAt: readString(json, 'createdAt'),
      total: readNullableDouble(json, 'total') ?? 0,
    );
  }

  final String id;
  final List<String> gameIds;
  final String paymentMethod;
  final String createdAt;

  /// Total em reais (não em centavos).
  final double total;
}
