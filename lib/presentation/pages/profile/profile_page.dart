import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/formatting/date_format.dart';
import '../../../core/formatting/text_format.dart';
import '../../../domain/entities/account_result.dart';
import '../../../domain/entities/game.dart';
import '../../../domain/entities/user_profile.dart';
import '../../../domain/rules/account_validation.dart';
import '../../navigation/app_routes.dart';
import '../../state/collections/collection_cubits.dart';
import '../../state/collections/collection_games_cubit.dart';
import '../../state/forms/validated_form.dart';
import '../../state/session/session_cubit.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/breakpoints.dart';
import '../../widgets/forms/form_feedback.dart';
import '../../widgets/forms/form_fields.dart';
import '../../widgets/game/game_card.dart';
import '../../widgets/shell/page_scaffold.dart';
import '../../widgets/ui/badges.dart';
import '../../widgets/ui/buttons.dart';
import '../../widgets/ui/layout.dart';
import '../../widgets/ui/page_states.dart';
import '../../widgets/ui/status_message.dart';

/// Perfil: resumo da conta, estantes da biblioteca e da lista de desejos,
/// edição dos dados e exclusão da conta.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, this.isNewAccount = false});

  /// Chega do cadastro e mostra a mensagem de boas-vindas.
  final bool isNewAccount;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final CollectionGamesCubit _libraryShelf;
  late final CollectionGamesCubit _wishlistShelf;

  @override
  void initState() {
    super.initState();
    final createCollectionGamesCubit = context.read<CreateCollectionGamesCubit>();
    _libraryShelf = createCollectionGamesCubit(context.read<LibraryCubit>());
    _wishlistShelf = createCollectionGamesCubit(context.read<WishlistCubit>());
  }

  @override
  void dispose() {
    _libraryShelf.close();
    _wishlistShelf.close();
    super.dispose();
  }

  void _signOut() {
    context.read<SessionCubit>().signOut();
    context.go(AppRoutes.store);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionCubit>().state;
    final cartCount = context.select<CartCubit, int>((cart) => cart.state.entries.length);

    return switch (session) {
      SessionLoading() => const PageScaffold(title: 'Meu perfil', children: [LoadingText('Carregando perfil...')]),
      SessionSignedOut() => const _SignedOutNotice(),
      SessionSignedIn(:final user) => BlocBuilder<CollectionGamesCubit, CollectionGamesState>(
        bloc: _libraryShelf,
        builder: (context, libraryState) => BlocBuilder<CollectionGamesCubit, CollectionGamesState>(
          bloc: _wishlistShelf,
          builder: (context, wishlistState) => PageScaffold(
            title: 'Meu perfil',
            gap: 40,
            children: [
              if (widget.isNewAccount) _WelcomeMessage(nickname: user.nickname),
              _ProfileHeader(
                user: user,
                libraryCount: libraryState.gameCount,
                wishlistCount: wishlistState.gameCount,
                cartCount: cartCount,
                onSignOut: _signOut,
              ),
              _GameShelf(
                title: 'Biblioteca',
                games: libraryState.games,
                gameCount: libraryState.gameCount,
                isLoading: libraryState.viewState == CollectionViewState.loading,
                emptyMessage: 'Sua biblioteca está vazia. Os jogos que você comprar aparecem aqui.',
                fullListLabel: 'Abrir a biblioteca',
                fullListPath: AppRoutes.library,
              ),
              _GameShelf(
                title: 'Lista de desejos',
                games: wishlistState.games,
                gameCount: wishlistState.gameCount,
                isLoading: wishlistState.viewState == CollectionViewState.loading,
                emptyMessage: 'Nenhum jogo na lista de desejos ainda. Use o botão de coração na página de um jogo.',
                fullListLabel: 'Abrir a lista de desejos',
                fullListPath: AppRoutes.wishlist,
              ),
              _AccountDetails(user: user),
              _DeleteAccountSection(nickname: user.nickname),
            ],
          ),
        ),
      ),
    };
  }
}

class _WelcomeMessage extends StatefulWidget {
  const _WelcomeMessage({required this.nickname});

  final String nickname;

  @override
  State<_WelcomeMessage> createState() => _WelcomeMessageState();
}

class _WelcomeMessageState extends State<_WelcomeMessage> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'welcome');

  @override
  void initState() {
    super.initState();
    // O foco vai para a mensagem uma vez, sem roubar o foco depois.
    WidgetsBinding.instance.addPostFrameCallback((_) => _focusNode.requestFocus());
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focusNode,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: AppRadii.largeAll,
          border: Border.all(color: AppColors.cta),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(LucideIcons.sparkles, size: 20, color: AppColors.cta),
            ),
            Expanded(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text.rich(
                    TextSpan(
                      text: 'Conta criada! Boas-vindas à Can, ',
                      children: [
                        TextSpan(text: widget.nickname, style: AppTextStyles.medium.emphasized),
                        const TextSpan(text: '. '),
                      ],
                    ),
                    style: AppTextStyles.medium,
                  ),
                  TextLink(label: 'Que tal escolher seu primeiro jogo?', onPressed: () => context.go(AppRoutes.store)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignedOutNotice extends StatelessWidget {
  const _SignedOutNotice();

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Meu perfil',
      maxWidth: 672,
      verticalPadding: 64,
      gap: 16,
      children: [
        PageTitle('Entre para ver seu perfil', isUpperCase: false, style: AppTextStyles.xxLarge),
        Text(
          'O perfil mostra sua biblioteca, sua lista de desejos e os dados da sua conta.',
          style: AppTextStyles.medium,
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            CanButton(
              label: 'Entrar',
              isLink: true,
              onPressed: () => context.go(AppRoutes.loginThenReturnTo(AppRoutes.profile)),
            ),
            CanButton(
              label: 'Criar conta',
              isLink: true,
              style: CanButtonStyle.secondary,
              onPressed: () => context.go(AppRoutes.signup),
            ),
          ],
        ),
      ],
    );
  }
}

/// Topo do perfil, como o da Steam: faixa colorida, avatar, apelido e números da conta.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.user,
    required this.libraryCount,
    required this.wishlistCount,
    required this.cartCount,
    required this.onSignOut,
  });

  final UserProfile user;
  final int libraryCount;
  final int wishlistCount;
  final int cartCount;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    Widget stat(String label, int value) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label.toUpperCase(), style: AppTextStyles.small.trackingWide.withColor(AppColors.subtitle)),
            Text('$value', style: AppTextStyles.xxLarge),
          ],
        ),
      ),
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        color: AppColors.panel,
        borderRadius: AppRadii.largeAll,
        boxShadow: AppShadows.strong,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 144,
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [AppColors.primaryHover, AppColors.primary, AppColors.tag]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Transform.translate(
                  offset: const Offset(0, -52),
                  child: Avatar(fullName: user.fullName, size: AvatarSize.large, ringColor: AppColors.panel),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(header: true, child: Text(user.nickname, style: AppTextStyles.xxxLarge)),
                        Text(user.fullName, style: AppTextStyles.medium),
                        Text(
                          'Membro desde ${formatMemberSince(user.createdAt)}',
                          style: AppTextStyles.small.withColor(AppColors.subtitle),
                        ),
                      ],
                    ),
                  ),
                ),
                CanButton(
                  label: 'Sair',
                  style: CanButtonStyle.secondary,
                  horizontalPadding: 16,
                  leadingIcon: LucideIcons.logOut,
                  onPressed: onSignOut,
                ),
              ],
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                stat('Jogos na biblioteca', libraryCount),
                stat('Lista de desejos', wishlistCount),
                stat('No carrinho', cartCount),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GameShelf extends StatelessWidget {
  const _GameShelf({
    required this.title,
    required this.games,
    required this.gameCount,
    required this.isLoading,
    required this.emptyMessage,
    required this.fullListLabel,
    required this.fullListPath,
  });

  final String title;
  final List<Game> games;

  /// Quantos jogos a coleção tem, mesmo antes de os dados de cada um chegarem da API.
  final int gameCount;
  final bool isLoading;
  final String emptyMessage;
  final String fullListLabel;
  final String fullListPath;

  @override
  Widget build(BuildContext context) {
    final Widget content;
    if (isLoading) {
      content = const LoadingText('Carregando jogos...');
    } else if (games.isEmpty) {
      // Estado vazio com um próximo passo, em vez de uma área em branco.
      content = SizedBox(
        width: double.infinity,
        child: DashedBorderBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Text(emptyMessage, style: AppTextStyles.medium.withColor(AppColors.subtitle)),
              CanButton(
                label: 'Explorar a loja',
                isLink: true,
                horizontalPadding: 16,
                onPressed: () => context.go(AppRoutes.store),
              ),
            ],
          ),
        ),
      );
    } else {
      content = CanGrid(
        columns: context.isLargeWindow ? 4 : 2,
        children: [for (final game in games) GameCard(game: game)],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SectionHeader(title: title, description: formatGameCount(gameCount)),
            if (gameCount > 0)
              CanButton(
                label: fullListLabel,
                isLink: true,
                style: CanButtonStyle.textLink,
                horizontalPadding: 0,
                onPressed: () => context.go(fullListPath),
              ),
          ],
        ),
        content,
      ],
    );
  }
}

/// Os nomes são os mesmos dos campos da API, para os erros dela voltarem ao campo certo.
enum _ProfileField { fullName, nickname, email, address }

/// Dados da conta com edição no próprio lugar (equivale a PATCH /users/:id).
class _AccountDetails extends StatefulWidget {
  const _AccountDetails({required this.user});

  final UserProfile user;

  @override
  State<_AccountDetails> createState() => _AccountDetailsState();
}

class _AccountDetailsState extends State<_AccountDetails> {
  final FocusNode _editButtonFocusNode = FocusNode(debugLabel: 'edit-account');
  bool _isEditing = false;
  String _statusMessage = '';

  @override
  void dispose() {
    _editButtonFocusNode.dispose();
    super.dispose();
  }

  // Ao trocar entre ver e editar, o foco vai para onde a pessoa vai agir em
  // seguida, em vez de se perder quando o botão some da tela.
  void _startEditing() {
    setState(() {
      _isEditing = true;
      _statusMessage = '';
    });
  }

  void _finishEditing(String message) {
    setState(() {
      _isEditing = false;
      _statusMessage = message;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _editButtonFocusNode.requestFocus());
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final rows = [
      ('Nome completo', user.fullName),
      ('Apelido', user.nickname),
      ('E-mail', user.email),
      ('Data de nascimento', user.birthDate.isEmpty ? '' : formatLongDate(user.birthDate)),
      ('Endereço', user.address),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const SectionHeader(title: 'Dados da conta'),
            if (!_isEditing)
              CanButton(
                label: 'Editar dados',
                style: CanButtonStyle.secondary,
                horizontalPadding: 16,
                leadingIcon: LucideIcons.pencil,
                focusNode: _editButtonFocusNode,
                onPressed: _startEditing,
              ),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: AppColors.panel,
            borderRadius: AppRadii.largeAll,
            boxShadow: AppShadows.soft,
          ),
          child: _isEditing
              ? _EditAccountForm(
                  user: user,
                  onCancel: () => _finishEditing(''),
                  onSaved: () => _finishEditing('Seus dados foram atualizados.'),
                )
              : CanGrid(
                  columns: 2,
                  stretchRows: false,
                  children: [
                    for (final (term, value) in rows)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(term, style: AppTextStyles.small.withColor(AppColors.subtitle)),
                          Text(value, style: AppTextStyles.medium),
                        ],
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        StatusMessage(_statusMessage, style: AppTextStyles.small.withColor(AppColors.subtitle)),
      ],
    );
  }
}

class _EditAccountForm extends StatefulWidget {
  const _EditAccountForm({required this.user, required this.onCancel, required this.onSaved});

  final UserProfile user;
  final VoidCallback onCancel;
  final VoidCallback onSaved;

  @override
  State<_EditAccountForm> createState() => _EditAccountFormState();
}

class _EditAccountFormState extends State<_EditAccountForm> {
  late final ValidatedForm<_ProfileField> _form = ValidatedForm(
    initialValues: {
      _ProfileField.fullName: widget.user.fullName,
      _ProfileField.nickname: widget.user.nickname,
      _ProfileField.email: widget.user.email,
      _ProfileField.address: widget.user.address,
    },
    validators: {
      _ProfileField.fullName: validateFullName,
      _ProfileField.nickname: validateNickname,
      _ProfileField.email: validateEmail,
      _ProfileField.address: validateAddress,
    },
  );
  final FocusNode _errorSummaryFocusNode = FocusNode(debugLabel: 'profile-error-summary');
  bool _isSubmitting = false;

  /// Falha que não pertence a um campo, como o servidor fora do ar.
  String? _formError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _form.focusNodeOf(_ProfileField.fullName).requestFocus());
  }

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
    final result = await context.read<SessionCubit>().updateProfile(
      ProfileChanges(
        fullName: _form.valueOf(_ProfileField.fullName).trim(),
        nickname: _form.valueOf(_ProfileField.nickname).trim(),
        address: _form.valueOf(_ProfileField.address).trim(),
        email: _form.valueOf(_ProfileField.email).trim(),
      ),
    );
    if (!mounted) {
      return;
    }
    switch (result) {
      case AccountSuccess():
        widget.onSaved();
      case AccountFailure(:final status, :final message, :final fieldErrors):
        final serverFieldErrors = describeServerFieldErrors(
          status,
          fieldErrors,
          _ProfileField.values.map((field) => field.name),
        );
        setState(() {
          _isSubmitting = false;
          for (final MapEntry(key: fieldName, value: fieldMessage) in serverFieldErrors.entries) {
            _form.setFieldError(_ProfileField.values.byName(fieldName), fieldMessage);
          }
          _formError = serverFieldErrors.isEmpty ? message : null;
        });
        _focusErrorSummary();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _form,
      builder: (context, _) {
        final summaryItems = _formError != null
            ? [ErrorSummaryItem(message: _formError!, target: _form.focusNodeOf(_ProfileField.fullName))]
            : [
                for (final (field, message) in _form.orderedErrors)
                  ErrorSummaryItem(message: message, target: _form.focusNodeOf(field)),
              ];

        CanTextField textField(
          _ProfileField field,
          String label, {
          String? hint,
          Iterable<String>? autofillHints,
          bool autocorrect = true,
        }) {
          return CanTextField(
            label: label,
            controller: _form.controllerOf(field),
            focusNode: _form.focusNodeOf(field),
            error: _form.errorOf(field),
            hint: hint,
            autofillHints: autofillHints,
            autocorrect: autocorrect,
            onSubmitted: (_) => _submit(),
          );
        }

        return AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              if (summaryItems.isNotEmpty)
                FormErrorSummary(
                  title: _formError != null ? 'Não foi possível salvar' : 'Corrija os campos abaixo para salvar',
                  items: summaryItems,
                  focusNode: _errorSummaryFocusNode,
                ),
              textField(_ProfileField.fullName, 'Nome completo', autofillHints: const [AutofillHints.name]),
              CanGrid(
                columns: 2,
                stretchRows: false,
                children: [
                  textField(
                    _ProfileField.nickname,
                    'Apelido',
                    hint: 'De 3 a 20 caracteres.',
                    autofillHints: const [AutofillHints.username],
                    autocorrect: false,
                  ),
                  textField(
                    _ProfileField.email,
                    'E-mail',
                    autofillHints: const [AutofillHints.email],
                    autocorrect: false,
                  ),
                ],
              ),
              textField(_ProfileField.address, 'Endereço', autofillHints: const [AutofillHints.fullStreetAddress]),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: 12,
                children: [
                  CanButton(label: 'Cancelar', style: CanButtonStyle.secondary, onPressed: widget.onCancel),
                  SizedBox(
                    width: 224,
                    child: SubmitButton(
                      label: 'Salvar alterações',
                      loadingLabel: 'Salvando...',
                      isLoading: _isSubmitting,
                      onPressed: _submit,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Exclusão da conta (equivale a DELETE /users/:id). Uma ação que não dá para
/// desfazer sempre pede confirmação em uma janela própria (WCAG 3.3.4).
class _DeleteAccountSection extends StatelessWidget {
  const _DeleteAccountSection({required this.nickname});

  final String nickname;

  Future<void> _openConfirmation(BuildContext context) async {
    final sessionCubit = context.read<SessionCubit>();
    final router = GoRouter.of(context);
    final wasDeleted = await showDialog<bool>(
      context: context,
      barrierColor: AppColors.backgroundBase.withValues(alpha: 0.85),
      builder: (dialogContext) => _DeleteAccountDialog(nickname: nickname, sessionCubit: sessionCubit),
    );
    if (wasDeleted == true) {
      router.go(AppRoutes.store);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Excluir conta'),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.destructive),
            borderRadius: AppRadii.largeAll,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [
              Text(
                'Apaga seu perfil, sua biblioteca, sua lista de desejos e seu carrinho. Não dá para desfazer.',
                style: AppTextStyles.medium,
              ),
              CanButton(
                label: 'Excluir minha conta',
                style: CanButtonStyle.destructiveOutline,
                horizontalPadding: 16,
                leadingIcon: LucideIcons.trash2,
                leadingIconColor: AppColors.errorText,
                onPressed: () => _openConfirmation(context),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog({required this.nickname, required this.sessionCubit});

  final String nickname;
  final SessionCubit sessionCubit;

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  bool _isDeleting = false;
  String? _errorMessage;

  Future<void> _confirmDeletion() async {
    if (_isDeleting) {
      return;
    }
    setState(() => _isDeleting = true);
    final result = await widget.sessionCubit.deleteAccount();
    if (!mounted) {
      return;
    }
    if (result.isSuccess) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _isDeleting = false;
        _errorMessage = result.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.panel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 448),
        child: Padding(
          padding: const EdgeInsets.all(24),
          // Dá nome à janela para o leitor de tela, como o aria-labelledby do diálogo do site.
          child: Semantics(
            namesRoute: true,
            explicitChildNodes: true,
            label: 'Excluir a conta ${widget.nickname}?',
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Excluir a conta ${widget.nickname}?', style: AppTextStyles.xLarge),
                const SizedBox(height: 8),
                Text(
                  'Seu perfil, sua biblioteca, sua lista de desejos e seu carrinho serão apagados. Essa ação não pode ser desfeita.',
                  style: AppTextStyles.medium,
                ),
                if (_errorMessage != null) ...[const SizedBox(height: 12), FieldErrorText(_errorMessage!)],
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  spacing: 12,
                  children: [
                    // O primeiro botão é "Cancelar" e recebe o foco: um Enter
                    // apressado não apaga a conta por engano.
                    CanButton(
                      label: 'Cancelar',
                      style: CanButtonStyle.secondary,
                      autofocus: true,
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                    // Texto escuro sobre o vermelho: texto claro ficaria abaixo de 4,5:1.
                    CanButton(
                      label: _isDeleting ? 'Excluindo...' : 'Excluir conta',
                      style: CanButtonStyle.destructive,
                      isEnabled: !_isDeleting,
                      leadingIcon: LucideIcons.trash2,
                      onPressed: _confirmDeletion,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
