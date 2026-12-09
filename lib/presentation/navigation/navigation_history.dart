import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

/// Histórico de telas, para os botões e atalhos de voltar e avançar (como os
/// do navegador e os do cliente da Steam). Funciona com o botão lateral do
/// mouse e com Alt + ← / Alt + →.
class NavigationHistory extends ChangeNotifier {
  NavigationHistory(this._router) {
    _router.routerDelegate.addListener(_recordCurrentLocation);
    _recordCurrentLocation();
  }

  final GoRouter _router;
  final List<String> _locations = [];
  int _currentIndex = -1;
  bool _isTraveling = false;

  bool get canGoBack => _currentIndex > 0;

  bool get canGoForward => _currentIndex < _locations.length - 1;

  String get _currentLocation => _router.routerDelegate.currentConfiguration.uri.toString();

  void _recordCurrentLocation() {
    final location = _currentLocation;
    // Antes da primeira rota, o roteador ainda não tem endereço.
    if (location.isEmpty) {
      return;
    }
    if (_isTraveling) {
      _isTraveling = false;
      notifyListeners();
      return;
    }
    if (_currentIndex >= 0 && _locations[_currentIndex] == location) {
      return;
    }
    // Abrir uma tela nova depois de voltar descarta as telas "à frente".
    _locations
      ..removeRange(_currentIndex + 1, _locations.length)
      ..add(location);
    _currentIndex = _locations.length - 1;
    notifyListeners();
  }

  void goBack() => _travelTo(_currentIndex - 1);

  void goForward() => _travelTo(_currentIndex + 1);

  void _travelTo(int index) {
    if (index < 0 || index >= _locations.length) {
      return;
    }
    _currentIndex = index;
    _isTraveling = true;
    _router.go(_locations[index]);
  }

  @override
  void dispose() {
    _router.routerDelegate.removeListener(_recordCurrentLocation);
    super.dispose();
  }
}
