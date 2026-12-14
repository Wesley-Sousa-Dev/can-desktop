import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/formatting/date_format.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/rules/age_rating.dart';
import '../../../domain/rules/release_and_reviews.dart';
import '../../navigation/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/breakpoints.dart';
import '../../widgets/game/game_card.dart';
import '../../widgets/game/game_cover.dart';
import '../../widgets/game/review_summary_text.dart';
import '../../widgets/ui/badges.dart';
import '../../widgets/ui/buttons.dart';
import '../../widgets/ui/can_tab_bar.dart';
import '../../widgets/ui/layout.dart';

/// Coluna da direita do topo da página, como na Steam: capa, resumo e ficha técnica.
class GameSummary extends StatelessWidget {
  const GameSummary({super.key, required this.game});

  final GameDetails game;

  @override
  Widget build(BuildContext context) {
    Widget summaryRow(String term, Widget value) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        SizedBox(width: 144, child: Text(term.toUpperCase(), style: AppTextStyles.small.withColor(AppColors.subtitle))),
        Expanded(child: value),
      ],
    );

    final releaseDate = game.releaseDate;
    final reviewSummary = game.reviewSummary;
    final isReleased = isGameReleased(game);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: AppColors.panel,
        borderRadius: AppRadii.largeAll,
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          // Em janelas estreitas a capa repetiria a galeria logo acima, então só aparece nas largas.
          if (context.isLargeWindow)
            ClipRRect(
              borderRadius: AppRadii.mediumAll,
              child: GameCover(imageUrl: game.coverImageUrl),
            ),
          Text(game.shortDescription, style: AppTextStyles.medium),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              summaryRow(
                'Análises',
                reviewSummary == null
                    ? Text(describeMissingReviews(game), style: AppTextStyles.small.withColor(AppColors.subtitle))
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ReviewSummaryText(reviewSummary: reviewSummary, countSuffix: ''),
                          Text(
                            '${reviewSummary.positivePercent}% das análises são positivas',
                            style: AppTextStyles.small.withColor(AppColors.subtitle),
                          ),
                        ],
                      ),
              ),
              summaryRow(
                isReleased ? 'Lançamento' : 'Lançamento previsto',
                Text(releaseDate == null ? 'Não informado' : formatLongDate(releaseDate), style: AppTextStyles.small),
              ),
              summaryRow(
                'Desenvolvedora',
                Text(game.developer.isEmpty ? 'Não informada' : game.developer, style: AppTextStyles.small),
              ),
              summaryRow(
                'Distribuidora',
                Text(game.publisher.isEmpty ? 'Não informada' : game.publisher, style: AppTextStyles.small),
              ),
              if (game.genres.isNotEmpty)
                summaryRow(
                  'Gêneros',
                  Wrap(
                    spacing: 12,
                    children: [
                      for (final genre in game.genres)
                        TextLink(
                          label: genre.name,
                          style: AppTextStyles.small,
                          onPressed: () => context.go(AppRoutes.genre(genre.id)),
                        ),
                    ],
                  ),
                ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              // A API junta os gêneros e as categorias da Steam; não são os
              // marcadores que os jogadores votam lá, por isso "Categorias".
              Text('Categorias:', style: AppTextStyles.small.withColor(AppColors.subtitle)),
              TagList(tags: game.tags, semanticLabel: 'Categorias'),
            ],
          ),
        ],
      ),
    );
  }
}

// A descrição da Steam chega como texto corrido, com linhas em branco entre os parágrafos.
List<String> _splitIntoParagraphs(String text) {
  return text
      .split(RegExp(r'\n\s*\n'))
      .map((paragraph) => paragraph.trim())
      .where((paragraph) => paragraph.isNotEmpty)
      .toList();
}

class AboutSection extends StatelessWidget {
  const AboutSection({super.key, required this.sections});

  final List<GameAboutSection> sections;

  @override
  Widget build(BuildContext context) {
    // Com uma seção só, o subtítulo repetiria o título "Sobre este jogo".
    final showsSectionTitles = sections.length > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Sobre este jogo'),
        // O texto continua selecionável com o mouse, mas cada parágrafo é um
        // texto comum: com SelectableText, cada um virava um campo somente
        // leitura, com parada própria no Tab e anunciado como campo de edição.
        SelectionArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 20,
            children: [
              for (final section in sections)
                // Largura de leitura confortável (max-w-prose, cerca de 65 caracteres).
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 650),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      if (showsSectionTitles)
                        Semantics(header: true, child: Text(section.title, style: AppTextStyles.large.emphasized)),
                      // Texto principal de leitura na cor de título: contraste de 17:1 (AAA).
                      for (final paragraph in _splitIntoParagraphs(section.text))
                        Text(paragraph, style: AppTextStyles.medium),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Requisitos por plataforma, como na Steam: abas quando o jogo informa mais
/// de uma, e os mínimos e recomendados lado a lado. [requirements] não pode
/// ser vazia e vem na ordem Windows, macOS e Linux.
class SystemRequirementsSection extends StatefulWidget {
  const SystemRequirementsSection({super.key, required this.requirements});

  final List<PlatformRequirements> requirements;

  @override
  State<SystemRequirementsSection> createState() => _SystemRequirementsSectionState();
}

class _SystemRequirementsSectionState extends State<SystemRequirementsSection> {
  // A Can é um app de Windows, então a aba dele, quando existe, abre primeiro.
  late Platform _selectedPlatform = widget.requirements.first.platform;

  @override
  Widget build(BuildContext context) {
    final requirements = widget.requirements;
    final selectedRequirements = requirements.firstWhere(
      (platformRequirements) => platformRequirements.platform == _selectedPlatform,
      orElse: () => requirements.first,
    );
    final hasSeveralPlatforms = requirements.length > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Requisitos de sistema',
          // Com uma plataforma só não há abas, então o texto diz de qual ela é.
          description: hasSeveralPlatforms ? null : 'Para ${selectedRequirements.platform.displayName}.',
        ),
        if (hasSeveralPlatforms) ...[
          CanTabBar<Platform>(
            semanticLabel: 'Requisitos por plataforma',
            tabs: [
              for (final platformRequirements in requirements)
                CanTab(platformRequirements.platform, platformRequirements.platform.displayName),
            ],
            selectedId: selectedRequirements.platform,
            onSelected: (platform) => setState(() => _selectedPlatform = platform),
          ),
          const SizedBox(height: 16),
        ],
        CanGrid(
          columns: 2,
          children: [
            _RequirementsList(title: 'Mínimos', items: selectedRequirements.minimum),
            _RequirementsList(title: 'Recomendados', items: selectedRequirements.recommended),
          ],
        ),
      ],
    );
  }
}

class _RequirementsList extends StatelessWidget {
  const _RequirementsList({required this.title, required this.items});

  final String title;
  final List<RequirementItem> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: AppColors.panel,
        borderRadius: AppRadii.largeAll,
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Semantics(
            header: true,
            child: Text(
              title.toUpperCase(),
              style: AppTextStyles.medium.emphasized.trackingWide.withColor(AppColors.subtitle),
            ),
          ),
          if (items.isEmpty)
            Text('A loja não informou estes requisitos.', style: AppTextStyles.medium.withColor(AppColors.subtitle)),
          for (final item in items)
            // Observações sem rótulo ("Requer um processador de 64 bits") aparecem como texto solto.
            if (item.label.isEmpty)
              Text(item.value, style: AppTextStyles.medium)
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.label, style: AppTextStyles.small.withColor(AppColors.subtitle)),
                  Text(item.value, style: AppTextStyles.medium),
                ],
              ),
        ],
      ),
    );
  }
}

// Nomes em português das categorias da Steam, como a loja dela os escreve,
// mas sem as abreviações ("Compat. total com controle").
(String, IconData) _describeFeature(GameFeature feature) => switch (feature) {
  GameFeature.singlePlayer => ('Um jogador', LucideIcons.user),
  GameFeature.multiplayer => ('Multijogador', LucideIcons.users),
  GameFeature.massivelyMultiplayer => ('Multijogador massivo (MMO)', LucideIcons.globe),
  GameFeature.playerVersusPlayer => ('Jogador contra jogador (JxJ)', LucideIcons.swords),
  GameFeature.onlinePlayerVersusPlayer => ('JxJ on-line', LucideIcons.swords),
  GameFeature.lanPlayerVersusPlayer => ('JxJ em rede local (LAN)', LucideIcons.network),
  GameFeature.splitScreenPlayerVersusPlayer => ('JxJ em tela dividida', LucideIcons.columns2),
  GameFeature.coOp => ('Cooperativo', LucideIcons.handshake),
  GameFeature.onlineCoOp => ('Cooperativo on-line', LucideIcons.handshake),
  GameFeature.lanCoOp => ('Cooperativo em rede local (LAN)', LucideIcons.network),
  GameFeature.splitScreenCoOp => ('Cooperativo em tela dividida', LucideIcons.columns2),
  GameFeature.splitScreen => ('Tela dividida', LucideIcons.columns2),
  GameFeature.crossPlatformMultiplayer => ('Multijogador multiplataforma', LucideIcons.monitorSmartphone),
  GameFeature.partialControllerSupport => ('Compatibilidade parcial com controle', LucideIcons.gamepad),
  GameFeature.fullControllerSupport => ('Compatibilidade total com controle', LucideIcons.gamepad2),
  GameFeature.achievements => ('Conquistas Steam', LucideIcons.trophy),
  GameFeature.cloudSaves => ('Nuvem Steam', LucideIcons.cloud),
  GameFeature.leaderboards => ('Classificações Steam', LucideIcons.listOrdered),
  GameFeature.tradingCards => ('Cartas colecionáveis Steam', LucideIcons.layers),
  GameFeature.steamWorkshop => ('Oficina Steam', LucideIcons.wrench),
  GameFeature.steamChinaWorkshop => ('Oficina Steam da China', LucideIcons.wrench),
  GameFeature.familySharing => ('Compartilhamento em família', LucideIcons.house),
  GameFeature.remotePlayOnPhone => ('Remote Play no celular', LucideIcons.smartphone),
  GameFeature.remotePlayOnTablet => ('Remote Play no tablet', LucideIcons.tablet),
  GameFeature.remotePlayOnTv => ('Remote Play na TV', LucideIcons.tv),
  GameFeature.remotePlayTogether => ('Remote Play Together', LucideIcons.cast),
  GameFeature.asyncGameNotifications => ('Notificações de jogo assíncrono', LucideIcons.bell),
  GameFeature.steamTimeline => ('Linha do Tempo do Steam', LucideIcons.history),
  GameFeature.valveAntiCheat => ('Valve Antitrapaça (VAC)', LucideIcons.shieldCheck),
  GameFeature.statistics => ('Estatísticas', LucideIcons.chartColumn),
  GameFeature.sourceSdk => ('Inclui Source SDK', LucideIcons.code),
  GameFeature.levelEditor => ('Inclui editor de níveis', LucideIcons.pencilRuler),
  GameFeature.commentary => ('Comentários dos desenvolvedores', LucideIcons.messageSquare),
  GameFeature.inAppPurchases => ('Compras no jogo', LucideIcons.shoppingBag),
  GameFeature.highQualityAudio => ('Áudio de alta qualidade', LucideIcons.headphones),
  GameFeature.hdr => ('HDR disponível', LucideIcons.sun),
  GameFeature.vrSupport => ('Compatível com realidade virtual', LucideIcons.glasses),
  GameFeature.vrOnly => ('Exclusivo para realidade virtual', LucideIcons.glasses),
  GameFeature.trackedMotionControllers => ('Compatível com controles de movimento', LucideIcons.hand),
  GameFeature.steamVrCollectibles => ('Colecionáveis do SteamVR', LucideIcons.gem),
};

class GameFeaturesPanel extends StatelessWidget {
  const GameFeaturesPanel({super.key, required this.features});

  final List<GameFeature> features;

  @override
  Widget build(BuildContext context) {
    return SidePanel(
      title: 'Recursos',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          for (final (label, icon) in features.map(_describeFeature))
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: const BoxDecoration(color: AppColors.card, borderRadius: AppRadii.mediumAll),
              child: Row(
                spacing: 12,
                children: [
                  Icon(icon, size: 20, color: AppColors.primaryFocus),
                  Expanded(child: Text(label, style: AppTextStyles.medium)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

String _describeAccessibilityFeature(AccessibilityFeature feature) => switch (feature) {
  AccessibilityFeature.adjustableDifficulty => 'Dificuldade ajustável',
  AccessibilityFeature.saveAnytime => 'Salvamento a qualquer momento',
  AccessibilityFeature.adjustableTextSize => 'Texto de tamanho ajustável',
  AccessibilityFeature.subtitleOptions => 'Opções de legendas',
  AccessibilityFeature.closedCaptions => 'Legendas ocultas (CC)',
  AccessibilityFeature.colorAlternatives => 'Alternativas de cores',
  AccessibilityFeature.cameraComfort => 'Conforto de câmera',
  AccessibilityFeature.playableWithoutVision => 'Jogável sem enxergar',
  AccessibilityFeature.contrastControls => 'Controles de contraste',
  AccessibilityFeature.customVolumeControls => 'Controles de volume independentes',
  AccessibilityFeature.stereoSound => 'Som estéreo',
  AccessibilityFeature.surroundSound => 'Som surround',
  AccessibilityFeature.narratedMenus => 'Narração de menus',
  AccessibilityFeature.noQuickTimeEvents => 'Jogável sem precisar de reação rápida',
  AccessibilityFeature.keyboardOnly => 'Opção apenas com teclado',
  AccessibilityFeature.mouseOnly => 'Opção apenas com mouse',
  AccessibilityFeature.touchOnly => 'Opção apenas com toque',
  AccessibilityFeature.chatSpeechToText => 'Transcrição da conversa por voz',
  AccessibilityFeature.chatTextToSpeech => 'Leitura em voz alta do chat de texto',
  AccessibilityFeature.playableAtOwnPace => 'Jogável no próprio ritmo',
};

class AccessibilityPanel extends StatelessWidget {
  const AccessibilityPanel({super.key, required this.accessibilityFeatures});

  final List<AccessibilityFeature> accessibilityFeatures;

  @override
  Widget build(BuildContext context) {
    return SidePanel(
      title: 'Recursos de acessibilidade',
      child: accessibilityFeatures.isEmpty
          ? Text('A desenvolvedora não informou recursos.', style: AppTextStyles.medium.withColor(AppColors.subtitle))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                for (final feature in accessibilityFeatures)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(LucideIcons.accessibility, size: 20, color: AppColors.primaryFocus),
                      ),
                      Expanded(child: Text(_describeAccessibilityFeature(feature), style: AppTextStyles.medium)),
                    ],
                  ),
              ],
            ),
    );
  }
}

typedef _LanguageColumn = ({String title, bool? Function(LanguageSupport language) supportOf});

final List<_LanguageColumn> _languageColumns = [
  (title: 'Interface', supportOf: (language) => language.hasInterface),
  (title: 'Dublagem', supportOf: (language) => language.hasAudio),
  (title: 'Legendas', supportOf: (language) => language.hasSubtitles),
];

/// Tabela de idiomas, com cabeçalhos de linha e coluna, para o leitor de tela
/// anunciar "Português, Dublagem: Sim" ao navegar pelas células. Uma coluna
/// que a Steam não informa para nenhum idioma não aparece, para o "—" não
/// parecer um "não".
class LanguagesPanel extends StatelessWidget {
  const LanguagesPanel({super.key, required this.languages});

  final List<LanguageSupport> languages;

  @override
  Widget build(BuildContext context) {
    final informedColumns = _languageColumns
        .where((column) => languages.any((language) => column.supportOf(language) != null))
        .toList();
    final headerStyle = AppTextStyles.small.withColor(AppColors.subtitle);
    Widget headerCell(String text, {bool isCentered = true}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: Text(text, textAlign: isCentered ? TextAlign.center : TextAlign.left, style: headerStyle),
    );
    Widget supportCell(bool? isSupported, String column) => Semantics(
      label:
          '$column: ${switch (isSupported) {
            true => 'Sim',
            false => 'Não',
            null => 'não informado',
          }}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: isSupported == true
              ? const Icon(LucideIcons.check, size: 20, color: AppColors.primaryFocus)
              : Text('—', style: AppTextStyles.small.withColor(AppColors.subtitle)),
        ),
      ),
    );

    return SidePanel(
      title: 'Idiomas',
      child: Table(
        columnWidths: {
          0: const FlexColumnWidth(),
          for (var index = 1; index <= informedColumns.length; index++) index: const IntrinsicColumnWidth(),
        },
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            children: [
              headerCell('Idioma', isCentered: false),
              for (final column in informedColumns) headerCell(column.title),
            ],
          ),
          for (final (index, language) in languages.indexed)
            TableRow(
              decoration: index == languages.length - 1
                  ? null
                  : const BoxDecoration(
                      border: Border(bottom: BorderSide(color: AppColors.border)),
                    ),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(language.language, style: AppTextStyles.small),
                ),
                for (final column in informedColumns) supportCell(column.supportOf(language), column.title),
              ],
            ),
        ],
      ),
    );
  }
}

// As cores oficiais da Classificação Indicativa (verde, azul, amarelo...) não
// estão no manual, então o selo usa só o texto e a borda, sem depender de cor.
class AgeRatingPanel extends StatelessWidget {
  const AgeRatingPanel({super.key, required this.ageRating, required this.descriptors});

  final AgeRating ageRating;
  final List<String> descriptors;

  @override
  Widget build(BuildContext context) {
    return SidePanel(
      title: 'Classificação indicativa',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 64,
              height: 64,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.title, width: 2),
                borderRadius: AppRadii.mediumAll,
              ),
              child: Text(ageRating.label, style: AppTextStyles.xxLarge),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(describeAgeRating(ageRating), style: AppTextStyles.medium.emphasized),
                if (descriptors.isNotEmpty)
                  Text(descriptors.join(', '), style: AppTextStyles.small.withColor(AppColors.subtitle)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SimilarGamesSection extends StatelessWidget {
  const SimilarGamesSection({super.key, required this.games});

  final List<Game> games;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Jogos parecidos', description: 'Outros jogos com gêneros em comum.'),
        CanGrid(
          columns: context.isLargeWindow ? 4 : 2,
          children: [for (final game in games) GameCard(game: game)],
        ),
      ],
    );
  }
}
