/// Which file a Paperless-ngx share link serves. The names are the API values
/// of `file_version`.
enum ShareLinkFileVersion { archive, original }

/// How long a new share link lasts. The choices and the default (7 days) are
/// those of the Paperless-ngx web UI.
enum ShareLinkExpiry {
  oneDay(1),
  sevenDays(7),
  thirtyDays(30),
  never(null);

  const ShareLinkExpiry(this.days);

  final int? days;

  /// The expiration of a link created at [now], or null for one that does not
  /// expire. Counts calendar days, so the time of day is kept across a
  /// daylight saving change, as in the web UI.
  DateTime? expirationFrom(DateTime now) {
    final days = this.days;
    if (days == null) return null;
    final local = now.toLocal();
    return DateTime(
      local.year,
      local.month,
      local.day + days,
      local.hour,
      local.minute,
      local.second,
      local.millisecond,
    );
  }
}
