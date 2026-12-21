import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/server_profiles.dart';
import '../../core/settings/public_share_url.dart';
import '../../l10n/l10n.dart';

class PublicShareUrlTile extends ConsumerWidget {
  const PublicShareUrlTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profiles = ref.watch(serverProfilesNotifierProvider);
    return ListTile(
      leading: const Icon(Icons.link),
      title: Text(context.l10n.settingsShareUrlTitle),
      subtitle: Text(
        profiles.loadFailed
            ? context.l10n.settingsShareUrlLoadFailed
            : !profiles.loaded
            ? context.l10n.settingsShareUrlLoading
            : profiles.publicShareUrl ?? context.l10n.settingsShareUrlDefault,
      ),
      onTap: profiles.loaded ? () => _edit(context, ref, profiles) : null,
    );
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    ServerProfilesState profiles,
  ) async {
    final form = GlobalKey<FormState>();
    var input = profiles.publicShareUrl ?? '';
    final save = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(dialog.l10n.settingsShareUrlTitle),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(dialog.l10n.settingsShareUrlHint),
                TextFormField(
                  initialValue: input,
                  decoration: InputDecoration(
                    labelText: dialog.l10n.settingsShareUrlLabel,
                    hintText: 'https://example.org/paperless',
                  ),
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  onChanged: (value) => input = value,
                  validator: (value) {
                    try {
                      normalizePublicShareUrl(value ?? '');
                      return null;
                    } on FormatException {
                      return dialog.l10n.settingsShareUrlInvalid;
                    }
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(dialog.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(dialog, true);
            },
            child: Text(dialog.l10n.commonSave),
          ),
        ],
      ),
    );
    if (!context.mounted || save != true) return;
    try {
      await ref
          .read(serverProfilesNotifierProvider.notifier)
          .setPublicShareUrl(input, profiles);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.settingsShareUrlSaveFailed)),
      );
    }
  }
}
