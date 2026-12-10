import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../domain/entities/game.dart';
import '../../../domain/rules/age_rating.dart';
import '../../navigation/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/breakpoints.dart';
import '../../widgets/game/game_card.dart';
import '../../widgets/game/game_cover.dart';
import '../../widgets/ui/badges.dart';
import '../../widgets/ui/buttons.dart';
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
              Text('Marcadores populares:', style: AppTextStyles.small.withColor(AppColors.subtitle)),
              TagList(tags: game.tags, semanticLabel: 'Marcadores populares'),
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
        Column(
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
                      SelectableText(paragraph, style: AppTextStyles.medium),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

const List<(String Function(SystemRequirements requirements), String)> _requirementLabels = [
  (_operatingSystemOf, 'Sistema operacional'),
  (_processorOf, 'Processador'),
  (_memoryOf, 'Memória'),
  (_graphicsOf, 'Placa de vídeo'),
  (_storageOf, 'Armazenamento'),
];

String _operatingSystemOf(SystemRequirements requirements) => requirements.operatingSystem;
String _processorOf(SystemRequirements requirements) => requirements.processor;
String _memoryOf(SystemRequirements requirements) => requirements.memory;
String _graphicsOf(SystemRequirements requirements) => requirements.graphics;
String _storageOf(SystemRequirements requirements) => requirements.storage;

/// A Steam nem sempre informa todos os itens; os vazios não aparecem.
bool hasAnyRequirement(SystemRequirements requirements) {
  return _requirementLabels.any((requirement) => requirement.$1(requirements).trim().isNotEmpty);
}

class SystemRequirementsSection extends StatelessWidget {
  const SystemRequirementsSection({
    super.key,
    required this.minimumRequirements,
    required this.recommendedRequirements,
  });

  final SystemRequirements minimumRequirements;
  final SystemRequirements recommendedRequirements;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Requisitos de sistema'),
        CanGrid(
          columns: 2,
          children: [
            _RequirementsList(title: 'Mínimos', requirements: minimumRequirements),
            _RequirementsList(title: 'Recomendados', requirements: recommendedRequirements),
          ],
        ),
      ],
    );
  }
}

class _RequirementsList extends StatelessWidget {
  const _RequirementsList({required this.title, required this.requirements});

  final String title;
  final SystemRequirements requirements;

  @override
  Widget build(BuildContext context) {
    final informedRequirements = _requirementLabels
        .where((requirement) => requirement.$1(requirements).trim().isNotEmpty)
        .toList();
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
          if (informedRequirements.isEmpty)
            Text('A loja não informou estes requisitos.', style: AppTextStyles.medium.withColor(AppColors.subtitle)),
          for (final (readValue, label) in informedRequirements)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.small.withColor(AppColors.subtitle)),
                Text(readValue(requirements), style: AppTextStyles.medium),
              ],
            ),
        ],
      ),
    );
  }
}

const Map<GameFeature, (String, IconData)> _featurePresentation = {
  GameFeature.singlePlayer: ('Um jogador', LucideIcons.user),
  GameFeature.onlineMultiplayer: ('Multijogador on-line', LucideIcons.users),
  GameFeature.coOp: ('Cooperativo', LucideIcons.handshake),
  GameFeature.achievements: ('Conquistas', LucideIcons.trophy),
  GameFeature.controllerSupport: ('Suporte a controle', LucideIcons.gamepad2),
  GameFeature.cloudSaves: ('Salvamento na nuvem', LucideIcons.cloud),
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
          for (final feature in features)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: const BoxDecoration(color: AppColors.card, borderRadius: AppRadii.mediumAll),
              child: Row(
                spacing: 12,
                children: [
                  Icon(_featurePresentation[feature]!.$2, size: 20, color: AppColors.primaryFocus),
                  Expanded(child: Text(_featurePresentation[feature]!.$1, style: AppTextStyles.medium)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class AccessibilityPanel extends StatelessWidget {
  const AccessibilityPanel({super.key, required this.accessibilityFeatures});

  final List<String> accessibilityFeatures;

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
                      Expanded(child: Text(feature, style: AppTextStyles.medium)),
                    ],
                  ),
              ],
            ),
    );
  }
}

/// Tabela de idiomas, com cabeçalhos de linha e coluna, para o leitor de tela
/// anunciar "Português, Dublagem: Sim" ao navegar pelas células.
class LanguagesPanel extends StatelessWidget {
  const LanguagesPanel({super.key, required this.languages});

  final List<LanguageSupport> languages;

  @override
  Widget build(BuildContext context) {
    final headerStyle = AppTextStyles.small.withColor(AppColors.subtitle);
    Widget headerCell(String text, {bool isCentered = true}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: Text(text, textAlign: isCentered ? TextAlign.center : TextAlign.left, style: headerStyle),
    );
    Widget supportCell(bool isSupported, String column) => Semantics(
      label: '$column: ${isSupported ? 'Sim' : 'Não'}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: isSupported
              ? const Icon(LucideIcons.check, size: 20, color: AppColors.primaryFocus)
              : Text('—', style: AppTextStyles.small.withColor(AppColors.subtitle)),
        ),
      ),
    );

    return SidePanel(
      title: 'Idiomas',
      child: Table(
        columnWidths: const {
          0: FlexColumnWidth(),
          1: IntrinsicColumnWidth(),
          2: IntrinsicColumnWidth(),
          3: IntrinsicColumnWidth(),
        },
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            children: [
              headerCell('Idioma', isCentered: false),
              headerCell('Interface'),
              headerCell('Dublagem'),
              headerCell('Legendas'),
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
                supportCell(language.hasInterface, 'Interface'),
                supportCell(language.hasAudio, 'Dublagem'),
                supportCell(language.hasSubtitles, 'Legendas'),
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
