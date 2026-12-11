import 'package:flutter_test/flutter_test.dart';
import 'package:santo_terco/engine/liturgia.dart';

void main() {
  test('Páscoa conhecida', () {
    expect(pascoa(2026), DateTime(2026, 4, 5));
    expect(pascoa(2027), DateTime(2027, 3, 28));
    expect(pascoa(2025), DateTime(2025, 4, 20));
  });

  test('Mistérios do dia', () {
    // 10/12/2026 é quinta-feira -> Luminosos
    expect(grupoDoDia(DateTime(2026, 12, 10)), 'luminosos');
    // Segunda -> Gozosos; terça -> Dolorosos; quarta -> Gloriosos
    expect(grupoDoDia(DateTime(2026, 12, 7)), 'gozosos');
    expect(grupoDoDia(DateTime(2026, 12, 8)), 'dolorosos');
    expect(grupoDoDia(DateTime(2026, 12, 9)), 'gloriosos');
    // Domingo no Advento -> Gozosos (toggle ligado)
    expect(grupoDoDia(DateTime(2026, 12, 13)), 'gozosos');
    // Domingo no Advento com toggle desligado -> Gloriosos
    expect(grupoDoDia(DateTime(2026, 12, 13), domingosPeloTempo: false),
        'gloriosos');
    // Domingo comum -> Gloriosos
    expect(grupoDoDia(DateTime(2026, 11, 8)), 'gloriosos');
  });

  test('Tempos litúrgicos', () {
    expect(tempoLiturgico(DateTime(2026, 12, 10)), TempoLiturgico.advento);
    expect(tempoLiturgico(DateTime(2026, 12, 25)), TempoLiturgico.natal);
    expect(tempoLiturgico(DateTime(2026, 3, 6)), TempoLiturgico.quaresma);
    expect(tempoLiturgico(DateTime(2026, 4, 5)), TempoLiturgico.pascoa);
    expect(tempoLiturgico(DateTime(2026, 7, 15)), TempoLiturgico.comum);
  });
}
