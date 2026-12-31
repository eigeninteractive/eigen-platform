part of 'payload_generator.dart';

// Kept as a part so the emitter's internal model is not public API.

sealed class _PayloadDeclaration {
  const _PayloadDeclaration();
}

final class _PayloadEnum extends _PayloadDeclaration {
  const _PayloadEnum({required this.name, required this.values});

  final String name;
  final List<_PayloadEnumValue> values;
}

final class _PayloadEnumValue {
  const _PayloadEnumValue({required this.name, required this.wireValue});

  final String name;
  final String wireValue;
}

final class _PayloadClass extends _PayloadDeclaration {
  const _PayloadClass({
    required this.name,
    required this.fields,
    required this.rejectUnknownFields,
    required this.minProperties,
    required this.maxProperties,
  });

  final String name;
  final List<_PayloadField> fields;
  final bool rejectUnknownFields;
  final int? minProperties;
  final int? maxProperties;
}

final class _PayloadField {
  const _PayloadField({
    required this.wireName,
    required this.name,
    required this.type,
    required this.required,
    required this.decode,
    required this.encode,
    required this.nullAwareMapValue,
  });

  final String wireName;
  final String name;
  final _DartType type;
  final bool required;
  final String decode;
  final String encode;
  final bool nullAwareMapValue;
}

final class _PayloadRulesBase extends _PayloadDeclaration {
  const _PayloadRulesBase(this.prefix, this.creation);

  final Map<String, dynamic> creation;

  final String prefix;
  String get name => '${prefix}RulesBase';
  String get observation => '${prefix}Observation';
  String get action => '${prefix}Action';
  String get config => '${prefix}Config';
}

final class _PayloadLocalRulesBase extends _PayloadDeclaration {
  const _PayloadLocalRulesBase({
    required this.name,
    required this.state,
    required this.observation,
    required this.action,
    required this.config,
  });

  final String name;
  final String state;
  final String observation;
  final String action;
  final String config;
}

final class _PayloadEmitter {
  const _PayloadEmitter();

  String emit(List<_PayloadDeclaration> declarations) {
    final library = Library(
      (builder) => builder
        ..comments.addAll([
          'GENERATED CODE - DO NOT MODIFY BY HAND.',
          'Generated from the game-owned EigenInteractive contract.',
        ])
        ..ignoreForFile.addAll([
          'prefer_adjacent_string_concatenation',
          'prefer_null_aware_operators',
          'unnecessary_non_null_assertion',
          'unused_element',
        ])
        ..directives.add(
          Directive.import('package:eigen_flutter/eigen_flutter.dart'),
        )
        ..body.addAll([
          ..._runtimeHelpers,
          for (final declaration in declarations) ...[
            if (declaration is _PayloadRulesBase)
              TypeDef(
                (b) => b
                  ..name = '${declaration.prefix}Context'
                  ..definition = refer(
                    'GameContentContext<${declaration.observation}, ${declaration.action}, ${declaration.config}>',
                  ),
              ),
            _emitDeclaration(declaration),
          ],
        ]),
    );
    final source = library.accept(
      DartEmitter(useNullSafetySyntax: true, orderDirectives: true),
    );
    // Generated source targets this package's minimum SDK language version,
    // not whichever newer style happens to ship with dart_style. Otherwise a
    // formatter release can make generation disagree with `dart format` in a
    // consuming package at that floor even when the contract did not change.
    //
    // So this tracks the `environment: sdk:` floor the platform declares, and
    // moves when that moves. Forgetting is loud rather than silent: the
    // generated fixtures are committed and `dart format --set-exit-if-changed`
    // runs over them, so a stale value here fails the flutter shard -- which is
    // how the 3.12 it held before the Flutter 3.47 move was found.
    return DartFormatter(languageVersion: Version(3, 13, 0)).format('$source');
  }

  Spec _emitDeclaration(_PayloadDeclaration declaration) =>
      switch (declaration) {
        _PayloadEnum() => _emitEnum(declaration),
        _PayloadClass() => _emitClass(declaration),
        _PayloadRulesBase() => _emitRulesBase(declaration),
        _PayloadLocalRulesBase() => _emitLocalRulesBase(declaration),
      };

  Enum _emitEnum(_PayloadEnum declaration) {
    final fromCases = declaration.values
        .map(
          (value) =>
              '${_dartString(value.wireValue)} => '
              '${declaration.name}.${value.name},',
        )
        .join('\n');
    final toCases = declaration.values
        .map(
          (value) =>
              '${declaration.name}.${value.name} => '
              '${_dartString(value.wireValue)},',
        )
        .join('\n');
    return Enum(
      (builder) => builder
        ..name = declaration.name
        ..values.addAll([
          for (final value in declaration.values)
            EnumValue((builder) => builder.name = value.name),
        ])
        ..methods.addAll([
          Method(
            (builder) => builder
              ..name = 'fromJson'
              ..static = true
              ..returns = refer(declaration.name)
              ..requiredParameters.add(
                Parameter(
                  (builder) => builder
                    ..name = 'value'
                    ..type = refer('Object?'),
                ),
              )
              ..optionalParameters.add(
                Parameter(
                  (builder) => builder
                    ..name = 'path'
                    ..type = refer('String')
                    ..defaultTo = Code(_dartString(declaration.name)),
                ),
              )
              ..lambda = true
              ..body = Code(
                'switch (value) {\n'
                '$fromCases\n'
                '_ => throw FormatException('
                "'\$path: unknown ${declaration.name} value \$value'),\n"
                '}',
              ),
          ),
          Method(
            (builder) => builder
              ..name = 'toJson'
              ..returns = refer('String')
              ..lambda = true
              ..body = Code('switch (this) {\n$toCases\n}'),
          ),
        ]),
    );
  }

  Class _emitClass(_PayloadClass declaration) {
    return Class(
      (builder) => builder
        ..name = declaration.name
        ..modifier = ClassModifier.final$
        ..constructors.addAll([
          _payloadConstructor(declaration),
          _fromJsonConstructor(declaration),
        ])
        ..fields.addAll([
          for (final field in declaration.fields)
            Field(
              (builder) => builder
                ..name = field.name
                ..type = refer(field.type.dart)
                ..modifier = FieldModifier.final$,
            ),
        ])
        ..methods.addAll([
          _toJsonMethod(declaration),
          _equalityMethod(declaration),
          _hashCodeMethod(declaration),
        ]),
    );
  }

  Constructor _payloadConstructor(_PayloadClass declaration) {
    return Constructor(
      (builder) => builder
        ..optionalParameters.addAll([
          for (final field in declaration.fields)
            Parameter((builder) {
              builder
                ..name = field.name
                ..named = true
                ..required = field.required;
              if (field.type.list) {
                builder.type = refer(
                  field.type.dart.replaceFirst('List<', 'Iterable<'),
                );
              } else {
                builder.toThis = true;
              }
            }),
        ])
        ..initializers.addAll([
          for (final field in declaration.fields)
            if (field.type.list)
              Code(
                field.type.nullable
                    ? '${field.name} = ${field.name} == null '
                          '? null : List.unmodifiable(${field.name})'
                    : '${field.name} = List.unmodifiable(${field.name})',
              ),
        ]),
    );
  }

  Constructor _fromJsonConstructor(_PayloadClass declaration) {
    final arguments = declaration.fields
        .map((field) {
          final value = field.required
              ? field.decode
              : 'json.containsKey(${_dartString(field.wireName)}) '
                    '? ${field.decode} : null';
          return '${field.name}: $value,';
        })
        .join('\n');
    return Constructor(
      (builder) => builder
        ..name = 'fromJson'
        ..factory = true
        ..requiredParameters.add(
          Parameter(
            (builder) => builder
              ..name = 'json'
              ..type = refer('Map<String, dynamic>'),
          ),
        )
        ..body = Code(
          'const path = ${_dartString(declaration.name)};\n'
          '_payloadObjectBounds(json, path, '
          'const ${_stringSet(declaration.fields.map((field) => field.wireName))}, '
          '${declaration.rejectUnknownFields}, '
          '${declaration.minProperties ?? 'null'}, '
          '${declaration.maxProperties ?? 'null'});\n'
          'return ${declaration.name}(\n$arguments\n);',
        ),
    );
  }

  Method _toJsonMethod(_PayloadClass declaration) {
    final entries = declaration.fields
        .map((field) {
          final entry = '${_dartString(field.wireName)}: ${field.encode},';
          if (field.required) return entry;
          if (field.nullAwareMapValue) {
            return '${_dartString(field.wireName)}: ?${field.name},';
          }
          return 'if (${field.name} != null) $entry';
        })
        .join('\n');
    return Method(
      (builder) => builder
        ..name = 'toJson'
        ..returns = refer('Map<String, dynamic>')
        ..lambda = true
        ..body = Code('{\n$entries\n}'),
    );
  }

  Method _equalityMethod(_PayloadClass declaration) {
    final fields = declaration.fields
        .map((field) => '_payloadEquals(${field.name}, other.${field.name})')
        .join(' && ');
    final comparison = fields.isEmpty
        ? 'other is ${declaration.name}'
        : 'other is ${declaration.name} && $fields';
    return Method(
      (builder) => builder
        ..name = 'operator =='
        ..returns = refer('bool')
        ..annotations.add(refer('override'))
        ..requiredParameters.add(
          Parameter(
            (builder) => builder
              ..name = 'other'
              ..type = refer('Object'),
          ),
        )
        ..lambda = true
        ..body = Code('identical(this, other) || $comparison'),
    );
  }

  Method _hashCodeMethod(_PayloadClass declaration) {
    final values = declaration.fields
        .map((field) => '_payloadHash(${field.name})')
        .join(', ');
    return Method(
      (builder) => builder
        ..name = 'hashCode'
        ..type = MethodType.getter
        ..returns = refer('int')
        ..annotations.add(refer('override'))
        ..lambda = true
        ..body = Code('Object.hashAll([$values])'),
    );
  }

  Iterable<Method> _creationMethods(_PayloadRulesBase rules) sync* {
    Method fixed(String name, String result, String argument, String value) =>
        Method(
          (b) => b
            ..name = name
            ..returns = refer(result)
            ..annotations.add(refer('override'))
            ..requiredParameters.add(
              Parameter(
                (p) => p
                  ..name = '_'
                  ..type = refer(argument),
              ),
            )
            ..lambda = true
            ..body = Code(value),
        );

    final creation = rules.creation;
    if (creation['playerLimits'] case final Map<String, dynamic> seats) {
      yield fixed(
        'playerLimits',
        'PlayerLimits',
        rules.config,
        "const PlayerLimits(minPlayers: ${seats['minPlayers'] as int}, maxPlayers: ${seats['maxPlayers'] as int})",
      );
    }
    if (creation.containsKey('ratingPool')) {
      final pool = creation['ratingPool'] as String?;
      yield fixed(
        'ratingPool',
        'String?',
        'RatingPoolArgs',
        pool == null ? 'null' : _dartString(pool),
      );
    }
    if (creation['botSeatable'] case final bool allowed) {
      yield fixed('botSeatable', 'bool', 'BotSeatableArgs', '$allowed');
    }

    // A game can offer disjoint bands of one mode. Flutter chooses the label,
    // order and quick picks while the generated factory supplies the bounds.
    if (!creation.containsKey('timingOptions')) return;
    final options = <String>[];
    final counts = <String, int>{};
    for (final band
        in (creation['timingOptions'] as List? ?? const [])
            .cast<Map<String, dynamic>>()) {
      final mode = band['mode'] as String;
      final (type, fields, presets) = switch (mode) {
        'untimed' => ('UntimedConfig', <String>[], null),
        'perAction' => (
          'PerActionConfig',
          ['minSeconds', 'maxSeconds'],
          'List<int>',
        ),
        'budget' => (
          'BudgetConfig',
          [
            'minBudgetSeconds',
            'maxBudgetSeconds',
            'minIncrementSeconds',
            'maxIncrementSeconds',
          ],
          'List<({int budget, int increment})>',
        ),
        _ => throw FormatException('Unknown timing mode $mode'),
      };
      final index = counts.update(mode, (n) => n + 1, ifAbsent: () => 1);
      final name = index == 1 ? mode : '$mode$index';
      final label = switch (mode) {
        'perAction' => 'Per turn',
        'budget' => 'Time bank',
        _ => 'Untimed',
      };
      options.add("'$label${index == 1 ? '' : ' $index'}': $name()");
      final args = [
        for (final key in fields) '$key: ${band[key] as int}',
        if (presets != null) 'presets: presets',
      ];
      yield Method(
        (b) => b
          ..static = true
          ..name = name
          ..returns = refer(type)
          ..optionalParameters.addAll([
            if (presets != null)
              Parameter(
                (p) => p
                  ..named = true
                  ..name = 'presets'
                  ..type = refer(presets)
                  ..defaultTo = const Code('const []'),
              ),
          ])
          ..lambda = true
          ..body = Code(
            args.isEmpty ? 'const $type()' : "$type(${args.join(', ')})",
          ),
      );
    }
    if (options.isEmpty) {
      throw const FormatException('Expected at least one timing option');
    }
    yield fixed(
      'timingOptions',
      'Map<String, TimingModeConfig>',
      rules.config,
      "{${options.join(', ')}}",
    );
  }

  Class _emitRulesBase(_PayloadRulesBase declaration) {
    Method parser(String name, String type) => Method(
      (builder) => builder
        ..name = name
        ..returns = refer(type)
        ..annotations.add(refer('override'))
        ..requiredParameters.add(
          Parameter(
            (builder) => builder
              ..name = 'json'
              ..type = refer('Map<String, dynamic>'),
          ),
        )
        ..lambda = true
        ..body = Code('$type.fromJson(json)'),
    );

    return Class(
      (builder) => builder
        ..name = declaration.name
        ..abstract = true
        ..extend = TypeReference(
          (builder) => builder
            ..symbol = 'GameRules'
            ..types.addAll([
              refer(declaration.observation),
              refer(declaration.action),
              refer(declaration.config),
            ]),
        )
        ..constructors.add(Constructor((builder) => builder.constant = true))
        ..methods.addAll([
          parser('parseConfig', declaration.config),
          parser('parseObservation', declaration.observation),
          parser('parseAction', declaration.action),
          ..._creationMethods(declaration),
          Method(
            (builder) => builder
              ..name = 'serializeAction'
              ..returns = refer('Map<String, dynamic>')
              ..annotations.add(refer('override'))
              ..requiredParameters.add(
                Parameter(
                  (builder) => builder
                    ..name = 'action'
                    ..type = refer(declaration.action),
                ),
              )
              ..lambda = true
              ..body = const Code('action.toJson()'),
          ),
        ]),
    );
  }

  Class _emitLocalRulesBase(_PayloadLocalRulesBase declaration) {
    Method parser(String name, String type) => Method(
      (builder) => builder
        ..name = name
        ..returns = refer(type)
        ..annotations.add(refer('override'))
        ..requiredParameters.add(
          Parameter(
            (builder) => builder
              ..name = 'json'
              ..type = refer('Map<String, dynamic>'),
          ),
        )
        ..lambda = true
        ..body = Code('$type.fromJson(json)'),
    );

    Method serializer(String name, String type, String parameter) => Method(
      (builder) => builder
        ..name = name
        ..returns = refer('Map<String, dynamic>')
        ..annotations.add(refer('override'))
        ..requiredParameters.add(
          Parameter(
            (builder) => builder
              ..name = parameter
              ..type = refer(type),
          ),
        )
        ..lambda = true
        ..body = Code('$parameter.toJson()'),
    );

    return Class(
      (builder) => builder
        ..name = declaration.name
        ..docs.addAll([
          '/// The offline half of this version: implements the seven payload',
          '/// codecs the local kernel needs, leaving the transcribed hooks',
          '/// abstract. A version unit that ships local play extends this and',
          '/// returns the subclass from its `GameRules.local` getter.',
        ])
        ..abstract = true
        ..extend = TypeReference(
          (builder) => builder
            ..symbol = 'LocalGameRules'
            ..types.addAll([
              refer(declaration.state),
              refer(declaration.observation),
              refer(declaration.action),
              refer(declaration.config),
            ]),
        )
        ..constructors.add(Constructor((builder) => builder.constant = true))
        ..methods.addAll([
          parser('parseConfig', declaration.config),
          parser('parseState', declaration.state),
          serializer('serializeState', declaration.state, 'state'),
          parser('parseAction', declaration.action),
          serializer('serializeAction', declaration.action, 'action'),
          parser('parseObservation', declaration.observation),
          serializer(
            'serializeObservation',
            declaration.observation,
            'observation',
          ),
        ]),
    );
  }

  static final List<Method> _runtimeHelpers = [
    _helper(
      name: '_payloadEquals',
      returns: 'bool',
      parameters: [('Object?', 'left'), ('Object?', 'right')],
      body: r'''
if (identical(left, right)) return true;
if (left is List && right is List) {
  return left.length == right.length &&
      Iterable<int>.generate(left.length)
          .every((index) => _payloadEquals(left[index], right[index]));
}
if (left is Map && right is Map) {
  return left.length == right.length &&
      left.keys.every(
        (key) =>
            right.containsKey(key) && _payloadEquals(left[key], right[key]),
      );
}
return left == right;
''',
    ),
    _helper(
      name: '_payloadHash',
      returns: 'int',
      parameters: [('Object?', 'value')],
      body: r'''
if (value is List) return Object.hashAll(value.map(_payloadHash));
if (value is Map) {
  final keys = value.keys.toList()
    ..sort((left, right) => left.toString().compareTo(right.toString()));
  return Object.hashAll(
    keys.map((key) => Object.hash(key, _payloadHash(value[key]))),
  );
}
return value.hashCode;
''',
    ),
    _helper(
      name: '_payloadRequired',
      returns: 'Object?',
      parameters: [
        ('Map<String, dynamic>', 'json'),
        ('String', 'key'),
        ('String', 'path'),
      ],
      body: r'''
if (json.containsKey(key)) return json[key];
throw FormatException('$path: required field is missing');
''',
    ),
    _guardHelper(
      name: '_payloadMap',
      returns: 'Map<String, dynamic>',
      acceptedType: 'Map<String, dynamic>',
      expected: 'an object',
    ),
    _guardHelper(
      name: '_payloadList',
      returns: 'List<dynamic>',
      acceptedType: 'List<dynamic>',
      expected: 'an array',
    ),
    _guardHelper(
      name: '_payloadString',
      returns: 'String',
      acceptedType: 'String',
      expected: 'a string',
    ),
    _guardHelper(
      name: '_payloadInt',
      returns: 'int',
      acceptedType: 'int',
      expected: 'an integer',
    ),
    _guardHelper(
      name: '_payloadNum',
      returns: 'num',
      acceptedType: 'num',
      expected: 'a number',
    ),
    _guardHelper(
      name: '_payloadBool',
      returns: 'bool',
      acceptedType: 'bool',
      expected: 'a boolean',
    ),
    _helper(
      name: '_payloadNumberBounds',
      returns: 'T',
      typeParameters: ['T extends num'],
      parameters: [
        ('T', 'value'),
        ('String', 'path'),
        ('num?', 'minimum'),
        ('num?', 'maximum'),
        ('num?', 'exclusiveMinimum'),
        ('num?', 'exclusiveMaximum'),
      ],
      body: r'''
if (minimum != null && value < minimum) {
  throw FormatException('$path: must be at least $minimum');
}
if (maximum != null && value > maximum) {
  throw FormatException('$path: must be at most $maximum');
}
if (exclusiveMinimum != null && value <= exclusiveMinimum) {
  throw FormatException('$path: must be greater than $exclusiveMinimum');
}
if (exclusiveMaximum != null && value >= exclusiveMaximum) {
  throw FormatException('$path: must be less than $exclusiveMaximum');
}
return value;
''',
    ),
    _helper(
      name: '_payloadStringBounds',
      returns: 'String',
      parameters: [
        ('String', 'value'),
        ('String', 'path'),
        ('int?', 'minimum'),
        ('int?', 'maximum'),
      ],
      body: r'''
final length = value.runes.length;
if (minimum != null && length < minimum) {
  throw FormatException('$path: must contain at least $minimum characters');
}
if (maximum != null && length > maximum) {
  throw FormatException('$path: must contain at most $maximum characters');
}
return value;
''',
    ),
    _helper(
      name: '_payloadListBounds',
      returns: 'List<dynamic>',
      parameters: [
        ('List<dynamic>', 'value'),
        ('String', 'path'),
        ('int?', 'minimum'),
        ('int?', 'maximum'),
        ('bool', 'unique'),
      ],
      body: r'''
if (minimum != null && value.length < minimum) {
  throw FormatException('$path: must contain at least $minimum items');
}
if (maximum != null && value.length > maximum) {
  throw FormatException('$path: must contain at most $maximum items');
}
if (unique) {
  for (var index = 0; index < value.length; index++) {
    if (value.take(index).any((prior) => _payloadEquals(prior, value[index]))) {
      throw FormatException('$path[$index]: duplicate item');
    }
  }
}
return value;
''',
    ),
    _helper(
      name: '_payloadIntChoice',
      returns: 'int',
      parameters: [
        ('int', 'value'),
        ('String', 'path'),
        ('List<int>', 'allowed'),
      ],
      body: r'''
if (allowed.contains(value)) return value;
throw FormatException('$path: expected one of $allowed');
''',
    ),
    _helper(
      name: '_payloadObjectBounds',
      returns: 'void',
      parameters: [
        ('Map<String, dynamic>', 'value'),
        ('String', 'path'),
        ('Set<String>', 'allowedKeys'),
        ('bool', 'rejectUnknown'),
        ('int?', 'minimum'),
        ('int?', 'maximum'),
      ],
      body: r'''
if (minimum != null && value.length < minimum) {
  throw FormatException('$path: must contain at least $minimum properties');
}
if (maximum != null && value.length > maximum) {
  throw FormatException('$path: must contain at most $maximum properties');
}
if (rejectUnknown) {
  for (final key in value.keys) {
    if (!allowedKeys.contains(key)) {
      throw FormatException('$path.$key: unknown field');
    }
  }
}
''',
    ),
  ];

  static Method _guardHelper({
    required String name,
    required String returns,
    required String acceptedType,
    required String expected,
  }) => _helper(
    name: name,
    returns: returns,
    parameters: [('Object?', 'value'), ('String', 'path')],
    body:
        "if (value is $acceptedType) return value;\n"
        "throw FormatException('\$path: expected $expected');",
  );

  static Method _helper({
    required String name,
    required String returns,
    required List<(String, String)> parameters,
    required String body,
    List<String> typeParameters = const [],
  }) => Method(
    (builder) => builder
      ..name = name
      ..returns = refer(returns)
      ..types.addAll(typeParameters.map(refer))
      ..requiredParameters.addAll([
        for (final (type, name) in parameters)
          Parameter(
            (builder) => builder
              ..name = name
              ..type = refer(type),
          ),
      ])
      ..body = Code(body),
  );
}

String _stringSet(Iterable<String> values) {
  final contents = values.map(_dartString).join(', ');
  return '<String>{$contents}';
}

String _dartString(String value) {
  // `code_builder.literalString` deliberately leaves `$` and backslashes
  // untouched. JSON's double-quoted escaping is also valid Dart escaping;
  // only interpolation needs one additional Dart-specific escape.
  return jsonEncode(value).replaceAll(r'$', r'\$');
}

String _dartPath(String wireName) {
  final suffix = _dartString('.$wireName');
  return '${r'"$path'}${suffix.substring(1)}';
}
