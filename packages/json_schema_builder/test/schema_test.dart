// Copyright 2025 The Flutter Authors.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

// ignore_for_file: lines_longer_than_80_chars

import 'package:json_schema_builder/json_schema_builder.dart';
import 'package:test/test.dart';

void main() {
  /// Asserts that schema validation produces the expected errors, ignoring
  /// error paths. Expected errors should be defined without path information.
  void expectFailuresMatch(
    Schema schema,
    Object? data,
    List<ValidationErrorType> expectedErrorTypes, {
    String? reason,
    bool strictFormat = false,
  }) async {
    final List<ValidationError> actualErrors = await schema.validate(
      data,
      strictFormat: strictFormat,
    );
    final Set<ValidationErrorType> actualErrorTypes = actualErrors
        .map((e) => e.error)
        .toSet();
    expect(
      actualErrorTypes,
      equals(expectedErrorTypes.toSet()),
      reason:
          reason ??
          'Data: $data. Expected (types): $expectedErrorTypes. Actual (types): $actualErrorTypes',
    );
  }

  /// Asserts that schema validation produces the exact expected errors, including error paths.
  void expectFailuresExact(
    Schema schema,
    Object? data,
    List<ValidationError> expectedErrorsWithPaths, {
    String? reason,
    bool strictFormat = false,
  }) async {
    final List<ValidationError> actualErrors = await schema.validate(
      data,
      strictFormat: strictFormat,
    );
    final Set<String> actualErrorStrings = actualErrors
        .map((e) => e.toErrorString())
        .toSet();
    final Set<String> expectedErrorStrings = expectedErrorsWithPaths
        .map((e) => e.toErrorString())
        .toSet();

    expect(
      actualErrorStrings,
      equals(expectedErrorStrings),
      reason:
          reason ??
          'Data: $data. Expected (exact): $expectedErrorStrings. Actual (exact): $actualErrorStrings',
    );
  }

  group('Schema Construction', () {
    test('ObjectSchema with new keywords', () {
      final schema = ObjectSchema(
        dependentRequired: {
          'credit_card': ['billing_address'],
        },
      );
      expect(schema['dependentRequired'], {
        'credit_card': ['billing_address'],
      });
    });

    test('ListSchema with new keywords', () {
      final schema = ListSchema(
        contains: StringSchema(),
        minContains: 1,
        maxContains: 5,
      );
      expect(schema['contains'], isA<StringSchema>());
      expect(schema['minContains'], 1);
      expect(schema['maxContains'], 5);
    });

    test('StringSchema with new keywords', () {
      final schema = StringSchema(format: 'email');
      expect(schema['format'], 'email');
    });

    test('Schema.combined with new keywords', () {
      final schema = Schema.combined(
        ifSchema: StringSchema(),
        thenSchema: StringSchema(minLength: 5),
        elseSchema: IntegerSchema(),
      );
      expect(schema['if'], isA<StringSchema>());
      expect(schema['then'], isA<StringSchema>());
      expect(schema['else'], isA<IntegerSchema>());
    });
  });

  group('Generic Keyword Validation', () {
    test('`const` keyword validation', () {
      final schema = Schema.fromMap({'const': 'hello'});
      expectFailuresMatch(schema, 'world', [ValidationErrorType.constMismatch]);
      expectFailuresMatch(schema, 'hello', []);
    });

    test('`const` with complex object', () {
      final schema = Schema.fromMap({
        'const': {
          'foo': 'bar',
          'baz': [1, 2],
        },
      });
      expectFailuresMatch(
        schema,
        {'foo': 'bar'},
        [ValidationErrorType.constMismatch],
      );
      expectFailuresMatch(schema, {
        'foo': 'bar',
        'baz': [1, 2],
      }, []);
    });

    test('`enum` keyword with various types', () {
      final schema = Schema.fromMap({
        'enum': ['red', 42, true, null],
      });
      expectFailuresMatch(schema, 'blue', [
        ValidationErrorType.enumValueNotAllowed,
      ]);
      expectFailuresMatch(schema, 24, [
        ValidationErrorType.enumValueNotAllowed,
      ]);
      expectFailuresMatch(schema, 'red', []);
      expectFailuresMatch(schema, 42, []);
      expectFailuresMatch(schema, true, []);
      expectFailuresMatch(schema, null, []);
    });

    test('`type` keyword with a list of types', () {
      final schema = Schema.fromMap({
        'type': ['string', 'number'],
      });
      expectFailuresMatch(schema, true, [ValidationErrorType.typeMismatch]);
      expectFailuresMatch(schema, 'hello', []);
      expectFailuresMatch(schema, 123.45, []);
    });
  });

  group('String Format Validation', () {
    test('format: date-time', () {
      final schema = StringSchema(format: 'date-time');
      expectFailuresMatch(
        schema,
        '2025-07-29T12:34:56Z',
        [],
        strictFormat: true,
      );
      expectFailuresMatch(
        schema,
        '2025-07-29T12:34:56.123Z',
        [],
        strictFormat: true,
      );
      expectFailuresMatch(
        schema,
        '2025-07-29T12:34:56+01:00',
        [],
        strictFormat: true,
      );
      expectFailuresMatch(schema, '2025-07-29', [
        ValidationErrorType.formatInvalid,
      ], strictFormat: true);
      expectFailuresMatch(schema, '12:34:56Z', [
        ValidationErrorType.formatInvalid,
      ], strictFormat: true);
      expectFailuresMatch(schema, 'not-a-date-time', [
        ValidationErrorType.formatInvalid,
      ], strictFormat: true);
    });

    test('format: date', () {
      final schema = StringSchema(format: 'date');
      expectFailuresMatch(schema, '2025-07-29', [], strictFormat: true);
      expectFailuresMatch(schema, '12:34:56', [
        ValidationErrorType.formatInvalid,
      ], strictFormat: true);
      expectFailuresMatch(schema, 'not-a-date', [
        ValidationErrorType.formatInvalid,
      ], strictFormat: true);
    });

    test('format: time', () {
      final schema = StringSchema(format: 'time');
      expectFailuresMatch(schema, '12:34:56Z', [], strictFormat: true);
      expectFailuresMatch(schema, '12:34:56.123Z', [], strictFormat: true);
      expectFailuresMatch(schema, '12:34:56+01:00', [], strictFormat: true);
      expectFailuresMatch(schema, '1234-12-31', [
        ValidationErrorType.formatInvalid,
      ], strictFormat: true);
      expectFailuresMatch(schema, 'not-a-time', [
        ValidationErrorType.formatInvalid,
      ], strictFormat: true);
    });

    test('format: email', () {
      final schema = StringSchema(format: 'email');
      expectFailuresMatch(schema, 'test@example.com', [], strictFormat: true);
      expectFailuresMatch(schema, 'not-an-email', [
        ValidationErrorType.formatInvalid,
      ], strictFormat: true);
    });

    test('format: ipv4', () {
      final schema = StringSchema(format: 'ipv4');
      expectFailuresMatch(schema, '192.168.1.1', [], strictFormat: true);
      expectFailuresMatch(schema, '256.0.0.1', [
        ValidationErrorType.formatInvalid,
      ], strictFormat: true);
      expectFailuresMatch(schema, '1.2.3.4.5', [
        ValidationErrorType.formatInvalid,
      ], strictFormat: true);
    });
  });

  group('Conditional Validation', () {
    test('if/then validation', () {
      final schema = Schema.combined(
        ifSchema: ObjectSchema(
          properties: {'country': StringSchema(constValue: 'USA')},
        ),
        thenSchema: ObjectSchema(
          properties: {'zip_code': StringSchema(pattern: r'^\d{5}$')},
        ),
      );
      // If matches, then must match
      expectFailuresMatch(
        schema,
        {'country': 'USA', 'zip_code': 'abcde'},
        [ValidationErrorType.patternMismatch],
      );
      // If matches, then does match
      expectFailuresMatch(schema, {'country': 'USA', 'zip_code': '12345'}, []);
      // If does not match, then is ignored
      expectFailuresMatch(schema, {
        'country': 'Canada',
        'zip_code': 'abcde',
      }, []);
    });

    test('if/else validation', () {
      final schema = Schema.combined(
        ifSchema: ObjectSchema(
          properties: {'country': StringSchema(constValue: 'USA')},
        ),
        elseSchema: ObjectSchema(
          properties: {
            'zip_code': StringSchema(pattern: r'^[A-Z]\d[A-Z] \d[A-Z]\d$'),
          },
        ),
      );
      // If matches, else is ignored
      expectFailuresMatch(schema, {
        'country': 'USA',
        'zip_code': 'not-a-canadian-postal-code',
      }, []);
      // If does not match, else must match
      expectFailuresMatch(
        schema,
        {'country': 'Canada', 'zip_code': '12345'},
        [ValidationErrorType.patternMismatch],
      );
      // If does not match, else does match
      expectFailuresMatch(schema, {
        'country': 'Canada',
        'zip_code': 'K1A 0B1',
      }, []);
    });

    test('if/then/else validation', () {
      final schema = Schema.combined(
        ifSchema: ObjectSchema(
          properties: {'country': StringSchema(constValue: 'USA')},
        ),
        thenSchema: ObjectSchema(
          properties: {'zip_code': StringSchema(pattern: r'^\d{5}$')},
        ),
        elseSchema: ObjectSchema(
          properties: {
            'zip_code': StringSchema(pattern: r'^[A-Z]\d[A-Z] \d[A-Z]\d$'),
          },
        ),
      );
      // If matches, then fails
      expectFailuresMatch(
        schema,
        {'country': 'USA', 'zip_code': 'K1A 0B1'},
        [ValidationErrorType.patternMismatch],
      );
      // If does not match, else fails
      expectFailuresMatch(
        schema,
        {'country': 'Canada', 'zip_code': '12345'},
        [ValidationErrorType.patternMismatch],
      );
    });
  });

  group('Object Dependent Validation', () {
    test('dependentRequired validation', () {
      final schema = ObjectSchema(
        dependentRequired: {
          'credit_card': ['billing_address'],
        },
      );
      // Dependency key is present, required key is missing
      expectFailuresMatch(
        schema,
        {'credit_card': '1234-5678-9012-3456'},
        [ValidationErrorType.dependentRequiredMissing],
      );
      // Dependency key is present, required key is present
      expectFailuresMatch(schema, {
        'credit_card': '1234-5678-9012-3456',
        'billing_address': '...',
      }, []);
      // Dependency key is not present, so validation is skipped
      expectFailuresMatch(schema, {'name': 'John Doe'}, []);
    });
  });

  group('List Contains Validation', () {
    test('`contains` keyword validation', () {
      final schema = ListSchema(contains: IntegerSchema(minimum: 5));
      expectFailuresMatch(
        schema,
        [1, 2, 3, 4],
        [ValidationErrorType.containsInvalid],
      );
      expectFailuresMatch(schema, [1, 2, 3, 4, 5], []);
    });

    test('`minContains` keyword validation', () {
      final schema = ListSchema(
        contains: IntegerSchema(minimum: 5),
        minContains: 2,
      );
      expectFailuresMatch(
        schema,
        [1, 6, 3, 4],
        [ValidationErrorType.minContainsNotMet],
      );
      expectFailuresMatch(schema, [1, 6, 3, 7], []);
    });

    test('`maxContains` keyword validation', () {
      final schema = ListSchema(
        contains: IntegerSchema(minimum: 5),
        maxContains: 1,
      );
      expectFailuresMatch(
        schema,
        [6, 7, 3, 4],
        [ValidationErrorType.maxContainsExceeded],
      );
      expectFailuresMatch(schema, [1, 6, 3, 4], []);
    });

    test('`contains` without `minContains` defaults to 1', () {
      final schema = ListSchema(contains: IntegerSchema(minimum: 5));
      expectFailuresMatch(
        schema,
        [1, 2, 3],
        [ValidationErrorType.containsInvalid],
      );
    });
  });

  group('Schema Validation Path Tests (Exact Paths)', () {
    test('dependentRequired with correct path', () {
      final schema = ObjectSchema(
        properties: {
          'shipping': ObjectSchema(
            dependentRequired: {
              'address': ['city', 'state'],
            },
          ),
        },
      );
      expectFailuresExact(
        schema,
        {
          'shipping': {'address': '123 Main St'},
        },
        [
          ValidationError(
            ValidationErrorType.dependentRequiredMissing,
            path: ['shipping'],
            details:
                'Property "city" is required because property "address" is present.',
          ),
          ValidationError(
            ValidationErrorType.dependentRequiredMissing,
            path: ['shipping'],
            details:
                'Property "state" is required because property "address" is present.',
          ),
        ],
      );
    });

    test('minContains with correct path', () {
      final schema = ListSchema(
        items: ListSchema(contains: IntegerSchema(minimum: 10), minContains: 2),
      );
      expectFailuresExact(
        schema,
        [
          [5, 15, 2],
        ],
        [
          ValidationError(
            ValidationErrorType.minContainsNotMet,
            path: ['0'],
            details: 'Array must contain at least 2 valid items, but found 1',
          ),
        ],
      );
    });
  });

  group('Anchor resolution', () {
    // An anchor is looked up only in subschemas. The keys of `properties` are
    // property names, not keywords, so a property can be called `$id`,
    // `$anchor` or `$dynamicAnchor`. Looking up an anchor must not read them
    // as identifiers.
    final Uri treeUri = Uri.parse('https://example.com/tree.json');

    /// A schema that declares [property] and reaches the anchors in its
    /// `$defs` through [reference].
    Schema oneResource(String property, Map<String, Object?> reference) =>
        Schema.fromMap({
          r'$id': 'https://example.com/root.json',
          'type': 'object',
          'properties': {
            property: {'type': 'string'},
            'child': reference,
          },
          r'$defs': {
            'node': {
              r'$anchor': 'plain',
              r'$dynamicAnchor': 'dynamic',
              'type': 'object',
            },
          },
        });

    /// A schema that declares [property] and refers to a recursive schema
    /// whose `$dynamicRef` is resolved through the dynamic scope.
    Schema twoResources(String property) => Schema.fromMap({
      r'$id': 'https://example.com/root.json',
      'type': 'object',
      'properties': {
        property: {'type': 'string'},
        'child': {r'$ref': '$treeUri'},
      },
    });

    SchemaRegistry registryWithTree() => SchemaRegistry()
      ..addSchema(
        treeUri,
        Schema.fromMap({
          r'$id': '$treeUri',
          r'$dynamicAnchor': 'node',
          'type': 'object',
          'properties': {
            'children': {
              'type': 'array',
              'items': {r'$dynamicRef': '#node'},
            },
          },
        }),
      );

    Future<List<ValidationErrorType>> errorTypes(
      Schema schema,
      Object? data, [
      SchemaRegistry? registry,
    ]) async => (await schema.validate(
      data,
      schemaRegistry: registry,
    )).map((ValidationError e) => e.error).toList();

    for (final name in ['name', r'$id', r'$anchor', r'$dynamicAnchor']) {
      test('property "$name" with a \$ref to an \$anchor', () async {
        final Schema schema = oneResource(name, {r'$ref': '#plain'});

        expect(
          await errorTypes(schema, {'child': <String, Object?>{}}),
          isEmpty,
        );
        expect(await errorTypes(schema, {'child': 'x'}), [
          ValidationErrorType.typeMismatch,
        ]);
      });

      test('property "$name" with a \$dynamicRef in the same schema', () async {
        final Schema schema = oneResource(name, {r'$dynamicRef': '#dynamic'});

        expect(
          await errorTypes(schema, {'child': <String, Object?>{}}),
          isEmpty,
        );
        expect(await errorTypes(schema, {'child': 'x'}), [
          ValidationErrorType.typeMismatch,
        ]);
      });

      // A property named `$anchor` passes this one even before the fix:
      // `_findDynamicAnchorInSchema` reads only `$id` and `$dynamicAnchor`.
      test(
        'property "$name" with a \$dynamicRef resolved in another resource',
        () async {
          final Schema schema = twoResources(name);
          final SchemaRegistry registry = registryWithTree();
          addTearDown(registry.dispose);

          expect(
            await errorTypes(schema, {
              'child': {
                'children': [<String, Object?>{}],
              },
            }, registry),
            isEmpty,
          );
          expect(
            await errorTypes(schema, {
              'child': {
                'children': ['x'],
              },
            }, registry),
            [ValidationErrorType.typeMismatch],
          );
        },
      );
    }

    test('an \$anchor inside contentSchema', () async {
      final schema = Schema.fromMap({
        r'$id': 'https://example.com/root.json',
        'type': 'object',
        'properties': {
          'payload': {
            'type': 'string',
            'contentMediaType': 'application/json',
            'contentSchema': {r'$anchor': 'payload', 'type': 'object'},
          },
          'child': {r'$ref': '#payload'},
        },
      });

      expect(await errorTypes(schema, {'child': <String, Object?>{}}), isEmpty);
      expect(await errorTypes(schema, {'child': 'x'}), [
        ValidationErrorType.typeMismatch,
      ]);
    });

    // Ported from the JSON-Schema-Test-Suite case in
    // draft2020-12/optional/anchor.json, which test_suite_test.dart skips with
    // the rest of optional/. It leaves out `$schema` so that validation does
    // not fetch the meta-schema.
    test('\$anchor inside an enum is not a real identifier', () async {
      final schema = Schema.fromMap({
        r'$defs': {
          'anchor_in_enum': {
            'enum': [
              {r'$anchor': 'my_anchor', 'type': 'null'},
            ],
          },
          'real_identifier_in_schema': {
            r'$anchor': 'my_anchor',
            'type': 'string',
          },
          'zzz_anchor_in_const': {
            'const': {r'$anchor': 'my_anchor', 'type': 'null'},
          },
        },
        'anyOf': [
          {r'$ref': r'#/$defs/anchor_in_enum'},
          {r'$ref': '#my_anchor'},
        ],
      });

      // Exact match to enum, and type matches.
      expect(
        await errorTypes(schema, {r'$anchor': 'my_anchor', 'type': 'null'}),
        isEmpty,
      );
      // Could match either `$defs` entry only if `$anchor` were stripped.
      expect(await errorTypes(schema, {'type': 'null'}), [
        ValidationErrorType.anyOfNotMet,
      ]);
      // Match `$ref` to `$anchor`.
      expect(
        await errorTypes(schema, r'a string to match #/$defs/anchor_in_enum'),
        isEmpty,
      );
      // No match on enum or `$ref` to `$anchor`.
      expect(await errorTypes(schema, 1), [ValidationErrorType.anyOfNotMet]);
    });

    // In the case above, the real identifier comes before
    // `zzz_anchor_in_const`, so the lookup finds it first and never reaches
    // the `$anchor` inside `const`. Here the instance data comes first.
    for (final keyword in ['const', 'default']) {
      test('\$anchor inside $keyword is not a real identifier', () async {
        final schema = Schema.fromMap({
          r'$defs': {
            'anchor_in_data': {
              keyword: {r'$anchor': 'my_anchor', 'type': 'null'},
            },
            'real_identifier_in_schema': {
              r'$anchor': 'my_anchor',
              'type': 'string',
            },
          },
          r'$ref': '#my_anchor',
        });

        expect(await errorTypes(schema, 'a string'), isEmpty);
        expect(await errorTypes(schema, null), [
          ValidationErrorType.typeMismatch,
        ]);
      });
    }

    // `definitions` is not a 2020-12 keyword, so an `$anchor` under it is not
    // an identifier. A JSON Pointer still reaches the schema there.
    test('\$anchor under definitions resolves only by JSON Pointer', () async {
      Schema schemaWith(String reference) => Schema.fromMap({
        'definitions': {
          'legacy': {r'$anchor': 'legacy', 'type': 'string'},
        },
        r'$ref': reference,
      });

      expect(await errorTypes(schemaWith('#legacy'), 'a string'), [
        ValidationErrorType.refResolutionError,
      ]);

      final Schema byPointer = schemaWith('#/definitions/legacy');
      expect(await errorTypes(byPointer, 'a string'), isEmpty);
      expect(await errorTypes(byPointer, 1), [
        ValidationErrorType.typeMismatch,
      ]);
    });
  });
}
