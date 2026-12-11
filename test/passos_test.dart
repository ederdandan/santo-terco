import 'package:flutter_test/flutter_test.dart';
import 'package:santo_terco/data/repository.dart';
import 'package:santo_terco/engine/liturgia.dart';
import 'package:santo_terco/engine/terco.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Repository.instance.load();
  });

  test('terço mariano tem 71 passos', () {
    expect(gerarPassosMariano('luminosos').length, 71);
  });

  test('Divina Misericórdia tem 63 passos', () {
    expect(gerarPassosMisericordia().length, 63);
  });

  test('quinta-feira = Luminosos; domingo no Advento = Gozosos', () {
    // 10/12/2026 é quinta-feira, no Advento.
    expect(grupoDoDia(DateTime(2026, 12, 10)), 'luminosos');
    // 13/12/2026 é domingo, no Advento.
    expect(grupoDoDia(DateTime(2026, 12, 13)), 'gozosos');
    // Domingo fora do Advento/Quaresma/Natal = Gloriosos.
    expect(grupoDoDia(DateTime(2026, 9, 6)), 'gloriosos');
    // Domingo no Natal também segue o tempo: Gozosos.
    expect(grupoDoDia(DateTime(2026, 12, 27)), 'gozosos');
  });

  test('Páscoa conhecida (Computus)', () {
    expect(pascoa(2026), DateTime(2026, 4, 5));
    expect(pascoa(2027), DateTime(2027, 3, 28));
  });
}
