import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/formatting/date_format.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_text_styles.dart';
import '../ui/buttons.dart';
import '../ui/pressable.dart';

/// Mostra o contorno de foco enquanto o campo de texto está focado, como o
/// :focus-visible do navegador faz com campos de digitação.
class _FieldFocusRing extends StatefulWidget {
  const _FieldFocusRing({required this.focusNode, required this.child});

  final FocusNode focusNode;
  final Widget child;

  @override
  State<_FieldFocusRing> createState() => _FieldFocusRingState();
}

class _FieldFocusRingState extends State<_FieldFocusRing> {
  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_refresh);
  }

  @override
  void didUpdateWidget(_FieldFocusRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_refresh);
      widget.focusNode.addListener(_refresh);
    }
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    widget.focusNode.removeListener(_refresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FocusRing(isVisible: widget.focusNode.hasFocus, child: widget.child);
  }
}

InputDecoration _inputDecoration({
  required String? placeholder,
  required bool hasError,
  Widget? prefixIcon,
  Widget? suffixIcon,
  Color fillColor = AppColors.background,
}) {
  final border = OutlineInputBorder(
    borderRadius: AppRadii.mediumAll,
    borderSide: BorderSide(color: hasError ? AppColors.destructive : AppColors.borderInput),
  );
  return InputDecoration(
    isDense: true,
    filled: true,
    fillColor: fillColor,
    hintText: placeholder,
    hintStyle: AppTextStyles.medium.withColor(AppColors.placeholder),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    border: border,
    enabledBorder: border,
    focusedBorder: border,
    errorBorder: border,
    prefixIcon: prefixIcon,
    prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 44),
    suffixIcon: suffixIcon,
    suffixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 44),
  );
}

/// Mensagem de erro do campo: ícone e texto, além da borda vermelha, para não
/// depender só da cor (WCAG 1.4.1).
class FieldErrorText extends StatelessWidget {
  const FieldErrorText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(LucideIcons.circleAlert, size: 16, color: AppColors.errorText),
        ),
        Expanded(child: Text(message, style: AppTextStyles.small.withColor(AppColors.errorText))),
      ],
    );
  }
}

/// Campo de texto com rótulo sempre visível acima, nunca só o placeholder. O
/// placeholder traz um exemplo, e a dica e o erro ficam ligados ao campo para
/// o leitor de tela ler os dois ao entrar nele.
class CanTextField extends StatelessWidget {
  const CanTextField({
    super.key,
    required this.label,
    required this.controller,
    required this.focusNode,
    this.error,
    this.hint,
    this.hintHeight,
    this.placeholder,
    this.isRequired = true,
    this.obscureText = false,
    this.trailing,
    this.keyboardType,
    this.autofillHints,
    this.inputFormatters,
    this.textInputAction,
    this.onSubmitted,
    this.autocorrect = true,
  });

  final String label;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String? error;

  /// Instrução que aparece antes do erro, como "Mínimo de 8 caracteres".
  final String? hint;

  /// Altura mínima da dica com o texto a 100%. Duas dicas lado a lado usam a
  /// mesma, para os campos ficarem alinhados.
  final double? hintHeight;
  final String? placeholder;
  final bool isRequired;
  final bool obscureText;

  /// Controle extra dentro do campo, como o botão de mostrar senha.
  final Widget? trailing;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final bool autocorrect;

  @override
  Widget build(BuildContext context) {
    final semanticHint = [?hint, ?error].join('. ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        // O asterisco é só visual; o leitor de tela ouve "obrigatório".
        ExcludeSemantics(
          child: Text.rich(
            TextSpan(
              text: label,
              children: [if (isRequired) const TextSpan(text: ' *')],
            ),
            style: AppTextStyles.medium.emphasized,
          ),
        ),
        if (hint != null)
          ExcludeSemantics(
            // Altura mínima, e não fixa: com o "Tamanho do texto" do Windows
            // ampliado, a reserva cresce junto e a dica nunca é cortada.
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: MediaQuery.textScalerOf(context).scale(hintHeight ?? 0)),
              child: Text(hint!, style: AppTextStyles.small.withColor(AppColors.subtitle)),
            ),
          ),
        _FieldFocusRing(
          focusNode: focusNode,
          child: Semantics(
            label: isRequired ? '$label, obrigatório' : label,
            hint: semanticHint.isEmpty ? null : semanticHint,
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              obscureText: obscureText,
              keyboardType: keyboardType,
              autofillHints: autofillHints,
              inputFormatters: inputFormatters,
              textInputAction: textInputAction,
              onSubmitted: onSubmitted,
              autocorrect: autocorrect,
              enableSuggestions: autocorrect,
              style: AppTextStyles.medium,
              cursorColor: AppColors.primaryFocus,
              decoration: _inputDecoration(placeholder: placeholder, hasError: error != null, suffixIcon: trailing),
            ),
          ),
        ),
        if (error != null) ExcludeSemantics(child: FieldErrorText(error!)),
      ],
    );
  }
}

/// Mostrar a senha ajuda a conferir o que foi digitado sem precisar de um
/// segundo campo de "confirmar senha" (WCAG 3.3.7, entrada redundante).
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.label,
    required this.controller,
    required this.focusNode,
    this.error,
    this.hint,
    this.autofillHints,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String? error;
  final String? hint;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _isPasswordVisible = false;

  @override
  Widget build(BuildContext context) {
    return CanTextField(
      label: widget.label,
      controller: widget.controller,
      focusNode: widget.focusNode,
      error: widget.error,
      hint: widget.hint,
      obscureText: !_isPasswordVisible,
      autofillHints: widget.autofillHints,
      autocorrect: false,
      onSubmitted: widget.onSubmitted,
      trailing: CanIconButton(
        icon: _isPasswordVisible ? LucideIcons.eyeOff : LucideIcons.eye,
        semanticLabel: 'Mostrar senha',
        iconSize: 20,
        isRound: false,
        hasBorder: false,
        hoverBackground: null,
        color: AppColors.subtitle,
        hoverColor: AppColors.title,
        onPressed: () => setState(() => _isPasswordVisible = !_isPasswordVisible),
      ),
    );
  }
}

/// Converte o que é digitado em "dd/mm/aaaa", com as barras no lugar certo.
class _BrazilianDateInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final limitedDigits = digits.length > 8 ? digits.substring(0, 8) : digits;
    final buffer = StringBuffer();
    for (var index = 0; index < limitedDigits.length; index++) {
      if (index == 2 || index == 4) {
        buffer.write('/');
      }
      buffer.write(limitedDigits[index]);
    }
    final text = buffer.toString();
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Data no formato brasileiro, digitada ou escolhida no calendário.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.controller,
    required this.focusNode,
    this.error,
    this.hint,
    this.hintHeight,
    this.firstDate,
  });

  final String label;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String? error;
  final String? hint;
  final double? hintHeight;
  final DateTime? firstDate;

  Future<void> _pickDate(BuildContext context) async {
    final isoDate = brazilianDateToIso(controller.text);
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      locale: const Locale('pt', 'BR'),
      initialDate: isoDate.isEmpty ? DateTime(now.year - 18) : DateTime.parse(isoDate),
      firstDate: firstDate ?? DateTime(1900),
      lastDate: now,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      helpText: 'Escolha a data de nascimento',
    );
    if (pickedDate != null) {
      controller.text = dateToBrazilian(pickedDate);
    }
    focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return CanTextField(
      label: label,
      controller: controller,
      focusNode: focusNode,
      error: error,
      hint: hint,
      hintHeight: hintHeight,
      placeholder: 'dd/mm/aaaa',
      keyboardType: TextInputType.datetime,
      autofillHints: const [AutofillHints.birthday],
      inputFormatters: [_BrazilianDateInputFormatter()],
      trailing: CanIconButton(
        icon: LucideIcons.calendar,
        semanticLabel: 'Abrir calendário',
        iconSize: 20,
        isRound: false,
        hasBorder: false,
        hoverBackground: null,
        color: AppColors.subtitle,
        hoverColor: AppColors.title,
        onPressed: () => _pickDate(context),
      ),
    );
  }
}

/// Campo de busca que filtra enquanto a pessoa digita. O rótulo fica visível,
/// e o placeholder só dá exemplos do que dá para buscar.
class SearchField extends StatefulWidget {
  const SearchField({
    super.key,
    required this.label,
    required this.value,
    required this.placeholder,
    required this.onChanged,
    this.focusNode,
  });

  final String label;
  final String value;
  final String placeholder;
  final ValueChanged<String> onChanged;

  /// Permite devolver o foco ao campo, por exemplo depois de limpar a busca.
  final FocusNode? focusNode;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  late final TextEditingController _controller = TextEditingController(text: widget.value);
  FocusNode? _internalFocusNode;

  FocusNode get _focusNode => widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  @override
  void didUpdateWidget(SearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // "Limpar busca" muda o valor de fora; o campo acompanha.
    if (widget.value != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _internalFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        ExcludeSemantics(child: Text(widget.label, style: AppTextStyles.small.withColor(AppColors.subtitle))),
        _FieldFocusRing(
          focusNode: _focusNode,
          child: Semantics(
            label: widget.label,
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              onChanged: widget.onChanged,
              autocorrect: false,
              enableSuggestions: false,
              style: AppTextStyles.medium,
              cursorColor: AppColors.primaryFocus,
              decoration: _inputDecoration(
                placeholder: widget.placeholder,
                hasError: false,
                prefixIcon: const Icon(LucideIcons.search, size: 20, color: AppColors.placeholder),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class SelectOption<T> {
  const SelectOption(this.value, this.label);

  final T value;
  final String label;
}

/// Seletor com rótulo visível. Abre com Enter ou clique, e as setas escolhem a opção.
class SelectField<T> extends StatefulWidget {
  const SelectField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.focusNode,
  });

  final String label;
  final T value;
  final List<SelectOption<T>> options;
  final ValueChanged<T> onChanged;
  final FocusNode? focusNode;

  @override
  State<SelectField<T>> createState() => _SelectFieldState<T>();
}

class _SelectFieldState<T> extends State<SelectField<T>> {
  FocusNode? _internalFocusNode;

  FocusNode get _focusNode => widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  @override
  void dispose() {
    _internalFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        ExcludeSemantics(child: Text(widget.label, style: AppTextStyles.small.withColor(AppColors.subtitle))),
        _FieldFocusRing(
          focusNode: _focusNode,
          child: Semantics(
            label: widget.label,
            child: Container(
              constraints: const BoxConstraints(minHeight: AppSizes.minTarget),
              padding: const EdgeInsets.only(left: 12, right: 8),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: AppRadii.mediumAll,
                border: Border.all(color: AppColors.borderInput),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<T>(
                  value: widget.value,
                  focusNode: _focusNode,
                  isExpanded: true,
                  isDense: true,
                  focusColor: Colors.transparent,
                  dropdownColor: AppColors.card,
                  borderRadius: AppRadii.mediumAll,
                  icon: const Icon(LucideIcons.chevronDown, size: 20, color: AppColors.subtitle),
                  style: AppTextStyles.medium,
                  // 9 + 24 + 9 + 2 de borda = 44 px, a mesma altura dos campos de texto.
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  items: [
                    for (final option in widget.options)
                      DropdownMenuItem<T>(
                        value: option.value,
                        child: Text(option.label, style: AppTextStyles.medium),
                      ),
                  ],
                  onChanged: (selectedValue) {
                    if (selectedValue != null) {
                      widget.onChanged(selectedValue);
                    }
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Caixa de seleção com o rótulo clicável, na cor principal quando marcada.
class CheckboxField extends StatelessWidget {
  const CheckboxField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.trailing,
    this.focusNode,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  /// Texto à direita, como a quantidade de jogos de um gênero.
  final Widget? trailing;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        checked: value,
        child: Pressable(
          onPressed: () => onChanged(!value),
          focusNode: focusNode,
          borderRadius: AppRadii.smallAll,
          builder: (context, state) {
            return ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSizes.minTarget),
              child: Row(
                spacing: 12,
                children: [
                  CheckboxMark(isChecked: value),
                  Expanded(child: Text(label, style: AppTextStyles.medium)),
                  ?trailing,
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// O quadradinho da caixa de seleção.
class CheckboxMark extends StatelessWidget {
  const CheckboxMark({super.key, required this.isChecked});

  final bool isChecked;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 100),
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: isChecked ? AppColors.primary : AppColors.background,
        borderRadius: AppRadii.smallAll,
        border: Border.all(color: isChecked ? AppColors.primary : AppColors.borderInput),
      ),
      child: isChecked ? const Icon(LucideIcons.check, size: 14, color: AppColors.title) : null,
    );
  }
}

/// O círculo do botão de opção (rádio).
class RadioMark extends StatelessWidget {
  const RadioMark({super.key, required this.isSelected});

  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 100),
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.background,
        border: Border.all(color: isSelected ? AppColors.primary : AppColors.borderInput, width: isSelected ? 2 : 1),
      ),
      child: isSelected
          ? Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
            )
          : null,
    );
  }
}

/// Campos agrupados por assunto, com um título, como um fieldset com legend.
class FieldGroup extends StatelessWidget {
  const FieldGroup({super.key, required this.legend, required this.children});

  final String legend;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.only(bottom: 8),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Semantics(
            header: true,
            child: Text(
              legend.toUpperCase(),
              style: AppTextStyles.small.emphasized.trackingWide.withColor(AppColors.subtitle),
            ),
          ),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 16, children: children),
      ],
    );
  }
}
