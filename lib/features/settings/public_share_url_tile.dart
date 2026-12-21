import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/server_profiles.dart';
import '../../core/settings/public_share_url.dart';

class PublicShareUrlTile extends ConsumerWidget {
  const PublicShareUrlTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profiles = ref.watch(serverProfilesNotifierProvider);
    return ListTile(
      leading: const Icon(Icons.link),
      title: const Text('Public URL for share links'),
      subtitle: Text(
        profiles.loadFailed
            ? 'Could not read share settings'
            : !profiles.loaded
            ? 'Loading…'
            : profiles.publicShareUrl ?? 'Use server URL',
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
        title: const Text('Public URL for share links'),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Use a trusted public address for this server. Only shared '
                  'links use it. Leave blank to use the login URL.',
                ),
                TextFormField(
                  initialValue: input,
                  decoration: const InputDecoration(
                    labelText: 'Public URL',
                    hintText: 'https://example.org/paperless',
                  ),
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  onChanged: (value) => input = value,
                  validator: (value) {
                    try {
                      normalizePublicShareUrl(value ?? '');
                      return null;
                    } on FormatException catch (e) {
                      return e.message;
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
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(dialog, true);
            },
            child: const Text('Save'),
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
        const SnackBar(content: Text('Could not save public URL')),
      );
    }
  }
}
