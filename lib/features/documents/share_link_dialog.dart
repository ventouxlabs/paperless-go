import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/design_tokens.dart';
import '../../core/models/share_link_options.dart';
import '../../l10n/l10n.dart';

part 'share_link_dialog.g.dart';

/// The current time for share link expiry, so that tests can fix it.
@riverpod
DateTime Function() shareLinkClock(Ref ref) => DateTime.now;

/// Converts an instant to the device's local time, so that tests can stand in
/// another time zone: the process's own zone is often UTC, where converting
/// changes nothing.
@riverpod
DateTime Function(DateTime) shareLinkLocalTime(Ref ref) =>
    (instant) => instant.toLocal();

typedef ShareLinkChoice = ({
  ShareLinkExpiry expiry,
  ShareLinkFileVersion fileVersion,
});

/// Asks how long a new share link lasts and which file it serves. Returns null
/// if cancelled.
///
/// Without [hasArchiveVersion] only the original can be chosen: the server
/// would serve it for an "archive" link too.
Future<ShareLinkChoice?> showShareLinkDialog(
  BuildContext context, {
  required bool hasArchiveVersion,
}) => showDialog<ShareLinkChoice>(
  context: context,
  builder: (_) => _ShareLinkDialog(hasArchiveVersion: hasArchiveVersion),
);

/// What a share link's `expiration` says, as a local date of the device.
({String label, bool expired}) describeShareLinkExpiry(
  AppLocalizations l10n,
  String? expiration,
  DateTime now, {
  required DateTime Function(DateTime) toLocal,
}) {
  if (expiration == null) {
    return (label: l10n.detailNoExpiration, expired: false);
  }
  final parsed = DateTime.tryParse(expiration);
  if (parsed == null) {
    return (label: l10n.detailExpiryUnknown, expired: false);
  }
  final date = DateFormat.yMMMd(l10n.localeName).format(toLocal(parsed));
  return parsed.isBefore(now)
      ? (label: l10n.detailExpiredOn(date), expired: true)
      : (label: l10n.detailExpires(date), expired: false);
}

class _ShareLinkDialog extends StatefulWidget {
  const _ShareLinkDialog({required this.hasArchiveVersion});

  final bool hasArchiveVersion;

  @override
  State<_ShareLinkDialog> createState() => _ShareLinkDialogState();
}

class _ShareLinkDialogState extends State<_ShareLinkDialog> {
  ShareLinkExpiry _expiry = ShareLinkExpiry.sevenDays;
  late ShareLinkFileVersion _fileVersion = widget.hasArchiveVersion
      ? ShareLinkFileVersion.archive
      : ShareLinkFileVersion.original;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.detailAddLink),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<ShareLinkExpiry>(
            initialValue: _expiry,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.detailLinkExpiry),
            items: [
              for (final expiry in ShareLinkExpiry.values)
                DropdownMenuItem(
                  value: expiry,
                  child: Text(switch (expiry.days) {
                    final int days => l10n.detailLinkDays(days),
                    null => l10n.detailLinkNever,
                  }),
                ),
            ],
            onChanged: (value) => _expiry = value ?? _expiry,
          ),
          const SizedBox(height: Spacing.lg),
          DropdownButtonFormField<ShareLinkFileVersion>(
            initialValue: _fileVersion,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.detailLinkFileVersion,
              helperText: widget.hasArchiveVersion
                  ? null
                  : l10n.detailLinkNoArchive,
              helperMaxLines: 4,
            ),
            items: [
              for (final version in ShareLinkFileVersion.values)
                if (widget.hasArchiveVersion ||
                    version == ShareLinkFileVersion.original)
                  DropdownMenuItem(
                    value: version,
                    child: Text(switch (version) {
                      ShareLinkFileVersion.archive => l10n.detailLinkArchive,
                      ShareLinkFileVersion.original => l10n.detailLinkOriginal,
                    }),
                  ),
            ],
            onChanged: (value) => _fileVersion = value ?? _fileVersion,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop<ShareLinkChoice>(context, (
            expiry: _expiry,
            fileVersion: _fileVersion,
          )),
          child: Text(l10n.commonCreate),
        ),
      ],
    );
  }
}
