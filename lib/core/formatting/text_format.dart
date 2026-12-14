import 'package:intl/intl.dart';

// Textos em português usados em várias telas. Ficam aqui porque o Dart não tem
// equivalentes prontos do Intl.ListFormat e do Intl.Collator do navegador.

/// Junta itens como em uma frase: ["A", "B", "C"] vira "A, B e C".
String formatConjunctionList(List<String> items) {
  if (items.isEmpty) {
    return '';
  }
  if (items.length == 1) {
    return items.first;
  }
  final leadingItems = items.sublist(0, items.length - 1).join(', ');
  return '$leadingItems e ${items.last}';
}

/// 1 vira "1 jogo"; 3 vira "3 jogos".
String formatGameCount(int count) => count == 1 ? '1 jogo' : '$count jogos';

final NumberFormat _countFormatter = NumberFormat.decimalPattern('pt_BR');

/// 13261 vira "13.261".
String formatCount(int count) => _countFormatter.format(count);

final NumberFormat _fileSizeFormatter = NumberFormat('#,##0.#', 'pt_BR');

/// Tamanho de download como o Windows mostra: 123456789 vira "117,7 MB".
String formatFileSize(int bytes) {
  const units = ['bytes', 'KB', 'MB', 'GB'];
  var size = bytes.toDouble();
  var unitIndex = 0;
  while (size >= 1024 && unitIndex < units.length - 1) {
    size /= 1024;
    unitIndex++;
  }
  return '${_fileSizeFormatter.format(size)} ${units[unitIndex]}';
}

const Map<String, String> _accentFreeLetters = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'å': 'a',
  'ā': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'ē': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ī': 'i',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ø': 'o',
  'ō': 'o',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ū': 'u',
  'ç': 'c',
  'ñ': 'n',
  'ý': 'y',
  'ÿ': 'y',
  'ś': 's',
  'š': 's',
  'ž': 'z',
  'ł': 'l',
};

/// Ignora maiúsculas e acentos, para "orbita" encontrar "Órbita Zero" nas buscas.
String normalizeForSearch(String text) {
  final lowerCaseText = text.toLowerCase();
  final buffer = StringBuffer();
  for (final character in lowerCaseText.split('')) {
    buffer.write(_accentFreeLetters[character] ?? character);
  }
  return buffer.toString().trim();
}

/// Ordem alfabética em português: compara sem acento e sem caixa e só usa o
/// texto original para desempatar, como o Intl.Collator("pt-BR").
int compareInPortuguese(String firstText, String secondText) {
  final comparison = normalizeForSearch(firstText).compareTo(normalizeForSearch(secondText));
  return comparison != 0 ? comparison : firstText.compareTo(secondText);
}

/// Maiúsculas como o "uppercase" do CSS, sem perder os acentos.
String toDisplayUpperCase(String text) => text.toUpperCase();

/// Iniciais do primeiro e do último nome, para o avatar: "Maria da Silva" vira "MS".
String getInitials(String fullName) {
  final nameParts = fullName.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
  if (nameParts.isEmpty) {
    return '?';
  }
  final firstInitial = nameParts.first[0];
  final lastInitial = nameParts.length > 1 ? nameParts.last[0] : '';
  return '$firstInitial$lastInitial'.toUpperCase();
}
