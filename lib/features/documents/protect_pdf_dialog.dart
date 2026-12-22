import 'package:flutter/material.dart';

import '../../core/design_tokens.dart';
import '../../core/services/pdf_encryption/pdf_password.dart';
import '../../l10n/l10n.dart';

/// Asks for the password of a protected PDF copy. Returns null if cancelled,
/// otherwise a password that `protectPdf` accepts.
Future<String?> showProtectPdfDialog(BuildContext context) =>
    showDialog<String>(
      context: context,
      builder: (_) => const _ProtectPdfDialog(),
    );

class _ProtectPdfDialog extends StatefulWidget {
  const _ProtectPdfDialog();

  @override
  State<_ProtectPdfDialog> createState() => _ProtectPdfDialogState();
}

class _ProtectPdfDialogState extends State<_ProtectPdfDialog> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _validatePassword(String? value) {
    try {
      final bytes = preparePdfPassword(value ?? '');
      bytes.fillRange(0, bytes.length, 0);
      return null;
    } on PdfPasswordException catch (e) {
      return switch (e.problem) {
        PdfPasswordProblem.empty => context.l10n.detailProtectEmpty,
        PdfPasswordProblem.unsupportedCharacter =>
          context.l10n.detailProtectUnsupported,
      };
    }
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.pop(context, _password.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.detailProtectShare),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.detailProtectNotice),
            const SizedBox(height: Spacing.lg),
            TextFormField(
              controller: _password,
              autofocus: true,
              obscureText: _obscure,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: l10n.commonPassword,
                errorMaxLines: 3,
                suffixIcon: IconButton(
                  tooltip: _obscure
                      ? l10n.detailProtectShow
                      : l10n.detailProtectHide,
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: _validatePassword,
            ),
            const SizedBox(height: Spacing.md),
            TextFormField(
              controller: _confirm,
              obscureText: _obscure,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: l10n.detailProtectConfirm,
                errorMaxLines: 3,
              ),
              validator: (value) => value == _password.text
                  ? null
                  : l10n.detailProtectMismatch,
              onFieldSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.commonShare)),
      ],
    );
  }
}
