/// Empty input restores the login URL. An invalid stored override must never
/// silently expose a private login path in a copied link.
String? normalizePublicShareUrl(String input) {
  final value = input.trim();
  if (value.isEmpty) return null;
  final uri = Uri.tryParse(value);
  if (uri == null ||
      !{'http', 'https'}.contains(uri.scheme) ||
      uri.host.isEmpty ||
      uri.host.contains('%') ||
      uri.port < 1 ||
      uri.port > 65535 ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      RegExp(r'[\s\\]').hasMatch(value)) {
    throw const FormatException(
      'Enter an HTTP or HTTPS URL without credentials, query or fragment.',
    );
  }
  return uri.toString().replaceFirst(RegExp(r'/+$'), '');
}

String buildShareLink({
  required String loginUrl,
  required String? publicUrl,
  required String slug,
}) {
  final base =
      normalizePublicShareUrl(publicUrl ?? '') ??
      loginUrl.replaceFirst(RegExp(r'/+$'), '');
  return '$base/share/${Uri.encodeComponent(slug)}';
}
