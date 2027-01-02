import 'dart:convert';
import 'dart:io';

import 'package:code_builder/code_builder.dart';
import 'package:dart_style/dart_style.dart';
import 'package:pub_semver/pub_semver.dart';

part 'payload_emitter.dart';

/// Generates standalone immutable Dart payload types from an EigenInteractive
/// game contract. This is tooling code used by `bin/generate_payloads.dart`;
/// game applications do not import it at runtime.
///
/// Per contract version it emits the four payload types (`State`,
/// `Observation`, `Action`, `Config`), a `<Game>V<N>RulesBase` implementing the
/// wire codecs of the Flutter `GameRules`, and a `<Game>V<N>LocalRulesBase`
/// implementing all seven codecs the local kernel needs for offline play. Both
/// bases leave game behavior abstract.
String generatePayloadLibrary(Map<String, dynamic> contract) {
  if (contract['formatVersion'] != 1) {
    throw FormatException(
      'Unsupported game contract formatVersion ${contract['formatVersion']}',
    );
  }
  final game = _typeName(contract['game'] as String);
  final versions = contract['versions'] as Map<String, dynamic>;
  final declarations = <_PayloadDeclaration>[];

  if (contract['preferences'] case final Map<String, dynamic> preferences) {
    final shape = {...preferences};
    final defaults = shape.remove('defaults') as Map<String, dynamic>;
    final context = _GenerationContext(game, declarations, defaults: defaults);
    context
      ..registerRoot('Preferences', shape)
      ..emitRoot('Preferences');
  }
  final orderedVersions = versions.keys.toList()
    ..sort((a, b) => int.parse(a).compareTo(int.parse(b)));
  for (final version in orderedVersions) {
    final prefix = '${game}V$version';
    final versionNode = versions[version] as Map<String, dynamic>;
    final schemas = versionNode['schemas'] as Map<String, dynamic>;
    final context = _GenerationContext(prefix, declarations);

    // `state` is generated alongside the three wire payloads because offline
    // play runs the game's hooks on the device: the local kernel validates a
    // hook's state by round-tripping it through this type, which is the Dart
    // stand-in for the schema the server re-validates against.
    for (final payload in const ['state', 'observation', 'action', 'config']) {
      final schema = schemas[payload];
      if (schema is! Map<String, dynamic>) {
        throw FormatException('Version $version declares no $payload schema');
      }
      context.registerRoot(_pascal(payload), schema);
    }

    context
      ..emitDefinitions()
      ..emitRoot('State')
      ..emitRoot('Observation')
      ..emitRoot('Action')
      ..emitRoot('Config');
    final config = declarations.last;
    declarations.add(
      _PayloadRulesBase(
        prefix,
        emptyConfig: config is _PayloadClass && config.fields.isEmpty,
      ),
    );
    declarations.add(
      _PayloadLocalRulesBase(
        name: '${prefix}LocalRulesBase',
        state: '${prefix}State',
        observation: '${prefix}Observation',
        action: '${prefix}Action',
        config: '${prefix}Config',
      ),
    );
  }
  return const _PayloadEmitter().emit(declarations);
}

/// Copies validated fixture documents embedded in a contract into the layout
/// consumed by `package:eigen_flutter/testing.dart`.
///
/// The entire directory is generated output and is replaced on each run. Keep
/// authored fixtures in the server contract, never in this directory.
void writeContractFixtures(
  Map<String, dynamic> contract,
  Directory outputDirectory,
) {
  // Validate everything before removing the previous output.
  final contents = contractFixtureContents(contract);
  if (outputDirectory.existsSync()) {
    outputDirectory.deleteSync(recursive: true);
  }
  outputDirectory.createSync(recursive: true);
  for (final entry in contents.entries) {
    final file = File('${outputDirectory.path}/${entry.key}');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(entry.value);
  }
}

/// Missing, changed, or unexpected files in the generated fixture directory.
/// An empty result means both the contents and the complete file set match.
List<String> contractFixtureDrift(
  Map<String, dynamic> contract,
  Directory outputDirectory,
) {
  final expected = contractFixtureContents(contract);
  final directory = outputDirectory.absolute;
  final stale = <String>{};
  for (final entry in expected.entries) {
    final file = File('${directory.path}/${entry.key}');
    if (!file.existsSync() || file.readAsStringSync() != entry.value) {
      stale.add(entry.key);
    }
  }
  if (directory.existsSync()) {
    for (final entity in directory.listSync(
      recursive: true,
      followLinks: false,
    )) {
      if (entity is Directory) continue;
      final relative = entity.path
          .substring(directory.path.length + 1)
          .replaceAll(Platform.pathSeparator, '/');
      if (entity is! File || !expected.containsKey(relative)) {
        stale.add(relative);
      }
    }
  }
  return stale.toList()..sort();
}

/// Returns the normalized fixture files embedded in [contract], keyed by their
/// safe POSIX relative paths. Used by both write mode and the CLI drift check.
Map<String, String> contractFixtureContents(Map<String, dynamic> contract) {
  final files = <String, String>{};
  for (final fixture in contract['fixtures'] as List<dynamic>) {
    final item = fixture as Map<String, dynamic>;
    final relativePath = item['path'] as String;
    if (relativePath.startsWith('/') ||
        relativePath.split('/').contains('..')) {
      throw FormatException('Unsafe fixture path: $relativePath');
    }
    files[relativePath] =
        '${const JsonEncoder.withIndent('  ').convert(item['document'])}\n';
  }
  return files;
}

final class _GenerationContext {
  _GenerationContext(this.prefix, this._declarations, {this.defaults});
  final Map<String, dynamic>? defaults;

  final String prefix;
  final List<_PayloadDeclaration> _declarations;
  final Map<String, Map<String, dynamic>> _definitions = {};
  final Map<String, Map<String, dynamic>> _roots = {};
  final Map<String, String> _emittedSchemas = {};

  void registerRoot(String name, Map<String, dynamic> schema) {
    _validateSchemaProfile(schema, path: '$prefix$name');
    _roots[name] = schema;
    final definitions = schema[r'$defs'] as Map<String, dynamic>? ?? const {};
    for (final entry in definitions.entries) {
      final value = entry.value as Map<String, dynamic>;
      final prior = _definitions[entry.key];
      if (prior != null &&
          jsonEncode(_canonical(prior)) != jsonEncode(_canonical(value))) {
        throw FormatException(
          'Schema definition ${entry.key} differs between payloads',
        );
      }
      _definitions[entry.key] = value;
    }
  }

  void emitDefinitions() {
    for (final entry in _definitions.entries) {
      _emitNamed(_definitionName(entry.key), entry.value);
    }
  }

  void emitRoot(String name) {
    final schema = _roots[name]!;
    _emitNamed('$prefix$name', schema);
  }

  String _definitionName(String name) {
    final dartName = _pascal(name);
    return dartName.startsWith(prefix) ? dartName : '$prefix$dartName';
  }

  void _emitNamed(String name, Map<String, dynamic> schema) {
    if (schema[r'$ref'] case final String reference) {
      final definition = reference.split('/').last;
      final target = _definitions[definition];
      if (target == null) {
        throw FormatException('Reference $reference has no local definition');
      }
      _emitNamed(name, target);
      return;
    }
    final signature = jsonEncode(_canonical(schema));
    final prior = _emittedSchemas[name];
    if (prior != null) {
      if (prior != signature) {
        throw FormatException(
          'Schemas that map to Dart type $name have incompatible shapes',
        );
      }
      return;
    }
    _emittedSchemas[name] = signature;
    if (schema['oneOf'] case final List<dynamic> branches) {
      final variants = branches.cast<Map<String, dynamic>>();
      final tag = _discriminator(name, variants);
      final cases = <String, String>{};
      for (final variant in variants) {
        final value = variant['properties'][tag]['const'] as String;
        final subtype = '$name${_pascal(value)}';
        if (_emittedSchemas.containsKey(subtype)) {
          throw FormatException('$name.oneOf: duplicate Dart class $subtype');
        }
        _emittedSchemas[subtype] = jsonEncode(_canonical(variant));
        cases[value] = subtype;
        _declarations.add(
          _emitClass(
            subtype,
            variant,
            tag: (base: name, key: tag, value: value),
          ),
        );
      }
      _declarations.add(_PayloadUnion(name, tag, cases));
      return;
    }
    if (_isStringEnum(schema)) {
      _declarations.add(_emitEnum(name, schema));
      return;
    }
    if (schema['type'] == 'object') {
      _declarations.add(_emitClass(name, schema));
      return;
    }
    throw FormatException(
      'Named schema $name must be an object or string enum',
    );
  }

  _PayloadEnum _emitEnum(String name, Map<String, dynamic> schema) {
    final values = (schema['enum'] as List<dynamic>).cast<String>();
    if (values.isEmpty) {
      throw FormatException('Enum $name must declare at least one value');
    }
    final names = <String>{};
    return _PayloadEnum(
      name: name,
      values: [
        for (final value in values)
          _PayloadEnumValue(
            name: _uniqueIdentifier(
              names,
              _identifier(value),
              owner: name,
              wireName: value,
            ),
            wireValue: value,
          ),
      ],
    );
  }

  _PayloadClass _emitClass(
    String name,
    Map<String, dynamic> schema, {
    _VariantTag? tag,
  }) {
    final properties =
        (schema['properties'] as Map<String, dynamic>? ?? const {});
    final required = (schema['required'] as List<dynamic>? ?? const {})
        .cast<String>()
        .toSet();
    final fields = <_PayloadField>[];
    final fieldNames = <String>{
      if (defaults != null) ...[
        'copyWith',
        'store',
        'fromJson',
        'toJson',
        'hashCode',
        'runtimeType',
      ],
    };

    for (final entry in properties.entries) {
      if (entry.key == tag?.key) continue;
      final fieldSchema = entry.value as Map<String, dynamic>;
      final fieldName = _uniqueIdentifier(
        fieldNames,
        _identifier(entry.key),
        owner: name,
        wireName: entry.key,
      );
      final isRequired = required.contains(entry.key);
      final type = _typeOf(
        fieldSchema,
        suggestedName: '$name${_pascal(entry.key)}',
      );
      final resolvedType = isRequired || type.nullable
          ? type
          : type.asNullable();
      final wireLiteral = _dartString(entry.key);
      final path = _dartPath(entry.key);
      final value = isRequired
          ? '_payloadRequired(json, $wireLiteral, $path)'
          : 'json[$wireLiteral]';
      String decodeValue(String input) => _decode(
        fieldSchema,
        input,
        path,
        suggestedName: '$name${_pascal(entry.key)}',
      );
      var decode = decodeValue(value);
      if (defaults case final values?) {
        final fallback = values[entry.key];
        if (fallback == null || !isRequired || type.nullable) {
          throw FormatException('Missing default for $name.${entry.key}');
        }
        final literal = fallback is String
            ? _dartString(fallback)
            : jsonEncode(fallback);
        decode = '_withDefault(() => $decode, () => ${decodeValue(literal)})';
      }
      final encode = isRequired
          ? _encode(
              fieldSchema,
              fieldName,
              suggestedName: '$name${_pascal(entry.key)}',
            )
          : _encodeNonNull(
              fieldSchema,
              '$fieldName!',
              suggestedName: '$name${_pascal(entry.key)}',
            );
      fields.add(
        _PayloadField(
          wireName: entry.key,
          name: fieldName,
          type: resolvedType,
          required: isRequired,
          decode: decode,
          encode: encode,
          nullAwareMapValue: !isRequired && _usesIdentityEncoding(fieldSchema),
        ),
      );
    }

    return _PayloadClass(
      name: name,
      fields: fields,
      tag: tag,
      preferences: defaults != null,
      rejectUnknownFields:
          defaults == null && schema['additionalProperties'] == false,
      minProperties: schema['minProperties'] as int?,
      maxProperties: schema['maxProperties'] as int?,
    );
  }

  _DartType _typeOf(
    Map<String, dynamic> schema, {
    required String suggestedName,
  }) {
    final nullable = _nullableBranch(schema);
    if (nullable != null) {
      return _typeOf(nullable, suggestedName: suggestedName).asNullable();
    }
    final reference = schema[r'$ref'] as String?;
    if (reference != null) {
      final name = reference.split('/').last;
      return _DartType(_definitionName(name));
    }
    if (_isStringEnum(schema)) {
      final inlineName = suggestedName;
      _emitNamed(inlineName, schema);
      return _DartType(inlineName);
    }
    if (schema['type'] == 'object' || schema.containsKey('oneOf')) {
      _emitNamed(suggestedName, schema);
      return _DartType(suggestedName);
    }
    if (schema['type'] == 'array') {
      final items = _arrayItemSchema(schema);
      final itemType = _typeOf(items, suggestedName: '${suggestedName}Item');
      return _DartType('List<${itemType.dart}>', list: true);
    }
    return switch (schema['type']) {
      'integer' => const _DartType('int'),
      'number' => const _DartType('num'),
      'string' => const _DartType('String'),
      'boolean' => const _DartType('bool'),
      _ => throw FormatException(
        'Unsupported schema for $suggestedName: ${jsonEncode(schema)}',
      ),
    };
  }

  Map<String, dynamic> _arrayItemSchema(Map<String, dynamic> schema) {
    final items = schema['items'];
    if (items is Map<String, dynamic>) return items;
    final prefixItems = schema['prefixItems'] as List<dynamic>?;
    if (prefixItems == null || prefixItems.isEmpty) {
      throw const FormatException('Array schema has no items');
    }
    final first = prefixItems.first as Map<String, dynamic>;
    final signature = jsonEncode(_canonical(first));
    if (prefixItems.any((item) => jsonEncode(_canonical(item)) != signature)) {
      throw const FormatException(
        'Heterogeneous tuples are not supported yet; use a named object',
      );
    }
    return first;
  }

  String _decode(
    Map<String, dynamic> schema,
    String value,
    String path, {
    required String suggestedName,
  }) {
    final nullable = _nullableBranch(schema);
    if (nullable != null) {
      return '$value == null ? null : ${_decode(nullable, value, path, suggestedName: suggestedName)}';
    }
    final reference = schema[r'$ref'] as String?;
    if (reference != null) {
      final name = _definitionName(reference.split('/').last);
      final target = _definitions[reference.split('/').last]!;
      if (_isStringEnum(target)) return '$name.fromJson($value, $path)';
      return '$name.fromJson(_payloadMap($value, $path))';
    }
    if (_isStringEnum(schema)) {
      return '$suggestedName.fromJson($value, $path)';
    }
    if (schema['type'] == 'object' || schema.containsKey('oneOf')) {
      return '$suggestedName.fromJson(_payloadMap($value, $path))';
    }
    if (schema['type'] == 'array') {
      final item = _arrayItemSchema(schema);
      final itemDecode = _decode(
        item,
        'item',
        _indexedPath(path),
        suggestedName: '${suggestedName}Item',
      );
      final list = _constrainedList(schema, value, path);
      return '$list.indexed.map((entry) { '
          'final index = entry.\$1; final item = entry.\$2; '
          'return $itemDecode; }).toList()';
    }
    final decoded = switch (schema['type']) {
      'integer' => _constrainedNumber(schema, value, path, integer: true),
      'number' => _constrainedNumber(schema, value, path, integer: false),
      'string' => _constrainedString(schema, value, path),
      'boolean' => '_payloadBool($value, $path)',
      _ => throw FormatException('Unsupported decoder for $suggestedName'),
    };
    final choices = schema.containsKey('const')
        ? [schema['const']]
        : schema['enum'] as List?;
    if (choices == null) return decoded;
    final literals = choices
        .map((v) => v is String ? _dartString(v) : jsonEncode(v))
        .join(', ');
    return '_payloadChoice($decoded, $path, const [$literals])';
  }

  String _encode(
    Map<String, dynamic> schema,
    String value, {
    required String suggestedName,
  }) {
    final nullable = _nullableBranch(schema);
    if (nullable != null) {
      return '$value == null ? null : ${_encode(nullable, '$value!', suggestedName: suggestedName)}';
    }
    final reference = schema[r'$ref'] as String?;
    if (reference != null ||
        _isStringEnum(schema) ||
        schema['type'] == 'object' ||
        schema.containsKey('oneOf')) {
      return '$value.toJson()';
    }
    if (schema['type'] == 'array') {
      final item = _arrayItemSchema(schema);
      return '$value.map((item) => ${_encode(item, 'item', suggestedName: '${suggestedName}Item')}).toList()';
    }
    return value;
  }

  String _encodeNonNull(
    Map<String, dynamic> schema,
    String value, {
    required String suggestedName,
  }) {
    final nullable = _nullableBranch(schema);
    return _encode(nullable ?? schema, value, suggestedName: suggestedName);
  }

  String _constrainedNumber(
    Map<String, dynamic> schema,
    String value,
    String path, {
    required bool integer,
  }) {
    final parsed = integer
        ? '_payloadInt($value, $path)'
        : '_payloadNum($value, $path)';
    return '_payloadNumberBounds($parsed, $path, '
        '${_numberLiteral(schema['minimum'])}, '
        '${_numberLiteral(schema['maximum'])}, '
        '${_numberLiteral(schema['exclusiveMinimum'])}, '
        '${_numberLiteral(schema['exclusiveMaximum'])}, '
        '${_numberLiteral(schema['multipleOf'])})';
  }

  String _constrainedString(
    Map<String, dynamic> schema,
    String value,
    String path,
  ) =>
      '_payloadStringBounds(_payloadString($value, $path), $path, '
      '${schema['minLength'] ?? 'null'}, ${schema['maxLength'] ?? 'null'}, '
      '${schema['pattern'] == null ? 'null' : _dartString(schema['pattern'] as String)})';

  String _constrainedList(
    Map<String, dynamic> schema,
    String value,
    String path,
  ) =>
      '_payloadListBounds(_payloadList($value, $path), $path, '
      '${schema['minItems'] ?? 'null'}, ${schema['maxItems'] ?? 'null'}, '
      '${schema['uniqueItems'] == true})';
}

String _discriminator(String path, List<Map<String, dynamic>> variants) {
  if (variants.length >= 2) {
    for (final key in variants.first['required'] as List? ?? const []) {
      final values = <String>{};
      for (final branch in variants) {
        final tag = branch['properties']?[key]?['const'];
        if (branch['type'] != 'object' ||
            !(branch['required'] as List? ?? const []).contains(key) ||
            tag is! String ||
            tag.isEmpty) {
          break;
        }
        values.add(tag);
      }
      if (values.length == variants.length) return key as String;
    }
  }
  throw FormatException(
    '$path.oneOf needs objects with a common required tag and distinct string constants',
  );
}

String _numberLiteral(Object? value) => value == null ? 'null' : '$value';

void _validateSchemaProfile(
  Map<String, dynamic> schema, {
  required String path,
}) {
  const supportedKeywords = <String>{
    r'$schema',
    r'$id',
    r'$defs',
    r'$ref',
    'type',
    'properties',
    'required',
    'additionalProperties',
    'minProperties',
    'maxProperties',
    'items',
    'prefixItems',
    'minItems',
    'maxItems',
    'uniqueItems',
    'oneOf',
    'pattern',
    'multipleOf',
    'anyOf',
    'enum',
    'const',
    'minimum',
    'maximum',
    'exclusiveMinimum',
    'exclusiveMaximum',
    'minLength',
    'maxLength',
    'title',
    'description',
    'default',
    'examples',
    'deprecated',
  };
  for (final keyword in schema.keys) {
    if (!supportedKeywords.contains(keyword)) {
      throw FormatException(
        '$path uses unsupported JSON Schema keyword "$keyword"; '
        'eigen_codegen never ignores schema constraints',
      );
    }
  }

  if (schema[r'$ref'] case final String reference) {
    if (!reference.startsWith(r'#/$defs/')) {
      throw FormatException('$path uses unsupported reference "$reference"');
    }
    // Draft 2020-12 evaluates `$ref` alongside its siblings. These two core
    // keywords do not add instance constraints: `$schema` selects the dialect
    // and `$defs` only contains the local schemas that the generator registers
    // and validates below. Constraint-bearing siblings must still fail rather
    // than being silently ignored by the generated Dart validator.
    const nonConstraintSiblings = {
      r'$schema',
      r'$defs',
      'title',
      'description',
      'default',
      'examples',
      'deprecated',
    };
    final siblings = schema.keys.where(
      (key) => key != r'$ref' && !nonConstraintSiblings.contains(key),
    );
    if (siblings.isNotEmpty) {
      throw FormatException(
        '$path combines a reference with unsupported sibling keyword '
        '"${siblings.first}"',
      );
    }
    return;
  }

  if (schema['additionalProperties'] case final Object value) {
    if (value is! bool) {
      throw FormatException('$path supports only boolean additionalProperties');
    }
  }
  if (schema.containsKey('pattern') && schema['pattern'] is! String) {
    throw FormatException('$path.pattern must be a string');
  }
  if (schema.containsKey('const') && schema.containsKey('enum')) {
    throw FormatException('$path cannot combine const and enum');
  }
  if (schema['pattern'] case final String pattern) {
    try {
      RegExp(pattern, unicode: true);
    } on FormatException {
      throw FormatException('$path.pattern: invalid regular expression');
    }
  }
  if (schema.containsKey('multipleOf') &&
      !(schema['multipleOf'] is num && schema['multipleOf'] > 0)) {
    throw FormatException('$path.multipleOf must be positive');
  }
  if (schema['oneOf'] case final List<dynamic> branches) {
    for (final (index, variant) in branches.indexed) {
      _validateSchemaProfile(
        variant as Map<String, dynamic>,
        path: '$path.oneOf[$index]',
      );
    }
  }
  if (schema['anyOf'] case final List<dynamic> branches) {
    final typed = branches.cast<Map<String, dynamic>>();
    final nullable =
        typed.length == 2 &&
        typed.where((branch) => branch['type'] == 'null').length == 1;
    if (!nullable) {
      throw FormatException(
        '$path uses unsupported anyOf; only nullable pairs are portable',
      );
    }
    for (var index = 0; index < typed.length; index++) {
      _validateSchemaProfile(typed[index], path: '$path.anyOf[$index]');
    }
  }
  if (schema[r'$defs'] case final Map<String, dynamic> definitions) {
    for (final entry in definitions.entries) {
      _validateSchemaProfile(
        entry.value as Map<String, dynamic>,
        path: '$path.\$defs.${entry.key}',
      );
    }
  }
  if (schema['properties'] case final Map<String, dynamic> properties) {
    for (final entry in properties.entries) {
      _validateSchemaProfile(
        entry.value as Map<String, dynamic>,
        path: '$path.properties.${entry.key}',
      );
    }
  }
  if (schema['items'] case final Map<String, dynamic> items) {
    _validateSchemaProfile(items, path: '$path.items');
  }
  if (schema['prefixItems'] case final List<dynamic> items) {
    for (var index = 0; index < items.length; index++) {
      _validateSchemaProfile(
        items[index] as Map<String, dynamic>,
        path: '$path.prefixItems[$index]',
      );
    }
  }
}

String _indexedPath(String path) {
  if (path.startsWith('"') && path.endsWith('"')) {
    return '${path.substring(0, path.length - 1)}[\$index]"';
  }
  return "$path + '[\$index]'";
}

final class _DartType {
  const _DartType(this.base, {this.nullable = false, this.list = false});

  final String base;
  final bool nullable;
  final bool list;

  String get dart => nullable ? '$base?' : base;

  _DartType asNullable() =>
      nullable ? this : _DartType(base, nullable: true, list: list);
}

Map<String, dynamic>? _nullableBranch(Map<String, dynamic> schema) {
  if (schema['type'] case final List types
      when types.length == 2 && types.contains('null')) {
    return {...schema, 'type': types.firstWhere((t) => t != 'null')};
  }
  final anyOf = schema['anyOf'] as List<dynamic>?;
  if (anyOf == null || anyOf.length != 2) return null;
  final branches = anyOf.cast<Map<String, dynamic>>();
  final nullIndex = branches.indexWhere((branch) => branch['type'] == 'null');
  return nullIndex == -1 ? null : branches[1 - nullIndex];
}

bool _usesIdentityEncoding(Map<String, dynamic> schema) {
  final nullable = _nullableBranch(schema);
  if (nullable != null) return _usesIdentityEncoding(nullable);
  return schema[r'$ref'] == null &&
      !_isStringEnum(schema) &&
      const {'integer', 'number', 'string', 'boolean'}.contains(schema['type']);
}

bool _isStringEnum(Map<String, dynamic> schema) =>
    schema['type'] == 'string' &&
    schema['enum'] is List<dynamic> &&
    (schema['enum'] as List<dynamic>).every((value) => value is String);

Object? _canonical(Object? value) {
  if (value is List<dynamic>) return value.map(_canonical).toList();
  if (value is Map<String, dynamic>) {
    final keys = value.keys.toList()..sort();
    return {for (final key in keys) key: _canonical(value[key])};
  }
  return value;
}

String _pascal(String value) => value
    .split(RegExp('[^A-Za-z0-9]+'))
    .where((part) => part.isNotEmpty)
    .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
    .join();

String _typeName(String value) {
  final pascal = _pascal(value);
  if (pascal.isEmpty) {
    throw FormatException('Game name "$value" cannot form a Dart type name');
  }
  return RegExp(r'^[0-9]').hasMatch(pascal) ? 'Game$pascal' : pascal;
}

String _identifier(String value) {
  final pascal = _pascal(value);
  if (pascal.isEmpty) {
    throw FormatException('Wire name "$value" cannot form a Dart identifier');
  }
  final candidate = RegExp(r'^[0-9]').hasMatch(pascal)
      ? 'value$pascal'
      : '${pascal[0].toLowerCase()}${pascal.substring(1)}';
  return _dartKeywords.contains(candidate) ? '${candidate}Value' : candidate;
}

String _uniqueIdentifier(
  Set<String> used,
  String identifier, {
  required String owner,
  required String wireName,
}) {
  if (used.add(identifier)) return identifier;
  throw FormatException(
    'Wire name "$wireName" collides with another member of $owner after '
    'Dart identifier normalization ($identifier)',
  );
}

const _dartKeywords = {
  'abstract',
  'as',
  'assert',
  'async',
  'await',
  'base',
  'break',
  'case',
  'catch',
  'class',
  'const',
  'continue',
  'covariant',
  'default',
  'deferred',
  'do',
  'dynamic',
  'else',
  'enum',
  'export',
  'extends',
  'extension',
  'external',
  'factory',
  'final',
  'finally',
  'for',
  'function',
  'get',
  'hide',
  'if',
  'implements',
  'import',
  'in',
  'interface',
  'is',
  'late',
  'library',
  'mixin',
  'new',
  'null',
  'of',
  'on',
  'operator',
  'part',
  'required',
  'rethrow',
  'return',
  'sealed',
  'set',
  'show',
  'static',
  'super',
  'switch',
  'sync',
  'this',
  'throw',
  'true',
  'false',
  'try',
  'type',
  'typedef',
  'var',
  'void',
  'when',
  'while',
  'with',
  'yield',
};
