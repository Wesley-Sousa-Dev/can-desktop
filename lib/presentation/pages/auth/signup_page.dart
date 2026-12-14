import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/formatting/date_format.dart';
import '../../../domain/entities/account_result.dart';
import '../../../domain/entities/user_profile.dart';
import '../../../domain/rules/account_validation.dart';
import '../../navigation/app_routes.dart';
import '../../state/forms/validated_form.dart';
import '../../state/session/session_cubit.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/forms/form_feedback.dart';
import '../../widgets/forms/form_fields.dart';
import '../../widgets/ui/buttons.dart';
import '../../widgets/ui/layout.dart';
import 'auth_layout.dart';

/// Os nomes são os mesmos dos campos da API, para os erros dela voltarem ao campo certo.
enum SignupField { fullName, nickname, birthDate, address, email, password }

class SignupPage extends StatefulWidget {
  const SignupPage({super.key, this.redirectTo});

  /// Tela para onde a pessoa vai depois de criar a conta. Sem ela, vai para o perfil.
  final String? redirectTo;

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final ValidatedForm<SignupField> _form = ValidatedForm(
    initialValues: const {},
    validators: {
      SignupField.fullName: validateFullName,
      SignupField.nickname: validateNickname,
      // O campo mostra dd/mm/aaaa; a regra confere a data em ISO.
      SignupField.birthDate: (birthDate) => validateBirthDate(brazilianDateToIso(birthDate)),
      SignupField.address: validateAddress,
      SignupField.email: validateEmail,
      SignupField.password: validateNewPassword,
    },
  );
  final FocusNode _errorSummaryFocusNode = FocusNode(debugLabel: 'signup-error-summary');
  bool _isSubmitting = false;

  /// Falha que não pertence a um campo, como o servidor fora do ar.
  String? _formError;

  @override
  void dispose() {
    _form.dispose();
    _errorSummaryFocusNode.dispose();
    super.dispose();
  }

  void _focusErrorSummary() {
    WidgetsBinding.instance.addPostFrameCallback((_) => focusAndReveal(_errorSummaryFocusNode));
  }

  Future<void> _submit() async {
    if (_isSubmitting) {
      return;
    }
    setState(() => _formError = null);
    if (_form.validateAllFields().isNotEmpty) {
      _focusErrorSummary();
      return;
    }

    setState(() => _isSubmitting = true);
    final result = await context.read<SessionCubit>().register(
      RegistrationData(
        fullName: _form.valueOf(SignupField.fullName).trim(),
        nickname: _form.valueOf(SignupField.nickname).trim(),
        birthDate: brazilianDateToIso(_form.valueOf(SignupField.birthDate)),
        address: _form.valueOf(SignupField.address).trim(),
        email: _form.valueOf(SignupField.email).trim(),
        password: _form.valueOf(SignupField.password),
      ),
    );
    if (!mounted) {
      return;
    }
    switch (result) {
      case AccountSuccess():
        context.go(widget.redirectTo ?? AppRoutes.profileWelcome);
      case AccountFailure(:final status, :final message, :final fieldErrors):
        // Apelido ou e-mail repetido só é descoberto no servidor: o erro volta para o campo certo.
        final serverFieldErrors = describeServerFieldErrors(
          status,
          fieldErrors,
          SignupField.values.map((field) => field.name),
        );
        setState(() {
          _isSubmitting = false;
          for (final MapEntry(key: fieldName, value: fieldMessage) in serverFieldErrors.entries) {
            _form.setFieldError(SignupField.values.byName(fieldName), fieldMessage);
          }
          _formError = serverFieldErrors.isEmpty ? message : null;
        });
        _focusErrorSummary();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'Criar conta',
      taglineStart: 'Agite, abra e',
      taglineHighlight: 'comece a jogar!',
      child: ListenableBuilder(
        listenable: _form,
        builder: (context, _) {
          final summaryItems = _formError != null
              ? [ErrorSummaryItem(message: _formError!, target: _form.focusNodeOf(SignupField.fullName))]
              : [
                  for (final (field, message) in _form.orderedErrors)
                    ErrorSummaryItem(message: message, target: _form.focusNodeOf(field)),
                ];
          final summaryTitle = _formError != null
              ? 'Não foi possível criar a conta'
              : summaryItems.length == 1
              ? 'Corrija 1 campo para criar a conta'
              : 'Corrija ${summaryItems.length} campos para criar a conta';

          CanTextField textField(
            SignupField field, {
            required String label,
            String? hint,
            double? hintHeight,
            String? placeholder,
            Iterable<String>? autofillHints,
            TextInputType? keyboardType,
            bool autocorrect = true,
          }) {
            return CanTextField(
              label: label,
              controller: _form.controllerOf(field),
              focusNode: _form.focusNodeOf(field),
              error: _form.errorOf(field),
              hint: hint,
              hintHeight: hintHeight,
              placeholder: placeholder,
              autofillHints: autofillHints,
              keyboardType: keyboardType,
              autocorrect: autocorrect,
              onSubmitted: (_) => _submit(),
            );
          }

          return AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const PageTitle('Criar conta'),
                const SizedBox(height: 8),
                Text(
                  'Leva menos de um minuto. Depois é só escolher o primeiro jogo.',
                  style: AppTextStyles.medium.withColor(AppColors.subtitle),
                ),
                const SizedBox(height: 24),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 24,
                  children: [
                    if (summaryItems.isNotEmpty)
                      FormErrorSummary(title: summaryTitle, items: summaryItems, focusNode: _errorSummaryFocusNode),
                    Text('Todos os campos são obrigatórios.', style: AppTextStyles.small.withColor(AppColors.subtitle)),
                    FieldGroup(
                      legend: 'Sobre você',
                      children: [
                        textField(
                          SignupField.fullName,
                          label: 'Nome completo',
                          placeholder: 'Ex.: Maria da Silva',
                          autofillHints: const [AutofillHints.name],
                        ),
                        CanGrid(
                          columns: 2,
                          stretchRows: false,
                          children: [
                            textField(
                              SignupField.nickname,
                              label: 'Apelido',
                              hint: 'De 3 a 20 caracteres. Aparece no seu perfil.',
                              hintHeight: 42,
                              placeholder: 'Ex.: maria_gamer',
                              autofillHints: const [AutofillHints.username],
                              autocorrect: false,
                            ),
                            DateField(
                              label: 'Data de nascimento',
                              hint: 'É preciso ter pelo menos 13 anos.',
                              hintHeight: 42,
                              controller: _form.controllerOf(SignupField.birthDate),
                              focusNode: _form.focusNodeOf(SignupField.birthDate),
                              error: _form.errorOf(SignupField.birthDate),
                            ),
                          ],
                        ),
                      ],
                    ),
                    FieldGroup(
                      legend: 'Contato',
                      children: [
                        textField(
                          SignupField.address,
                          label: 'Endereço',
                          placeholder: 'Ex.: Rua das Flores, 123, Ijuí - RS',
                          autofillHints: const [AutofillHints.fullStreetAddress],
                        ),
                        textField(
                          SignupField.email,
                          label: 'E-mail',
                          placeholder: 'Ex.: maria@exemplo.com',
                          autofillHints: const [AutofillHints.email],
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                        ),
                      ],
                    ),
                    FieldGroup(
                      legend: 'Acesso',
                      children: [
                        PasswordField(
                          label: 'Senha',
                          hint: 'Mínimo de 8 caracteres, com letras e números.',
                          controller: _form.controllerOf(SignupField.password),
                          focusNode: _form.focusNodeOf(SignupField.password),
                          error: _form.errorOf(SignupField.password),
                          autofillHints: const [AutofillHints.newPassword],
                          onSubmitted: (_) => _submit(),
                        ),
                      ],
                    ),
                    SubmitButton(
                      label: 'Criar conta',
                      loadingLabel: 'Criando conta...',
                      isLoading: _isSubmitting,
                      onPressed: _submit,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Já tem uma conta? ', style: AppTextStyles.medium.withColor(AppColors.subtitle)),
                    TextLink(
                      label: 'Entrar',
                      style: AppTextStyles.medium.emphasized,
                      onPressed: () => context.go(AppRoutes.loginThenReturnTo(widget.redirectTo)),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
