import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_go/core/api/dio_client.dart';
import 'package:paperless_go/core/api/paperless_api.dart';

/// The throwaway server that scripts/server-tests.sh starts.
final liveUrl = Platform.environment['PAPERLESS_TEST_URL'] ?? '';
final _container = Platform.environment['PAPERLESS_TEST_CONTAINER'] ?? '';

/// The `skip` of every group that needs the server.
final Object liveSkip = liveUrl.isNotEmpty && _container.isNotEmpty
    ? false
    : 'Requires the throwaway server of scripts/server-tests.sh.';

/// What a user needs to read and share a document, but not to change it.
const viewOnly = [
  'view_document',
  'view_sharelink',
  'add_sharelink',
  'delete_sharelink',
  'view_uisettings',
];

/// Runs [code] in the server's Django shell and returns its last output line.
Future<String> django(String code) async {
  final result = await Process.run('docker', [
    'exec', '-w', '/usr/src/paperless/src', _container, //
    'python3', 'manage.py', 'shell', '-c', code,
  ]);
  if (result.exitCode != 0) fail('${result.stdout}${result.stderr}');
  return (result.stdout as String).trim().split('\n').last;
}

/// Creates a user and returns the password. Without [permissions] the user
/// may do everything with documents and their metadata.
Future<String> createUser(String name, {List<String>? permissions}) async {
  final random = Random.secure();
  final password = base64Url.encode([
    for (var i = 0; i < 18; i++) random.nextInt(256),
  ]);
  await django('''
from django.contrib.auth.models import Permission, User
user = User.objects.create_user("$name", password="$password")
wanted = Permission.objects.filter(content_type__app_label="documents")
names = ${jsonEncode(permissions ?? <String>[])}
if names:
    wanted = wanted.filter(codename__in=names)
user.user_permissions.set(wanted)
''');
  return password;
}

/// Creates an API token for the user [name] and returns it.
Future<String> createToken(String name) => django('''
from django.contrib.auth.models import User
from rest_framework.authtoken.models import Token
print(Token.objects.get_or_create(user=User.objects.get(username="$name"))[0].key)
''');

/// Paperless-ngx tokens do not expire by themselves; an administrator or the
/// user removes them.
Future<void> revokeToken(String name) => django('''
from rest_framework.authtoken.models import Token
Token.objects.filter(user__username="$name").delete()
''');

/// The app's client, without the log that would print session headers.
Dio liveDio(String token) {
  final dio = DioClient.create(liveUrl, token)
    ..interceptors.removeWhere((interceptor) => interceptor is LogInterceptor);
  addTearDown(() => dio.close(force: true));
  return dio;
}

PaperlessApi liveApi(String token) => PaperlessApi(liveDio(token));

/// Waits until the server has processed the upload [taskId] and returns the
/// new document's id.
Future<int> uploadedDocument(PaperlessApi api, String taskId) async {
  final waited = Stopwatch()..start();
  while (waited.elapsed < const Duration(minutes: 3)) {
    final task = await api.getTaskStatus(taskId);
    switch (task['status']) {
      case 'SUCCESS':
        return int.parse('${task['related_document']}');
      case 'FAILURE':
        fail('The server could not process the upload: ${task['result']}');
    }
    await Future<void>.delayed(const Duration(seconds: 1));
  }
  fail('The upload was not processed in time');
}

/// Writes a text file that the server has not seen before.
Future<File> textFile(String content) async {
  final directory = await Directory.systemTemp.createTemp('server_test');
  addTearDown(() => directory.delete(recursive: true));
  return File('${directory.path}/letter.txt').writeAsString(content);
}
