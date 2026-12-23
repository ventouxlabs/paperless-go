import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Files that legitimately use literal `Colors.*` — the image editor, the
/// forced-dark PDF viewer, and tag-contrast computation — exempt from the
/// destructive-color guard.
const _colorAllowlist = {
  'annotate_screen.dart',
  'crop_screen.dart',
  'crop_overlay.dart',
  'document_preview_screen.dart',
  'tag_chip.dart',
};

/// Files allowed to parse JSON by hand instead of with json_serializable.
const _handWrittenFromJsonAllowlist = {
  // The share plugin's channel payload, not an API model; missing keys become
  // empty strings so that one bad file cannot throw inside a channel callback.
  'lib/features/upload/share_intent_handler.dart',
  // Maps the loosely shaped /api/statistics/ reply, defaulting whatever a
  // server version leaves out.
  'lib/features/dashboard/dashboard_statistics.dart',
  // AI replies vary by server: ids are filtered by runtime type and
  // unparseable dates are dropped rather than failing the whole reply.
  'lib/core/models/ai_suggestions.dart',
  // Profiles persisted on the device by earlier releases; every missing field
  // falls back instead of signing the user out.
  'lib/core/auth/server_profiles.dart',
};

/// A type annotation, with up to one level of nested type arguments.
const _type = r'[\w.]+(?:<(?:[^<>()]|<[^<>()]*>)*>)?\??';

/// A `fromJson` factory, static method or named constructor. Group 1 is set
/// only when the body just delegates to the generated `_$TypeFromJson`.
final _fromJson = RegExp(
  '(?:'
  // factory and static declarations; the parameter list may hold one level of
  // parentheses (generic factories).
  r'(?:\bfactory\s+[\w<>]+\.fromJson|\bstatic\s+'
  '$_type'
  r'\s+fromJson)\s*'
  r'\((?:[^()]|\([^()]*\))*\)\s*(=>\s*_\$\w+FromJson\s*\()?'
  // A named constructor, `A.fromJson(...)`. A call site has the same head, so
  // it must also look like a declaration: a typed first parameter, ...
  r'|(?<![\w.])_?[A-Z]\w*\.fromJson\s*\(\s*(?:'
  r'[{\[]?\s*(?:(?:required|final|covariant)\s+)*'
  r'(?!await\b|const\b|new\b)'
  '$_type'
  r'\s+\w+\s*[,=)}\]]'
  // ... or an untyped one followed by a body or an initializer list.
  r'|\w+\s*\)\s*(?:\{|:\s*(?:(?:this\.)?\w+\s*=(?!=)'
  r'|(?:this|super|assert)\b[.\w]*\s*\()))'
  ')',
);

bool _parsesByHand(String source) =>
    _fromJson.allMatches(source).any((m) => m.group(1) == null);

/// `StateNotifier` classes and their providers; `@riverpod` is the house style.
final _stateNotifier = RegExp(r'\bStateNotifier(Provider)?\b');

Iterable<File> _dartFiles(String dir) sync* {
  for (final e in Directory(dir).listSync(recursive: true)) {
    if (e is File &&
        e.path.endsWith('.dart') &&
        !e.path.endsWith('.g.dart') &&
        !e.path.endsWith('.freezed.dart')) {
      yield e;
    }
  }
}

void main() {
  group('style guard', () {
    test('no hardcoded Colors.red outside the editor allowlist', () {
      // \b avoids false-positives on the distinct color Colors.redAccent while
      // still catching Colors.red, Colors.red.shade300, Colors.red,
      final colorRe = RegExp(r'Colors\.red\b');
      final offenders = <String>[];
      for (final f in _dartFiles('lib')) {
        if (_colorAllowlist.contains(f.uri.pathSegments.last)) continue;
        final lines = f.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          if (colorRe.hasMatch(lines[i])) {
            offenders.add('${f.path}:${i + 1}');
          }
        }
      }
      expect(
        offenders,
        isEmpty,
        reason: 'Use Theme.of(context).colorScheme.error for destructive UI '
            'instead of Colors.red. Offenders:\n${offenders.join('\n')}',
      );
    });

    test('errors are not stored raw (no errorMessage: <x>.toString())', () {
      // Guards the `.toString()` leak form specifically (the Phase 1 vector).
      // Other forms (e.g. errorMessage: 'failed: $e') are not matched here.
      final offenders = <String>[];
      final re = RegExp(r'errorMessage:\s*\w+\.toString\(\)');
      for (final f in _dartFiles('lib')) {
        final lines = f.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          if (re.hasMatch(lines[i])) offenders.add('${f.path}:${i + 1}');
        }
      }
      expect(
        offenders,
        isEmpty,
        reason: 'Sanitize with friendlyApiMessage(e) before storing in '
            'errorMessage. Offenders:\n${offenders.join('\n')}',
      );
    });

    test('screens keep their body clear of the system navigation bar', () {
      // Android draws the app behind the bar, and an explicit list padding
      // drops the inset a scroll view would add. One SafeArea per file is
      // enough here; system_navigation_inset_test.dart checks the layout.
      const centred = {'lib/features/login/lock_screen.dart'};
      final safeBody = RegExp(r'body:\s*(const )?SafeArea\(');
      final offenders = [
        for (final f in _dartFiles('lib/features'))
          if (f.path.endsWith('_screen.dart') && !centred.contains(f.path))
            if (!safeBody.hasMatch(f.readAsStringSync())) f.path,
      ];
      expect(
        offenders,
        isEmpty,
        reason: 'Wrap the Scaffold body in SafeArea(top: false). '
            'Offenders:\n${offenders.join('\n')}',
      );
    });

    test('no StateNotifier or StateNotifierProvider', () {
      final offenders = <String>[];
      for (final f in _dartFiles('lib')) {
        final lines = f.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          if (_stateNotifier.hasMatch(lines[i])) {
            offenders.add('${f.path}:${i + 1}');
          }
        }
      }
      expect(
        offenders,
        isEmpty,
        reason: 'Use an @riverpod Notifier (or Notifier / AsyncNotifier). '
            'Offenders:\n${offenders.join('\n')}',
      );
    });

    test('fromJson is generated, outside the allowlist', () {
      final handWritten = {
        for (final f in _dartFiles('lib'))
          if (_parsesByHand(f.readAsStringSync())) f.path,
      };
      expect(
        handWritten.difference(_handWrittenFromJsonAllowlist),
        isEmpty,
        reason: 'Use @freezed / @JsonSerializable and delegate to the '
            'generated _\$TypeFromJson.',
      );
      expect(
        _handWrittenFromJsonAllowlist.difference(handWritten),
        isEmpty,
        reason: 'These no longer parse by hand; drop them from the allowlist.',
      );
    });

    test('the fromJson rule tells hand-written parsing from delegation', () {
      expect(
        _parsesByHand(
          'factory A.fromJson(Map<String, dynamic> json) =>\n'
          '    _\$AFromJson(json);',
        ),
        isFalse,
      );
      expect(
        _parsesByHand(
          'factory A.fromJson(Map<String, dynamic> j, T Function(Object?) t) '
          '=> _\$AFromJson(j, t);',
        ),
        isFalse,
      );
      for (final source in [
        "factory A.fromJson(Map<String, dynamic> json) => A(json['id']);",
        'factory A.fromJson(Map<String, dynamic> json) {\n return A(1);\n}',
        'static A fromJson(Map<String, dynamic> json) => A(1);',
        'static Map<String, A> fromJson(Map<String, dynamic> json) => {};',
        "A.fromJson(Map<String, dynamic> json) : a = json['a'] as int;",
        "const A.fromJson(Map<String, dynamic> json)\n    : a = json['a'];",
        "A.fromJson(Map<String, dynamic> json) {\n a = json['a'];\n}",
        'A.fromJson(\n  Map<String, Object?> json,\n) : this(json);',
        'A.fromJson({required Map<String, dynamic> json}) : this(json);',
        "A.fromJson(json) : a = json['a'];",
      ]) {
        expect(_parsesByHand(source), isTrue, reason: source);
      }
    });

    test('the fromJson rule ignores calls to fromJson', () {
      for (final source in [
        'final a = A.fromJson(json);',
        'return A.fromJson(response.data as Map<String, dynamic>);',
        '.map((e) => A.fromJson(e as Map<String, dynamic>))',
        'row.id: A.fromJson(\n  jsonDecode(row.data) as Map<String, dynamic>,\n),',
        'A.fromJson(await fetch()),',
        'A.fromJson(await body),',
        'ok ? A.fromJson(json) : null',
        'if (A.fromJson(json) case final a) {}',
      ]) {
        expect(_parsesByHand(source), isFalse, reason: source);
      }
    });
  });
}
