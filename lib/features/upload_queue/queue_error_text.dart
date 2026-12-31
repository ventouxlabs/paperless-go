/// Turns a stored `pending_uploads.lastError` into something worth showing.
///
/// The queue stores `e.toString()`, so the raw value is a `DioException` dump
/// (with the full request URL) or a bare `SocketException`. `friendlyApiMessage`
/// cannot help here — it keys off the live exception object, and by the time a
/// row reaches this screen the exception is long gone and only its string
/// survives.
///
/// The stored patterns stay in English. Only their summaries are localized.
library;

import '../../l10n/app_localizations.dart';

/// A one-line summary of [rawError], suitable for a queue row.
///
/// Returns null when there is nothing useful to say, so callers can omit the
/// line entirely rather than render "An unexpected error occurred." under every
/// row that is simply still waiting.
String? queueErrorSummary(AppLocalizations l10n, String? rawError) {
  if (rawError == null) return null;
  final raw = rawError.trim();
  if (raw.isEmpty) return null;

  // Ordered most-specific first: a DioException wrapping a SocketException
  // matches several of these, and "could not reach the server" is the more
  // useful of the two readings. The two retention messages also need this
  // ordering — 'has been deleted from this device' must be checked before the
  // generic 'Gave up after' match would otherwise never fire.
  final patterns = <String, String>{
    // First: the rest is the server's own text, which may hold any number.
    'Processing failed: ': l10n.uploadProcessFailed,
    'has been deleted from this device': l10n.queueErrorReleased,
    'Gave up after': l10n.queueErrorAbandoned,
    'no longer available': l10n.queueErrorMissing,
    'unreadable': l10n.queueErrorTags,
    'SocketException': l10n.queueErrorUnreachable,
    'Failed host lookup': l10n.queueErrorLookup,
    'connectionTimeout': l10n.queueErrorTimeout,
    'receiveTimeout': l10n.queueErrorTimeout,
    'sendTimeout': l10n.queueErrorSend,
    'connectionError': l10n.queueErrorUnreachable,
    'NotAuthenticatedException': l10n.queueErrorSignedOut,
    '401': l10n.queueErrorUnauthorized,
    '403': l10n.queueErrorForbidden,
    '413': l10n.queueErrorTooLarge,
    '500': l10n.queueErrorServer,
  };

  for (final entry in patterns.entries) {
    if (raw.contains(entry.key)) return entry.value;
  }
  return l10n.queueErrorGeneric;
}

/// Messages this app wrote itself, in plain language, into `lastError`.
///
/// These need no "Details" expander: the stored string IS the explanation, so
/// showing it under a summary of itself just says the same thing twice in
/// slightly different words — which is exactly how it read on a real device.
const _ownMessages = [
  'Gave up after',
  'has been deleted from this device',
  'The queued file is no longer available',
  'The queued tags for this document are unreadable',
];

/// The raw error, or null when there is nothing a summary has not already said.
///
/// Only a stringified exception earns the expander. That is the case where the
/// detail genuinely helps — a self-hoster wants to see `Failed host lookup` and
/// their own server address; nobody needs to expand a row to re-read a sentence
/// this app composed.
String? queueErrorDetail(String? rawError) {
  final raw = rawError?.trim();
  if (raw == null || raw.isEmpty) return null;
  if (_ownMessages.any(raw.contains)) return null;
  return raw;
}
