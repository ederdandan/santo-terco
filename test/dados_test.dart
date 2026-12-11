import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

/// Valida os JSONs de dados sem precisar do Flutter (lê do disco).
void main() {
  test('oracoes.json tem 42 orações completas', () {
    final data = jsonDecode(File('assets/data/oracoes.json').readAsStringSync()) as List;
    expect(data.length, 42);
    for (final e in data) {
      final m = e as Map<String, dynamic>;
      expect(m['texto'] as String, isNotEmpty);
      expect((m['texto'] as String).contains('...'), isFalse);
    }
    final ids = data.map((e) => (e as Map)['id'] as String).toSet();
    expect(ids.contains('ave_maria'), isTrue);
    expect(ids.contains('salve_rainha'), isTrue);
  });

  test('misterios.json tem 20 mistérios com 3 frases cada', () {
    final data = jsonDecode(File('assets/data/misterios.json').readAsStringSync()) as List;
    expect(data.length, 20);
    for (final grupo in ['gozosos', 'luminosos', 'dolorosos', 'gloriosos']) {
      final doGrupo = data.where((e) => (e as Map)['grupo'] == grupo).toList();
      expect(doGrupo.length, 5);
    }
    for (final e in data) {
      final m = e as Map<String, dynamic>;
      expect((m['frases'] as List).length, 3);
      expect(m['referencia'], isNotEmpty);
      expect(m['meditacao'], isNotEmpty);
      expect(m['fruto'], isNotEmpty);
    }
  });
}
