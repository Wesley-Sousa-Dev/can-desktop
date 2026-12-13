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
    required this.currencyCode,
    required this.coverImageUrl,
    required this.releaseDate,
    required this.reviewSummary,
  });

  /// Id do jogo na Steam (Steam App ID).
  final String id;
  final String title;
  final String shortDescription;
  final String developer;
  final List<Genre> genres;

  /// Preço cheio, sem desconto, em centavos de [currencyCode] (centavos evitam
  /// erros de arredondamento). Nulo quando a loja não informa o preço.
  final int? priceInCents;

  /// Preço a pagar hoje, já com o desconto, em centavos. Nulo junto com o preço cheio.
  final int? currentPriceInCents;

  /// Desconto de 0 a 100. Zero significa que o jogo está sem promoção.
  final int discountPercent;

  /// Moeda dos dois preços (código ISO 4217). Quase sempre "BRL", o preço da
  /// Steam brasileira. Sem ele, a API usa o preço da CheapShark, em dólar, e
  /// não converte para o real.
  final String currencyCode;

  /// Capa horizontal da Steam (460 × 215). Nula quando a loja não tem imagem.
  final String? coverImageUrl;

  /// Data de lançamento no formato ISO ("2011-08-02"). Nula quando a Steam não informa.
  final String? releaseDate;

  /// Resumo das análises da Steam. Nulo quando a loja não informa.
  final ReviewSummary? reviewSummary;

  String get genreNames => genres.map((genre) => genre.name).join(' · ');

  @override
  List<Object?> get props => [
    id,
    title,
    priceInCents,
    currentPriceInCents,
    discountPercent,
    currencyCode,
    releaseDate,
    reviewSummary,
  ];
}

/// Análises da Steam: quantas são e quantas por cento são positivas.
class ReviewSummary extends Equatable {
  const ReviewSummary({required this.positivePercent, required this.totalReviews});

  /// De 0 a 100.
  final int positivePercent;

  /// Sempre maior que zero: sem análises, o jogo fica sem resumo.
  final int totalReviews;

  @override
  List<Object?> get props => [positivePercent, totalReviews];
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
    required super.currencyCode,
    required super.coverImageUrl,
    required super.releaseDate,
    required super.reviewSummary,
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

/// Recursos que a API reconhece nas categorias da Steam de cada jogo.
enum GameFeature {
  // Modos de jogo
  singlePlayer('single-player'),
  multiplayer('multiplayer'),
  massivelyMultiplayer('mmo'),
  playerVersusPlayer('pvp'),
  onlinePlayerVersusPlayer('online-pvp'),
  lanPlayerVersusPlayer('lan-pvp'),
  splitScreenPlayerVersusPlayer('split-screen-pvp'),
  coOp('co-op'),
  onlineCoOp('online-co-op'),
  lanCoOp('lan-co-op'),
  splitScreenCoOp('split-screen-co-op'),
  splitScreen('split-screen'),
  crossPlatformMultiplayer('cross-platform-multiplayer'),

  // Controle
  partialControllerSupport('controller-enabled'),
  fullControllerSupport('full-controller-support'),

  // Recursos da Steam
  achievements('achievements'),
  cloudSaves('cloud-saves'),
  leaderboards('leaderboards'),
  tradingCards('trading-cards'),
  steamWorkshop('steam-workshop'),
  steamChinaWorkshop('steam-china-workshop'),
  familySharing('family-sharing'),
  remotePlayOnPhone('remote-play-phone'),
  remotePlayOnTablet('remote-play-tablet'),
  remotePlayOnTv('remote-play-tv'),
  remotePlayTogether('remote-play-together'),
  asyncGameNotifications('async-game-notifications'),
  steamTimeline('steam-timeline'),

  // Outros recursos
  valveAntiCheat('vac-enabled'),
  statistics('steam-statistics'),
  sourceSdk('source-sdk'),
  levelEditor('level-editor'),
  commentary('commentary'),
  inAppPurchases('in-app-purchases'),
  highQualityAudio('high-quality-audio'),
  hdr('hdr'),

  // Realidade virtual. A Steam tem duas categorias com o mesmo sentido
  // ("VR Support", antiga, e "VR Supported"); a Can mostra uma só.
  vrSupport('vr-supported', legacyApiValue: 'vr-support'),
  vrOnly('vr-only'),
  trackedMotionControllers('tracked-motion-controller'),
  steamVrCollectibles('steamvr-collectibles');

  const GameFeature(this.apiValue, {this.legacyApiValue});

  final String apiValue;
  final String? legacyApiValue;

  static GameFeature? fromApiValue(String value) {
    for (final feature in values) {
      if (feature.apiValue == value || feature.legacyApiValue == value) {
        return feature;
      }
    }
    return null;
  }
}

/// Recursos de acessibilidade que a API reconhece nas categorias da Steam.
enum AccessibilityFeature {
  // Jogabilidade
  adjustableDifficulty('adjustable-difficulty'),
  saveAnytime('save-anytime'),

  // Visual
  adjustableTextSize('adjustable-text-size'),
  subtitleOptions('subtitle-options'),
  closedCaptions('captions'),
  colorAlternatives('color-alternatives'),
  cameraComfort('camera-comfort'),
  playableWithoutVision('playable-without-vision'),
  contrastControls('contrast-controls'),

  // Áudio
  customVolumeControls('custom-volume-controls'),
  stereoSound('stereo-sound'),
  surroundSound('surround-sound'),
  narratedMenus('narrated-game-menus'),

  // Entrada
  noQuickTimeEvents('no-quick-time-events'),
  keyboardOnly('keyboard-only'),
  mouseOnly('mouse-only'),
  touchOnly('touch-only'),
  chatSpeechToText('chat-speech-to-text'),
  chatTextToSpeech('chat-text-to-speech'),
  playableAtOwnPace('playable-at-own-pace');

  const AccessibilityFeature(this.apiValue);

  final String apiValue;

  static AccessibilityFeature? fromApiValue(String value) {
    for (final feature in values) {
      if (feature.apiValue == value) {
        return feature;
      }
    }
    return null;
  }
}

/// Faixas da Classificação Indicativa brasileira. A de 6 anos foi criada pela
/// Portaria MJSP nº 1.048/2025, entre "Livre" e 10 anos.
enum AgeRating {
  free('L'),
  six('6'),
  ten('10'),
  twelve('12'),
  fourteen('14'),
  sixteen('16'),
  eighteen('18');

  const AgeRating(this.label);

  /// O que aparece no selo: "L", "6", "10"...
  final String label;

  /// A Steam escreve o "Livre" em minúscula ("l").
  static AgeRating? fromApiValue(String? value) {
    final normalizedValue = value?.trim().toUpperCase();
    for (final rating in values) {
      if (rating.label == normalizedValue) {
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

/// Cada suporte é nulo quando a Steam não informa. Hoje ela só marca os
/// idiomas com dublagem completa; interface e legendas ficam sem informação.
class LanguageSupport extends Equatable {
  const LanguageSupport({
    required this.language,
    required this.hasInterface,
    required this.hasAudio,
    required this.hasSubtitles,
  });

  final String language;
  final bool? hasInterface;
  final bool? hasAudio;
  final bool? hasSubtitles;

  @override
  List<Object?> get props => [language, hasInterface, hasAudio, hasSubtitles];
}

/// Um item dos requisitos, como "Memória: 8 GB de RAM". Observações soltas da
/// Steam ("Requer um processador de 64 bits") vêm com o rótulo vazio.
class RequirementItem extends Equatable {
  const RequirementItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  List<Object?> get props => [label, value];
}

/// Requisitos mínimos e recomendados de uma plataforma. Uma lista fica vazia
/// quando a Steam não informa aqueles requisitos.
class PlatformRequirements extends Equatable {
  const PlatformRequirements({required this.platform, required this.minimum, required this.recommended});

  final Platform platform;
  final List<RequirementItem> minimum;
  final List<RequirementItem> recommended;

  @override
  List<Object?> get props => [platform, minimum, recommended];
}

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
    required super.currencyCode,
    required super.coverImageUrl,
    required super.releaseDate,
    required super.reviewSummary,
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
    required this.systemRequirements,
  });

  final List<GameAboutSection> aboutSections;
  final List<Platform> platforms;
  final List<GameFeature> features;
  final List<AccessibilityFeature> accessibilityFeatures;
  final List<LanguageSupport> languages;

  /// Nula quando o jogo não tem Classificação Indicativa brasileira informada.
  final AgeRating? ageRating;
  final List<String> ageRatingDescriptors;

  /// Só as plataformas com algum requisito informado, na ordem Windows, macOS e Linux.
  final List<PlatformRequirements> systemRequirements;
}
