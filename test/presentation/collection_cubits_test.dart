import 'package:bloc_test/bloc_test.dart';
import 'package:can_desktop/core/errors/app_exception.dart';
import 'package:can_desktop/domain/entities/collection_entry.dart';
import 'package:can_desktop/domain/entities/game.dart';
import 'package:can_desktop/domain/usecases/collection_usecases.dart';
import 'package:can_desktop/presentation/state/collections/collection_cubits.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures.dart';

class _MockGetEntries extends Mock implements GetCollectionEntries {}

class _MockAddGame extends Mock implements AddGameToCollection {}

class _MockRemoveGame extends Mock implements RemoveGameFromCollection {}

class _MockMoveGame extends Mock implements MoveWishlistGame {}

const _first = CollectionEntry(gameId: '1', addedAt: '2026-12-01T10:00:00.000Z');
const _second = CollectionEntry(gameId: '2', addedAt: '2026-12-02T10:00:00.000Z');

void main() {
  late _MockGetEntries getEntries;
  late _MockAddGame addGame;
  late _MockRemoveGame removeGame;
  late _MockMoveGame moveGame;

  setUpAll(() {
    registerFallbackValue(CollectionName.cart);
    registerFallbackValue(buildGame());
  });

  setUp(() {
    getEntries = _MockGetEntries();
    addGame = _MockAddGame();
    removeGame = _MockRemoveGame();
    moveGame = _MockMoveGame();
  });

  CartCubit buildCart() => CartCubit(getEntries, addGame, removeGame);

  blocTest<CartCubit, CollectionState>(
    'carrega a coleção da API',
    setUp: () => when(() => getEntries(CollectionName.cart)).thenAnswer((_) async => [_first]),
    build: buildCart,
    act: (cart) => cart.reload(),
    expect: () => [
      const CollectionState(status: CollectionStatus.loading, entries: []),
      const CollectionState(status: CollectionStatus.ready, entries: [_first]),
    ],
  );

  blocTest<CartCubit, CollectionState>(
    'adiciona na hora e troca pela resposta da API',
    setUp: () => when(() => addGame(CollectionName.cart, any())).thenAnswer((_) async => _second),
    build: buildCart,
    seed: () => const CollectionState(status: CollectionStatus.ready, entries: [_first]),
    act: (cart) => cart.add(buildGame(id: '2')),
    expect: () => [
      isA<CollectionState>().having((state) => state.gameIds, 'ids na hora', ['1', '2']),
      const CollectionState(status: CollectionStatus.ready, entries: [_first, _second]),
    ],
  );

  blocTest<CartCubit, CollectionState>(
    'desfaz a remoção quando a API recusa',
    setUp: () => when(
      () => removeGame(CollectionName.cart, '1'),
    ).thenThrow(const AppException(500, AppException.genericServerMessage)),
    build: buildCart,
    seed: () => const CollectionState(status: CollectionStatus.ready, entries: [_first, _second]),
    act: (cart) async {
      await expectLater(cart.remove('1'), throwsA(isA<AppException>()));
    },
    expect: () => [
      const CollectionState(status: CollectionStatus.ready, entries: [_second]),
      const CollectionState(status: CollectionStatus.ready, entries: [_first, _second]),
    ],
  );

  blocTest<WishlistCubit, CollectionState>(
    'mover leva o jogo para a posição do alvo e envia essa posição à API',
    setUp: () => when(() => moveGame('2', 0)).thenAnswer((_) async => [_second, _first]),
    build: () => WishlistCubit(getEntries, addGame, removeGame, moveGame),
    seed: () => const CollectionState(status: CollectionStatus.ready, entries: [_first, _second]),
    act: (wishlist) => wishlist.move('2', '1'),
    // A resposta da API confirma a ordem otimista, então não há um segundo estado.
    expect: () => [
      const CollectionState(status: CollectionStatus.ready, entries: [_second, _first]),
    ],
    verify: (_) => verify(() => moveGame('2', 0)).called(1),
  );

  blocTest<CartCubit, CollectionState>(
    'sair da conta esvazia a coleção',
    build: buildCart,
    seed: () => const CollectionState(status: CollectionStatus.ready, entries: [_first]),
    act: (cart) => cart.reset(),
    expect: () => [CollectionState.signedOut],
  );

  test('a coleção não aceita o mesmo jogo duas vezes', () async {
    final cart = buildCart()..emit(const CollectionState(status: CollectionStatus.ready, entries: [_first]));
    await cart.add(buildGame(id: '1'));
    verifyNever(() => addGame(any(), any<Game>()));
    await cart.close();
  });
}
