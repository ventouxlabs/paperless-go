// scripts/pdfium.sh must refuse any PDFium it does not know, and the workflows
// must run it around every Android build.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory root;
  late Directory bin;

  setUp(() {
    root = Directory.systemTemp.createTempSync('pdfium_script_');
    addTearDown(() => root.deleteSync(recursive: true));
    bin = Directory('${root.path}/bin')..createSync();
    Directory('${root.path}/scripts').createSync();
    File('scripts/pdfium.sh').copySync('${root.path}/scripts/pdfium.sh');
    File('pubspec.lock').copySync('${root.path}/pubspec.lock');
  });

  /// Puts a stand-in for [command] before the real one.
  void fake(String command, String script) {
    final file = File('${bin.path}/$command')
      ..writeAsStringSync('#!/bin/bash\n$script\n');
    Process.runSync('chmod', ['+x', file.path]);
  }

  ProcessResult run(List<String> args) => Process.runSync(
    'bash',
    ['${root.path}/scripts/pdfium.sh', ...args],
    environment: {'PATH': '${bin.path}:${Platform.environment['PATH']}'},
  );

  File placed(String target) => File(
    '${root.path}/.dart_tool/hooks_runner/shared/pdfium_dart/build/'
    'chromium_7811/$target/libpdfium.so',
  );

  test('fetch refuses a download with another checksum', () {
    fake('curl', r'''
while [[ $1 != --output ]]; do shift; done
echo tampered >"$2"''');
    final result = run(['fetch', 'android-arm64']);
    expect(result.exitCode, isNot(0));
    expect(result.stderr, contains('checksum mismatch'));
    expect(placed('android-arm64').existsSync(), isFalse);
  });

  test('fetch does not accept a changed library that is already there', () {
    placed('android-arm64')
      ..createSync(recursive: true)
      ..writeAsStringSync('tampered');
    fake('curl', 'exit 22');
    expect(run(['fetch', 'android-arm64']).exitCode, isNot(0));
  });

  test('fetch and verify stop when pdfium_dart is not the pinned version', () {
    final lock = File('${root.path}/pubspec.lock');
    final changed = lock.readAsStringSync().replaceFirstMapped(
      RegExp(r'(  pdfium_dart:\n(?:    .*\n)*?    version: )"[^"]*"'),
      (match) => '${match[1]}"9.9.9"',
    );
    expect(changed, contains('9.9.9'));
    lock.writeAsStringSync(changed);
    fake('curl', 'echo "must not download" >&2; exit 22');
    for (final args in [
      ['fetch', 'android-arm64'],
      ['verify', 'app.apk'],
    ]) {
      final result = run(args);
      expect(result.exitCode, isNot(0));
      expect(result.stderr, contains("pdfium_dart '9.9.9'"));
    }
  });

  test('verify refuses an unknown, foreign or missing library', () {
    for (final (entry, message) in [
      ('lib/arm64-v8a/libpdfium.so', 'checksum mismatch'),
      ('lib/x86/libpdfium.so', 'Unexpected PDFium architecture'),
      ('lib/arm64-v8a/libflutter.so', 'No libpdfium.so'),
    ]) {
      fake('unzip', '[[ \$1 == -Z1 ]] && echo $entry || echo tampered');
      final result = run(['verify', 'app.apk']);
      expect(result.exitCode, isNot(0), reason: entry);
      expect(result.stderr, contains(message));
    }
  });

  test('the workflows fetch before building and verify what they built', () {
    for (final name in ['ci.yml', 'release.yml']) {
      final jobs = File('.github/workflows/$name')
          .readAsStringSync()
          .split(RegExp(r'\n(?=  [\w-]+:\n)'));
      final building = jobs.where(
        (job) => job.contains(RegExp(r'run: flutter (build|test)')),
      );
      expect(building, isNotEmpty);
      for (final job in building) {
        final fetch = job.indexOf('scripts/pdfium.sh fetch');
        final builds = RegExp(r'flutter (?:build|test)').allMatches(job);
        expect(fetch, isNonNegative, reason: name);
        expect(fetch, lessThan(builds.first.start), reason: name);
        final verify = job.lastIndexOf('scripts/pdfium.sh verify');
        expect(
          verify,
          greaterThan(job.lastIndexOf('flutter build')),
          reason: name,
        );
      }
    }
    // Before anything is published.
    final release = File('.github/workflows/release.yml').readAsStringSync();
    expect(
      release.indexOf('scripts/pdfium.sh verify'),
      lessThan(release.indexOf('softprops/action-gh-release')),
    );
    expect(release, contains('app-release.aab'));
  });
}
