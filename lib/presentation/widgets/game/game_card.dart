import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/entities/game.dart';
import '../../navigation/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../ui/pressable.dart';
import 'game_cover.dart';
import 'price_tag.dart';

/// Cartão com capa, nome e preço. O cartão inteiro é um único link para o jogo.
class GameCard extends StatelessWidget {
  const GameCard({super.key, required this.game});

  final Game game;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      isLink: true,
      borderRadius: AppRadii.largeAll,
      onPressed: () => context.go(AppRoutes.game(game.id)),
      builder: (context, state) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: AppRadii.largeAll,
            boxShadow: state.isHovered ? AppShadows.strong : AppShadows.soft,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GameCover(imageUrl: game.coverImageUrl, isZoomed: state.isHovered),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 4,
                      children: [
                        Text(
                          game.title,
                          style: AppTextStyles.large.emphasized.withColor(
                            state.isHovered ? AppColors.primaryFocus : AppColors.title,
                          ),
                        ),
                        Text(game.genreNames, style: AppTextStyles.small.withColor(AppColors.subtitle)),
                      ],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: PriceTag(game: game),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Linha de jogo para listas longas: capa pequena, nome, gêneros e preço.
class GameListItem extends StatelessWidget {
  const GameListItem({super.key, required this.game});

  final Game game;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      isLink: true,
      borderRadius: AppRadii.largeAll,
      onPressed: () => context.go(AppRoutes.game(game.id)),
      builder: (context, state) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: AppRadii.largeAll,
            boxShadow: AppShadows.soft,
            border: Border.all(color: state.isHovered ? AppColors.primaryFocus : Colors.transparent),
          ),
          child: Row(
            spacing: 16,
            children: [
              SizedBox(
                width: 160,
                child: ClipRRect(
                  borderRadius: AppRadii.mediumAll,
                  child: GameCover(imageUrl: game.coverImageUrl, isZoomed: state.isHovered),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      game.title,
                      style: AppTextStyles.medium.emphasized.withColor(
                        state.isHovered ? AppColors.primaryFocus : AppColors.title,
                      ),
                    ),
                    Text(game.genreNames, style: AppTextStyles.small.withColor(AppColors.subtitle)),
                  ],
                ),
              ),
              PriceTag(game: game),
            ],
          ),
        );
      },
    );
  }
}
