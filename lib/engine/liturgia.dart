/// Calendário litúrgico offline.
/// Páscoa pelo algoritmo de Computus (Meeus/Jones/Butcher).
/// Quaresma: Quarta-feira de Cinzas (Páscoa − 46 dias) até o Sábado Santo.
/// Advento: do 4º domingo antes do Natal até 24/12.
/// Natal: de 25/12 até o Batismo do Senhor (domingo após 6/1).
DateTime pascoa(int ano) {
  final a = ano % 19;
  final b = ano ~/ 100;
  final c = ano % 100;
  final d = b ~/ 4;
  final e = b % 4;
  final f = (b + 8) ~/ 25;
  final g = (b - f + 1) ~/ 3;
  final h = (19 * a + b - d - g + 15) % 30;
  final i = c ~/ 4;
  final k = c % 4;
  final l = (32 + 2 * e + 2 * i - h - k) % 7;
  final m = (a + 11 * h + 22 * l) ~/ 451;
  final mes = (h + l - 7 * m + 114) ~/ 31;
  final dia = ((h + l - 7 * m + 114) % 31) + 1;
  return DateTime(ano, mes, dia);
}

DateTime _dia(DateTime d) => DateTime(d.year, d.month, d.day);

bool _entre(DateTime d, DateTime inicio, DateTime fim) {
  final x = _dia(d);
  return !x.isBefore(_dia(inicio)) && !x.isAfter(_dia(fim));
}

enum TempoLiturgico { comum, quaresma, advento, natal, pascoa, triduo }

String nomeTempo(TempoLiturgico t) {
  switch (t) {
    case TempoLiturgico.quaresma:
      return 'Quaresma';
    case TempoLiturgico.advento:
      return 'Advento';
    case TempoLiturgico.natal:
      return 'Natal';
    case TempoLiturgico.pascoa:
      return 'Páscoa';
    case TempoLiturgico.triduo:
      return 'Tríduo Pascal';
    case TempoLiturgico.comum:
      return 'Tempo Comum';
  }
}

TempoLiturgico tempoLiturgico(DateTime data) {
  final ano = data.year;
  final pascoaAno = pascoa(ano);
  final cinzas = pascoaAno.subtract(const Duration(days: 46));
  final sabadoSanto = pascoaAno.subtract(const Duration(days: 1));
  if (_entre(data, cinzas, sabadoSanto)) return TempoLiturgico.quaresma;
  // Tríduo: Quinta-feira Santa até Sábado Santo já está na Quaresma acima
  // pela definição da spec (até o Sábado Santo). Mantido assim.
  final pascoaFim = pascoaAno.add(const Duration(days: 49)); // Pentecostes
  if (_entre(data, pascoaAno, pascoaFim)) return TempoLiturgico.pascoa;
  // Advento: 4º domingo antes do Natal (25/12).
  final natal = DateTime(ano, 12, 25);
  var dom = natal;
  while (dom.weekday != DateTime.sunday) {
    dom = dom.subtract(const Duration(days: 1));
  }
  final inicioAdvento = dom.subtract(const Duration(days: 21));
  if (_entre(data, inicioAdvento, DateTime(ano, 12, 24))) {
    return TempoLiturgico.advento;
  }
  // Natal: 25/12 até o Batismo do Senhor (domingo após 6/1).
  var batismo = DateTime(ano + 1, 1, 7);
  while (batismo.weekday != DateTime.sunday) {
    batismo = batismo.add(const Duration(days: 1));
  }
  if (_entre(data, DateTime(ano, 12, 25), batismo)) {
    return TempoLiturgico.natal;
  }
  // Janeiro até o Batismo do Senhor do ano corrente.
  var batismoAno = DateTime(ano, 1, 7);
  while (batismoAno.weekday != DateTime.sunday) {
    batismoAno = batismoAno.add(const Duration(days: 1));
  }
  if (_entre(data, DateTime(ano, 1, 1), batismoAno)) {
    return TempoLiturgico.natal;
  }
  return TempoLiturgico.comum;
}

/// Mistérios do dia conforme Rosarium Virginis Mariae n. 38.
/// [domingosPeloTempo] é o toggle dos Ajustes (ligado por padrão).
String grupoDoDia(DateTime data, {bool domingosPeloTempo = true}) {
  final tempo = tempoLiturgico(data);
  switch (data.weekday) {
    case DateTime.monday:
    case DateTime.saturday:
      return 'gozosos';
    case DateTime.tuesday:
    case DateTime.friday:
      return 'dolorosos';
    case DateTime.thursday:
      return 'luminosos';
    case DateTime.wednesday:
      return 'gloriosos';
    case DateTime.sunday:
      if (domingosPeloTempo) {
        if (tempo == TempoLiturgico.advento ||
            tempo == TempoLiturgico.natal) {
          return 'gozosos';
        }
        if (tempo == TempoLiturgico.quaresma) return 'dolorosos';
      }
      return 'gloriosos';
    default:
      return 'gloriosos';
  }
}

String nomeGrupo(String grupo) {
  switch (grupo) {
    case 'gozosos':
      return 'Gozosos';
    case 'dolorosos':
      return 'Dolorosos';
    case 'gloriosos':
      return 'Gloriosos';
    case 'luminosos':
      return 'Luminosos';
    default:
      return grupo;
  }
}

String nomeDiaSemana(DateTime data) {
  const nomes = [
    'Segunda-feira',
    'Terça-feira',
    'Quarta-feira',
    'Quinta-feira',
    'Sexta-feira',
    'Sábado',
    'Domingo',
  ];
  return nomes[data.weekday - 1];
}
