import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/entities/account_result.dart';
import '../../../domain/rules/account_validation.dart';
import '../../navigation/app_routes.dart';
import '../../state/forms/validated_form.dart';
import '../../state/session/session_cubit.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/forms/form_feedback.dart';
import '../../widgets/forms/form_fields.dart';
import '../../widgets/ui/buttons.dart';
import '../../widgets/ui/layout.dart';
import 'auth_layout.dart';

enum LoginField { email, password }

const String _invalidCredentialsMessage = 'E-mail ou senha incorretos. Confira os dados e tente de novo.';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.redirectTo});

  /// Tela para onde a pessoa volta depois de entrar. Sem ela, vai para o perfil.
  final String? redirectTo;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final ValidatedForm<LoginField> _form = ValidatedForm(
    initialValues: const {},
    validators: {LoginField.email: validateEmail, LoginField.password: validateLoginPassword},
  );
  final FocusNode _errorSummaryFocusNode = FocusNode(debugLabel: 'login-error-summary');
  bool _isSubmitting = false;
  String? _signInError;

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
    setState(() => _signInError = null);
    if (_form.validateAllFields().isNotEmpty) {
      _focusErrorSummary();
      return;
    }

    setState(() => _isSubmitting = true);
    final result = await context.read<SessionCubit>().signIn(
      email: _form.valueOf(LoginField.email),
      password: _form.valueOf(LoginField.password),
    );
    if (!mounted) {
      return;
    }
    switch (result) {
      case AccountSuccess():
        context.go(widget.redirectTo ?? AppRoutes.profile);
      case AccountFailure(:final status, :final message):
        setState(() {
          _isSubmitting = false;
          // 401: e-mail ou senha errados. Outro código: o servidor explica o que houve.
          _signInError = status == 401 ? _invalidCredentialsMessage : message;
        });
        _focusErrorSummary();
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionCubit>().state;
    return AuthLayout(
      title: 'Entrar',
      taglineStart: 'Abra uma lata de',
      taglineHighlight: 'aventura!',
      child: ListenableBuilder(
        listenable: _form,
        builder: (context, _) {
          // O erro de credenciais não pertence a um campo só, então aparece sozinho no resumo.
          final summaryItems = _signInError != null
              ? [ErrorSummaryItem(message: _signInError!, target: _form.focusNodeOf(LoginField.email))]
              : [
                  for (final (field, message) in _form.orderedErrors)
                    ErrorSummaryItem(message: message, target: _form.focusNodeOf(field)),
                ];

          return AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const PageTitle('Entrar'),
                const SizedBox(height: 8),
                Text(
                  'Que bom ver você de novo. Entre para acessar sua biblioteca e sua lista de desejos.',
                  style: AppTextStyles.medium.withColor(AppColors.subtitle),
                ),
                if (session is SessionSignedIn)
                  Container(
                    margin: const EdgeInsets.only(top: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(color: AppColors.card, borderRadius: AppRadii.mediumAll),
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text.rich(
                          TextSpan(
                            text: 'Você já entrou como ',
                            children: [
                              TextSpan(text: session.user.nickname, style: AppTextStyles.small.emphasized),
                              const TextSpan(text: '. '),
                            ],
                          ),
                          style: AppTextStyles.small,
                        ),
                        TextLink(
                          label: 'Ir para o perfil',
                          style: AppTextStyles.small,
                          onPressed: () => context.go(AppRoutes.profile),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 24),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 20,
                  children: [
                    if (summaryItems.isNotEmpty)
                      FormErrorSummary(
                        title: _signInError != null
                            ? 'Não foi possível entrar'
                            : 'Corrija os campos abaixo para entrar',
                        items: summaryItems,
                        focusNode: _errorSummaryFocusNode,
                      ),
                    Text('Campos com * são obrigatórios.', style: AppTextStyles.small.withColor(AppColors.subtitle)),
                    CanTextField(
                      label: 'E-mail',
                      controller: _form.controllerOf(LoginField.email),
                      focusNode: _form.focusNodeOf(LoginField.email),
                      error: _form.errorOf(LoginField.email),
                      placeholder: 'Ex.: maria@email.com',
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) => _form.focusNodeOf(LoginField.password).requestFocus(),
                    ),
                    PasswordField(
                      label: 'Senha',
                      controller: _form.controllerOf(LoginField.password),
                      focusNode: _form.focusNodeOf(LoginField.password),
                      error: _form.errorOf(LoginField.password),
                      autofillHints: const [AutofillHints.password],
                      onSubmitted: (_) => _submit(),
                    ),
                    SubmitButton(
                      label: 'Entrar',
                      loadingLabel: 'Entrando...',
                      isLoading: _isSubmitting,
                      onPressed: _submit,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Ainda não tem conta? ', style: AppTextStyles.medium.withColor(AppColors.subtitle)),
                    TextLink(
                      label: 'Criar conta',
                      style: AppTextStyles.medium.emphasized,
                      onPressed: () => context.go(AppRoutes.signupThenReturnTo(widget.redirectTo)),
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
