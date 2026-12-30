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

  test('Natal em domingo (2033): Advento começa 27/11, não 4/12', () {
    // 25/12/2033 é domingo; 1º domingo do Advento = 27/11/2033.
    expect(tempoLiturgico(DateTime(2033, 11, 27)), TempoLiturgico.advento);
    expect(tempoLiturgico(DateTime(2033, 11, 26)), TempoLiturgico.comum);
    expect(grupoDoDia(DateTime(2033, 11, 27)), 'gozosos');
    // Regressão: 2022 também teve Natal em domingo.
    expect(tempoLiturgico(DateTime(2022, 11, 27)), TempoLiturgico.advento);
    // Ano normal: Advento 2026 começa 29/11.
    expect(tempoLiturgico(DateTime(2026, 11, 29)), TempoLiturgico.advento);
    expect(tempoLiturgico(DateTime(2026, 11, 28)), TempoLiturgico.comum);
  });

  test('Epifania em domingo (2030): Batismo segunda 7/1', () {
    // 6/1/2030 é domingo; Batismo do Senhor = segunda 7/1/2030.
    expect(batismoDoSenhor(2030), DateTime(2030, 1, 7));
    expect(tempoLiturgico(DateTime(2030, 1, 7)), TempoLiturgico.natal);
    expect(tempoLiturgico(DateTime(2030, 1, 8)), TempoLiturgico.comum);
    // Ano normal: Batismo 2026 = domingo 11/1.
    expect(batismoDoSenhor(2026), DateTime(2026, 1, 11));
    expect(tempoLiturgico(DateTime(2026, 1, 11)), TempoLiturgico.natal);
    expect(tempoLiturgico(DateTime(2026, 1, 12)), TempoLiturgico.comum);
  });
}
