// Writes the Dart copies of data/*.json (the JS package reads them directly):
// lib/src/allow_lists.g.dart and lib/src/content_types.g.dart. A git
// dependency is used as it is, without a build step, so they are committed.
//
// Run from dart/: `dart run tool/generate_data.dart`.
// test/generated_test.dart fails when they are out of sync.
import 'dart:convert';
import 'dart:io';

/// data file → generated file, and the doc comment of each of its keys
/// (`\n` between its lines).
const Map<String, (String, Map<String, String>)> _files = {
  '../data/allow-lists.json': (
    'lib/src/allow_lists.g.dart',
    {
      'linkSchemes': 'The schemes of a link href.',
      'imageSchemes': 'The schemes of an image src.',
      'youtubeHosts': 'The hosts of a YouTube video url.',
      'imageStyleProperties':
          'The properties of a resize image style: `"dimensions"`, or the\n'
              'allowed keywords.',
    },
  ),
  '../data/content-types.json': (
    'lib/src/content_types.g.dart',
    {
      'nodeTypes': 'The node types a renderer handles.',
      'markTypes': 'The mark types a renderer handles.',
      'emptyNodeTypes': 'The node types that are empty without children:\n'
          'containers, line break, the pending upload placeholder.',
    },
  ),
};

void main() {
  for (final MapEntry(key: source, value: (output, docs)) in _files.entries) {
    final Map<String, dynamic> data =
        jsonDecode(File(source).readAsStringSync()) as Map<String, dynamic>;

    final List<String> missing =
        data.keys.where((key) => !docs.containsKey(key)).toList();
    if (missing.isNotEmpty) {
      stderr.writeln('$source: no doc comment for $missing in $_self');
      exit(1);
    }

    final StringBuffer out = StringBuffer()
      ..writeln('// GENERATED from ${source.substring(3)}, do not edit.')
      ..writeln('// Run `dart run tool/generate_data.dart` from dart/.');
    data.forEach((key, value) {
      out
        ..writeln()
        ..writeln(docs[key]!.split('\n').map((line) => '/// $line').join('\n'))
        ..writeln('const ${_type(value)} $key = ${_literal(value)};');
    });

    File(output).writeAsStringSync(out.toString());
    final ProcessResult format = Process.runSync('dart', ['format', output]);
    if (format.exitCode != 0) {
      stderr.write(format.stderr);
      exit(format.exitCode);
    }
    stdout.writeln('wrote $output');
  }
}

const String _self = 'tool/generate_data.dart';

// the data holds lists of strings, and maps of string → string or list
String _type(Object? value) => switch (value) {
      List() => 'List<String>',
      Map() => 'Map<String, Object>',
      _ => throw FormatException('unsupported value: $value'),
    };

String _literal(Object? value) => switch (value) {
      String() => _quote(value),
      List() => '<String>[${value.map(_quote).join(', ')}]',
      Map() => '{${value.entries.map(
            (e) => '${_quote(e.key)}: ${_literal(e.value)}',
          ).join(', ')},}',
      _ => throw FormatException('unsupported value: $value'),
    };

// a dart string literal: json strings may hold quotes, `$` or backslashes
String _quote(Object? value) =>
    "'${(value as String).replaceAll(r'\', r'\\').replaceAll("'", r"\'").replaceAll(r'$', r'\$')}'";
