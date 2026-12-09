import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors/app_exception.dart';

sealed class PageDataState<T> extends Equatable {
  const PageDataState();

  @override
  List<Object?> get props => [];
}

final class PageDataLoading<T> extends PageDataState<T> {
  const PageDataLoading();
}

final class PageDataLoaded<T> extends PageDataState<T> {
  const PageDataLoaded(this.data);

  final T data;

  @override
  List<Object?> get props => [data];
}

/// O endereço não leva a nada (jogo ou gênero inexistente): a tela mostra o 404.
final class PageDataNotFound<T> extends PageDataState<T> {
  const PageDataNotFound();
}

/// A API não respondeu: a tela mostra o aviso com "Tentar de novo".
final class PageDataFailure<T> extends PageDataState<T> {
  const PageDataFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

/// Carrega os dados de uma tela do catálogo (loja, gênero, jogo). Recebe o
/// caso de uso como função, então serve a todas sem saber de nenhuma.
class PageDataCubit<T> extends Cubit<PageDataState<T>> {
  PageDataCubit(this._load) : super(PageDataLoading<T>());

  /// Devolve null quando o conteúdo não existe.
  final Future<T?> Function() _load;

  Future<void> load() async {
    emit(PageDataLoading<T>());
    try {
      final data = await _load();
      if (!isClosed) {
        emit(data == null ? PageDataNotFound<T>() : PageDataLoaded<T>(data));
      }
    } catch (error) {
      if (!isClosed) {
        emit(PageDataFailure<T>(AppException.describe(error, fallback: AppException.unreachableMessage)));
      }
    }
  }
}
