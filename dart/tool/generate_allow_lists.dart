// Writes lib/src/allow_lists.g.dart from data/allow-lists.json (the lists the
// JS renderer reads directly). A git dependency is used as it is, without a
// build step, so the generated file is committed.
//
// Run from dart/: `dart run tool/generate_allow_lists.dart`.
// test/allow_lists_test.dart fails when the two are out of sync.
import 'dart:convert';
import 'dart:io';

const String _source = '../data/allow-lists.json';
const String _output = 'lib/src/allow_lists.g.dart';

void main() {
  final Map<String, dynamic> lists =
      jsonDecode(File(_source).readAsStringSync()) as Map<String, dynamic>;

  String strings(Object? list) =>
      '<String>[${(list as List).map(_quote).join(', ')}]';

  final Map<String, dynamic> styles =
      lists['imageStyleProperties'] as Map<String, dynamic>;

  final StringBuffer out = StringBuffer()
    ..writeln('// GENERATED from data/allow-lists.json, do not edit.')
    ..writeln('// Run `dart run tool/generate_allow_lists.dart` from dart/.')
    ..writeln()
    ..writeln('/// The schemes of a link href.')
    ..writeln(
        'const List<String> linkSchemes = ${strings(lists['linkSchemes'])};')
    ..writeln()
    ..writeln('/// The schemes of an image src.')
    ..writeln(
      'const List<String> imageSchemes = ${strings(lists['imageSchemes'])};',
    )
    ..writeln()
    ..writeln('/// The hosts of a YouTube video url.')
    ..writeln(
      'const List<String> youtubeHosts = ${strings(lists['youtubeHosts'])};',
    )
    ..writeln()
    ..writeln(
      '/// The properties of a resize image style: `"dimensions"`, or the',
    )
    ..writeln('/// allowed keywords.')
    ..writeln('const Map<String, Object> imageStyleProperties = {');
  styles.forEach((property, rule) {
    out.writeln(
      '  ${_quote(property)}: ${rule is List ? strings(rule) : _quote(rule)},',
    );
  });
  out.writeln('};');

  File(_output).writeAsStringSync(out.toString());
  final ProcessResult format = Process.runSync('dart', ['format', _output]);
  if (format.exitCode != 0) {
    stderr.write(format.stderr);
    exit(format.exitCode);
  }
  stdout.writeln('wrote $_output');
}

// a dart string literal: json strings may hold quotes, `$` or backslashes
String _quote(Object? value) =>
    "'${(value as String).replaceAll(r'\', r'\\').replaceAll("'", r"\'").replaceAll(r'$', r'\$')}'";
