import 'dart:async';

import 'package:can_desktop/app/can_app.dart';
import 'package:can_desktop/app/di/service_locator.dart';
import 'package:can_desktop/data/datasources/genre_local_data_source.dart';
import 'package:can_desktop/data/repositories/game_repository_impl.dart';
import 'package:can_desktop/domain/entities/collection_entry.dart';
import 'package:can_desktop/domain/entities/game.dart';
import 'package:can_desktop/domain/entities/game_installation.dart';
import 'package:can_desktop/domain/entities/genre.dart';
import 'package:can_desktop/domain/entities/money.dart';
import 'package:can_desktop/domain/entities/order.dart';
import 'package:can_desktop/domain/entities/user_profile.dart';
import 'package:can_desktop/domain/repositories/auth_repository.dart';
import 'package:can_desktop/domain/repositories/collection_repository.dart';
import 'package:can_desktop/domain/repositories/game_installation_repository.dart';
import 'package:can_desktop/domain/repositories/game_repository.dart';
import 'package:can_desktop/presentation/platform/desktop_window.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

// Monta o app inteiro, com as mesmas telas, rotas e estado, trocando só a
// camada de dados por repositórios falsos. Os jogos ficam sem imagem porque
// o teste não tem rede: capas e capturas mostram o quadro de "sem imagem".

GameDetails _buildGame({
  required String id,
  required String title,
  required List<GenreId> genreIds,
  int? priceInCents = 5999,
  int? currentPriceInCents = 599,
  int discountPercent = 90,
  String currencyCode = 'BRL',
  String? releaseDate = '2021-04-08',
  ReviewSummary? reviewSummary = const ReviewSummary(positivePercent: 91, totalReviews: 13261),
}) {
  return GameDetails(
    id: id,
    title: title,
    shortDescription: 'Uma aventura curta para testar a leitura da tela.',
    developer: 'Estúdio Lata',
    genres: [for (final genreId in genreIds) canGenres[genreId]!],
    priceInCents: priceInCents,
    currentPriceInCents: currentPriceInCents,
    discountPercent: discountPercent,
    currencyCode: currencyCode,
    coverImageUrl: null,
    releaseDate: releaseDate,
    reviewSummary: reviewSummary,
    tags: const ['Ação', 'Aventura', 'Um jogador', 'Conquistas Steam'],
    publisher: 'Distribuidora Lata',
    screenshotUrls: const [],
    aboutSections: const [GameAboutSection(title: 'Sobre o jogo', text: 'Primeiro parágrafo.\n\nSegundo parágrafo.')],
    platforms: const [Platform.windows, Platform.macos],
    features: const [GameFeature.singlePlayer, GameFeature.fullControllerSupport, GameFeature.cloudSaves],
    accessibilityFeatures: const [AccessibilityFeature.subtitleOptions, AccessibilityFeature.keyboardOnly],
    languages: const [
      LanguageSupport(language: 'Português', hasInterface: null, hasAudio: true, hasSubtitles: null),
      LanguageSupport(language: 'Inglês', hasInterface: null, hasAudio: null, hasSubtitles: null),
    ],
    ageRating: AgeRating.fourteen,
    ageRatingDescriptors: const ['Violência'],
    systemRequirements: const [
      PlatformRequirements(
        platform: Platform.windows,
        minimum: [
          RequirementItem(label: 'Sistema operacional', value: 'Windows 10'),
          RequirementItem(label: 'Memória', value: '4 GB de RAM'),
        ],
        recommended: [RequirementItem(label: 'Memória', value: '8 GB de RAM')],
      ),
      PlatformRequirements(
        platform: Platform.macos,
        minimum: [RequirementItem(label: 'Sistema operacional', value: 'macOS 12')],
        recommended: [],
      ),
    ],
  );
}

/// Jogos com os casos que mudam a tela: promoção, preço cheio, dólar, gratuito,
/// sem preço, sem data e sem análises.
final List<GameDetails> testGames = [
  _buildGame(id: '1', title: 'Órbita Zero', genreIds: [GenreId.action, GenreId.adventure]),
  _buildGame(
    id: '2',
    title: 'Turbo Lata',
    genreIds: [GenreId.racing],
    priceInCents: 3999,
    currentPriceInCents: 3999,
    discountPercent: 0,
    releaseDate: '2026-11-20',
  ),
  _buildGame(
    id: '3',
    title: 'Liberdade',
    genreIds: [GenreId.action],
    priceInCents: 1499,
    currentPriceInCents: 149,
    currencyCode: 'USD',
    reviewSummary: null,
  ),
  _buildGame(
    id: '4',
    title: 'Cidade Livre',
    genreIds: [GenreId.strategy, GenreId.simulation],
    priceInCents: 0,
    currentPriceInCents: 0,
    discountPercent: 0,
    releaseDate: null,
  ),
  _buildGame(
    id: '5',
    title: 'Reino das Latas',
    genreIds: [GenreId.rpg],
    priceInCents: null,
    currentPriceInCents: null,
    discountPercent: 0,
  ),
  _buildGame(id: '6', title: 'Aventura Gasosa', genreIds: [GenreId.adventure], currentPriceInCents: 1299),
  _buildGame(id: '7', title: 'Corrida Espacial', genreIds: [GenreId.racing], currentPriceInCents: 2599),
  _buildGame(id: '8', title: 'Estrategista', genreIds: [GenreId.strategy], currentPriceInCents: 4599),
];

class _FakeGameRepository implements GameRepository {
  @override
  Future<List<GameShowcase>> getStoreCatalog() async => testGames;

  @override
  Future<List<GameShowcase>> getShowcasesByGenre(GenreId genreId) async =>
      testGames.where((game) => game.genres.any((genre) => genre.id == genreId)).toList();

  @override
  Future<List<GameShowcase>> searchCatalog(String searchTerm, {required int limit}) async =>
      testGames.take(limit).toList();

  @override
  Future<GameDetails?> getGameDetails(String gameId) async => testGames.where((game) => game.id == gameId).firstOrNull;

  @override
  Future<List<GameShowcase>> getGamesByIds(List<String> gameIds) async => [
    for (final gameId in gameIds) ?testGames.where((game) => game.id == gameId).firstOrNull,
  ];
}

const UserProfile testUser = UserProfile(
  id: 'u1',
  fullName: 'Maria da Silva',
  nickname: 'maria_gamer',
  birthDate: '2000-05-10',
  address: 'Rua das Flores, 123, Ijuí - RS',
  email: 'maria@exemplo.com',
  createdAt: '2026-11-04T15:30:00.000Z',
);

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({required this.isSignedIn});

  bool isSignedIn;
  final StreamController<void> _expirations = StreamController<void>.broadcast();

  @override
  bool get hasStoredSession => isSignedIn;

  @override
  Stream<void> get sessionExpirations => _expirations.stream;

  @override
  Future<UserProfile> getCurrentUser() async => testUser;

  @override
  Future<UserProfile> signIn({required String email, required String password}) async {
    isSignedIn = true;
    return testUser;
  }

  @override
  Future<UserProfile> register(RegistrationData registration) async => testUser;

  @override
  Future<void> signOutRemotely(String token) async {}

  @override
  Future<String?> clearStoredSession() async {
    final wasSignedIn = isSignedIn;
    isSignedIn = false;
    return wasSignedIn ? 'token' : null;
  }

  @override
  Future<UserProfile> updateProfile(String userId, ProfileChanges changes) async => testUser;

  @override
  Future<void> deleteAccount(String userId) async {}
}

class _FakeCollectionRepository implements CollectionRepository {
  final Map<CollectionName, List<CollectionEntry>> _entries = {
    CollectionName.cart: [
      const CollectionEntry(gameId: '1', addedAt: '2026-12-10T10:00:00.000Z'),
      const CollectionEntry(gameId: '3', addedAt: '2026-12-11T10:00:00.000Z'),
    ],
    CollectionName.wishlist: [
      const CollectionEntry(gameId: '2', addedAt: '2026-12-01T10:00:00.000Z'),
      const CollectionEntry(gameId: '6', addedAt: '2026-12-02T10:00:00.000Z'),
      const CollectionEntry(gameId: '5', addedAt: '2026-12-03T10:00:00.000Z'),
    ],
    CollectionName.library: [
      const CollectionEntry(gameId: '4', addedAt: '2026-12-01T10:00:00.000Z', lastPlayedAt: '2026-12-05T10:00:00.000Z'),
      const CollectionEntry(gameId: '7', addedAt: '2026-12-12T10:00:00.000Z'),
    ],
  };

  @override
  Future<List<CollectionEntry>> getEntries(CollectionName collection) async => [..._entries[collection]!];

  @override
  Future<CollectionEntry> addGame(CollectionName collection, Game game) async {
    final entry = CollectionEntry(gameId: game.id, addedAt: '2026-12-13T10:00:00.000Z');
    _entries[collection]!.add(entry);
    return entry;
  }

  @override
  Future<void> removeGame(CollectionName collection, String gameId) async =>
      _entries[collection]!.removeWhere((entry) => entry.gameId == gameId);

  @override
  Future<List<CollectionEntry>> moveWishlistGame(String gameId, int position) async {
    final wishlist = _entries[CollectionName.wishlist]!;
    final entry = wishlist.firstWhere((item) => item.gameId == gameId);
    wishlist
      ..remove(entry)
      ..insert(position - 1, entry);
    return [...wishlist];
  }

  @override
  Future<CollectionEntry> markLibraryGamePlayed(String gameId) async {
    final library = _entries[CollectionName.library]!;
    final index = library.indexWhere((entry) => entry.gameId == gameId);
    library[index] = CollectionEntry(
      gameId: gameId,
      addedAt: library[index].addedAt,
      lastPlayedAt: '2026-12-13T10:00:00.000Z',
    );
    return library[index];
  }
}

// Na biblioteca, o jogo 7 tem instalador e o 4 já está instalado: a tela
// mostra o "Instalar", o "Jogar" e o "Desinstalar".
class _FakeGameInstallationRepository implements GameInstallationRepository {
  static const _installedGame = InstalledGame(gameId: '4', version: '1.0', executablePath: r'C:\Jogos\4\Jogo.exe');

  @override
  Future<List<GamePackage>> getAvailablePackages() async => const [
    GamePackage(gameId: '4', version: '1.0', executable: 'Jogo.exe', sizeInBytes: 52428800, sha256: 'abc'),
    GamePackage(gameId: '7', version: '1.0', executable: 'Jogo.exe', sizeInBytes: 123456789, sha256: 'def'),
  ];

  @override
  Future<Map<String, InstalledGame>> getInstalledGames() async => const {'4': _installedGame};

  @override
  Future<InstalledGame> install(GamePackage gamePackage, {required void Function(InstallProgress) onProgress}) async {
    return InstalledGame(gameId: gamePackage.gameId, version: gamePackage.version, executablePath: 'Jogo.exe');
  }

  @override
  void cancelInstallation(String gameId) {}

  @override
  Future<void> uninstall(String gameId) async {}

  @override
  Future<void> launch(InstalledGame installedGame) async {}
}

class _FakeOrderRepository implements OrderRepository {
  @override
  Future<Order> placeOrder(OrderRequest orderRequest) async => Order(
    id: 'CAN-TESTE',
    gameIds: orderRequest.gameIds,
    paymentMethod: orderRequest.paymentMethod,
    createdAt: '2026-12-13T10:00:00.000Z',
    totals: const [
      MoneyAmount(amountInCents: 599, currencyCode: 'BRL'),
      MoneyAmount(amountInCents: 149, currencyCode: 'USD'),
    ],
  );
}

Future<void> _registerFakeDependencies({required bool isSignedIn}) async {
  await serviceLocator.reset();
  serviceLocator
    ..registerLazySingleton<GameRepository>(_FakeGameRepository.new)
    ..registerLazySingleton<GenreRepository>(() => const GenreRepositoryImpl())
    ..registerLazySingleton<AuthRepository>(() => _FakeAuthRepository(isSignedIn: isSignedIn))
    ..registerLazySingleton<CollectionRepository>(_FakeCollectionRepository.new)
    ..registerLazySingleton<OrderRepository>(_FakeOrderRepository.new)
    ..registerLazySingleton<GameInstallationRepository>(_FakeGameInstallationRepository.new);
  registerDomainAndPresentation(desktopWindow: NoopDesktopWindow());
}

bool _areFontsLoaded = false;

// Sem isto, o teste usa uma fonte de letras quadradas, mais largas que as da
// Can, e acusaria cortes que não existem na janela de verdade.
Future<void> _loadAppFonts() async {
  if (_areFontsLoaded) {
    return;
  }
  final rajdhani = FontLoader('Rajdhani')..addFont(rootBundle.load('assets/fonts/Rajdhani-SemiBold.ttf'));
  final roboto = FontLoader('Roboto')
    ..addFont(rootBundle.load('assets/fonts/Roboto-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/Roboto-Medium.ttf'));
  await Future.wait([rajdhani.load(), roboto.load()]);
  _areFontsLoaded = true;
}

/// Abre o app na [location], com as animações desligadas (como quando o
/// Windows pede menos movimento). Uma janela bem alta monta a tela inteira de
/// uma vez, para as verificações não deixarem de fora o que estaria rolado.
Future<void> pumpCanApp(
  WidgetTester tester, {
  required String location,
  bool isSignedIn = false,
  Size windowSize = const Size(1366, 768),
  double devicePixelRatio = 1,
  double textScaleFactor = 1,
}) async {
  Intl.defaultLocale = 'pt_BR';
  await initializeDateFormatting('pt_BR');
  await tester.runAsync(_loadAppFonts);
  await _registerFakeDependencies(isSignedIn: isSignedIn);
  tester.view
    ..physicalSize = windowSize * devicePixelRatio
    ..devicePixelRatio = devicePixelRatio;
  tester.platformDispatcher
    ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true)
    ..textScaleFactorTestValue = textScaleFactor;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher
      ..clearAccessibilityFeaturesTestValue()
      ..clearTextScaleFactorTestValue();
  });
  await tester.pumpWidget(CanApp(initialLocation: location));
  await settleApp(tester);
}

/// Deixa terminar as cargas falsas e as pausas de digitação, sem esperar
/// animações infinitas (a arte das telas de conta nunca para).
Future<void> settleApp(WidgetTester tester) async {
  for (var frame = 0; frame < 10; frame++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Fecha o app e deixa vencer os temporizadores pendentes (pausas da busca,
/// do carrossel e da cápsula), para o teste não terminar com timers vivos.
Future<void> closeCanApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 10));
}
