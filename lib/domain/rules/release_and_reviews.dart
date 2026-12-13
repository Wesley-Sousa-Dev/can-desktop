import '../entities/game.dart';

// Regras da data de lançamento e das análises, as mesmas do site antes de ele
// passar a usar a API.

/// Já lançado até hoje. Sem data informada, o jogo conta como lançado: todo
/// jogo da API é uma oferta à venda.
bool isGameReleased(Game game, {DateTime? now}) {
  final releaseDate = game.releaseDate;
  if (releaseDate == null) {
    return true;
  }
  // As datas não têm horário: "2011-08-02" vira meia-noite em UTC.
  return !DateTime.parse(releaseDate).isAfter((now ?? DateTime.now()).toUtc());
}

/// Lançamentos mais recentes primeiro. Jogos sem data vão para o fim; dois sem data empatam.
int compareByNewestRelease(Game first, Game second) {
  final firstDate = first.releaseDate;
  final secondDate = second.releaseDate;
  if (firstDate == null || secondDate == null) {
    return (firstDate == null ? 1 : 0) - (secondDate == null ? 1 : 0);
  }
  // O formato ISO (ano-mês-dia) ordena certo como texto.
  return secondDate.compareTo(firstDate);
}

// Sem análises vale -1, para ir para o fim.
int _positivePercentOf(Game game) => game.reviewSummary?.positivePercent ?? -1;

/// Maior percentual de análises positivas primeiro. Jogos sem análises vão para o fim.
int compareByBestReviews(Game first, Game second) => _positivePercentOf(second).compareTo(_positivePercentOf(first));

// Faixas inspiradas nas da Steam: o rótulo depende do percentual positivo e,
// no topo da escala, também do volume de análises.
const int _minimumReviewsForTopLabel = 500;

/// "Muito positivas", "Mistas"... como a Steam resume as análises.
String getReviewLabel(ReviewSummary reviewSummary) {
  final positivePercent = reviewSummary.positivePercent;
  if (positivePercent >= 95 && reviewSummary.totalReviews >= _minimumReviewsForTopLabel) {
    return 'Extremamente positivas';
  }
  if (positivePercent >= 80) {
    return 'Muito positivas';
  }
  if (positivePercent >= 70) {
    return 'Ligeiramente positivas';
  }
  if (positivePercent >= 40) {
    return 'Mistas';
  }
  if (positivePercent >= 20) {
    return 'Ligeiramente negativas';
  }
  return 'Negativas';
}
