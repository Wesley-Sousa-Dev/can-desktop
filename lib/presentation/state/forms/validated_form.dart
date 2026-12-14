import 'package:flutter/widgets.dart';

typedef FieldValidator = String? Function(String value);

// Estado e validação de formulários. O momento de mostrar cada erro segue o
// que é menos frustrante para quem preenche:
// - antes do primeiro envio, só valida ao sair de um campo que já tem algo digitado;
// - depois de tentar enviar, revalida a cada tecla, e o erro some assim que o campo fica certo.
class ValidatedForm<F extends Enum> extends ChangeNotifier {
  ValidatedForm({required Map<F, String> initialValues, required Map<F, FieldValidator> validators})
    : _validators = validators {
    for (final field in validators.keys) {
      final controller = TextEditingController(text: initialValues[field] ?? '');
      _lastValues[field] = controller.text;
      controller.addListener(() => _handleChange(field));
      _controllers[field] = controller;

      final focusNode = FocusNode(debugLabel: field.name);
      focusNode.addListener(() {
        if (!focusNode.hasFocus) {
          _handleBlur(field);
        }
      });
      _focusNodes[field] = focusNode;
    }
  }

  final Map<F, FieldValidator> _validators;
  final Map<F, TextEditingController> _controllers = {};
  final Map<F, FocusNode> _focusNodes = {};
  final Map<F, String> _lastValues = {};
  final Map<F, String> _errors = {};
  bool _hasAttemptedSubmit = false;

  TextEditingController controllerOf(F field) => _controllers[field]!;

  FocusNode focusNodeOf(F field) => _focusNodes[field]!;

  String valueOf(F field) => _controllers[field]!.text;

  String? errorOf(F field) => _errors[field];

  /// Erros na ordem em que os campos aparecem na tela, para o resumo de erros.
  List<(F, String)> get orderedErrors => [
    for (final field in _validators.keys)
      if (_errors[field] case final message?) (field, message),
  ];

  String? _findFieldError(F field) => _validators[field]!(valueOf(field));

  void setFieldError(F field, String? message) {
    if (message == null) {
      _errors.remove(field);
    } else {
      _errors[field] = message;
    }
    notifyListeners();
  }

  void _handleChange(F field) {
    // O controlador também avisa quando só o cursor muda de lugar.
    if (_lastValues[field] == valueOf(field)) {
      return;
    }
    _lastValues[field] = valueOf(field);
    if (_hasAttemptedSubmit || _errors.containsKey(field)) {
      setFieldError(field, _findFieldError(field));
    }
  }

  void _handleBlur(F field) {
    if (_hasAttemptedSubmit || valueOf(field).isNotEmpty) {
      setFieldError(field, _findFieldError(field));
    }
  }

  /// Valida tudo e devolve os erros encontrados (vazio quando está tudo certo).
  Map<F, String> validateAllFields() {
    _hasAttemptedSubmit = true;
    _errors.clear();
    for (final field in _validators.keys) {
      final message = _findFieldError(field);
      if (message != null) {
        _errors[field] = message;
      }
    }
    notifyListeners();
    return Map.of(_errors);
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    for (final focusNode in _focusNodes.values) {
      focusNode.dispose();
    }
    super.dispose();
  }
}
