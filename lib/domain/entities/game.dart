import 'package:equatable/equatable.dart';

import 'genre.dart';

/// Jogo como aparece nas listas: capa, nome, gêneros e preço.
class Game extends Equatable {
  const Game({
    required this.id,
    required this.title,
    required this.shortDescription,
    required this.developer,
    required this.genres,
    required this.priceInCents,
    required this.currentPriceInCents,
    required this.discountPercent,
    required this.coverImageUrl,
  });

  /// Id do jogo na Steam (Steam App ID).
  final String id;
  final String title;
  final String shortDescription;
  final String developer;
  final List<Genre> genres;

  /// Preço cheio, sem desconto, em centavos de real (centavos evitam erros de
  /// arredondamento). Nulo quando a loja não informa o preço em reais.
  final int? priceInCents;

  /// Preço a pagar hoje, já com o desconto, em centavos. Nulo junto com o preço cheio.
  final int? currentPriceInCents;

  /// Desconto de 0 a 100. Zero significa que o jogo está sem promoção.
  final int discountPercent;

  /// Capa horizontal da Steam (460 × 215). Nula quando a loja não tem imagem.
  final String? coverImageUrl;

  String get genreNames => genres.map((genre) => genre.name).join(' · ');

  @override
  List<Object?> get props => [id, title, priceInCents, currentPriceInCents, discountPercent];
}

/// Jogo com marcadores, distribuidora e capturas de tela, para as vitrines da
/// loja, dos gêneros, da busca e das coleções.
class GameShowcase extends Game {
  const GameShowcase({
    required super.id,
    required super.title,
    required super.shortDescription,
    required super.developer,
    required super.genres,
    required super.priceInCents,
    required super.currentPriceInCents,
    required super.discountPercent,
    required super.coverImageUrl,
    required this.tags,
    required this.publisher,
    required this.screenshotUrls,
  });

  final List<String> tags;
  final String publisher;
  final List<String> screenshotUrls;
}

enum Platform {
  windows('windows', 'Windows'),
  macos('macos', 'macOS'),
  linux('linux', 'Linux');

  const Platform(this.apiValue, this.displayName);

  final String apiValue;
  final String displayName;

  static Platform? fromApiValue(String value) {
    for (final platform in values) {
      if (platform.apiValue == value) {
        return platform;
      }
    }
    return null;
  }
}

enum GameFeature {
  singlePlayer('single-player'),
  onlineMultiplayer('online-multiplayer'),
  coOp('co-op'),
  achievements('achievements'),
  controllerSupport('controller-support'),
  cloudSaves('cloud-saves');

  const GameFeature(this.apiValue);

  final String apiValue;

  static GameFeature? fromApiValue(String value) {
    for (final feature in values) {
      if (feature.apiValue == value) {
        return feature;
      }
    }
    return null;
  }
}

/// Faixas da Classificação Indicativa brasileira.
enum AgeRating {
  free('L'),
  ten('10'),
  twelve('12'),
  fourteen('14'),
  sixteen('16'),
  eighteen('18');

  const AgeRating(this.label);

  /// O que aparece no selo: "L", "10", "12"...
  final String label;

  static AgeRating? fromApiValue(String? value) {
    for (final rating in values) {
      if (rating.label == value) {
        return rating;
      }
    }
    return null;
  }
}

class GameAboutSection extends Equatable {
  const GameAboutSection({required this.title, required this.text});

  final String title;
  final String text;

  @override
  List<Object?> get props => [title, text];
}

class LanguageSupport extends Equatable {
  const LanguageSupport({
    required this.language,
    required this.hasInterface,
    required this.hasAudio,
    required this.hasSubtitles,
  });

  final String language;
  final bool hasInterface;
  final bool hasAudio;
  final bool hasSubtitles;

  @override
  List<Object?> get props => [language, hasInterface, hasAudio, hasSubtitles];
}

/// Cada campo fica vazio quando a Steam não informa aquele item.
class SystemRequirements extends Equatable {
  const SystemRequirements({
    required this.operatingSystem,
    required this.processor,
    required this.memory,
    required this.graphics,
    required this.storage,
  });

  static const SystemRequirements empty = SystemRequirements(
    operatingSystem: '',
    processor: '',
    memory: '',
    graphics: '',
    storage: '',
  );

  final String operatingSystem;
  final String processor;
  final String memory;
  final String graphics;
  final String storage;

  @override
  List<Object?> get props => [operatingSystem, processor, memory, graphics, storage];
}

// A interface não mostra data de lançamento nem análises: a API não consegue
// ler a maioria das datas da Steam e não traz as análises na rota de cada jogo.

/// Dados extras que só a página do jogo usa (vêm de GET /games/:id).
class GameDetails extends GameShowcase {
  const GameDetails({
    required super.id,
    required super.title,
    required super.shortDescription,
    required super.developer,
    required super.genres,
    required super.priceInCents,
    required super.currentPriceInCents,
    required super.discountPercent,
    required super.coverImageUrl,
    required super.tags,
    required super.publisher,
    required super.screenshotUrls,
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

  final List<GameAboutSection> aboutSections;
  final List<Platform> platforms;
  final List<GameFeature> features;
  final List<String> accessibilityFeatures;
  final List<LanguageSupport> languages;

  /// Nula quando o jogo não tem Classificação Indicativa brasileira informada.
  final AgeRating? ageRating;
  final List<String> ageRatingDescriptors;
  final SystemRequirements minimumRequirements;
  final SystemRequirements recommendedRequirements;
}
