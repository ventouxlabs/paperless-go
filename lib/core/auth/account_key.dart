import 'dart:convert';

import 'package:pointycastle/export.dart' show SHA256Digest;

/// Names one account on one server, for local data that must not cross over.
///
/// A digest, so that it can sit in the unencrypted database. It is known
/// offline and is the same after signing out and in again; a regenerated API
/// token counts as a new account.
String accountKey(String serverUrl, String token) => SHA256Digest()
    .process(utf8.encode('$serverUrl\n$token'))
    .map((b) => b.toRadixString(16).padLeft(2, '0'))
    .join();
