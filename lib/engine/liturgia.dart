/// Calendário litúrgico offline.
/// Páscoa pelo algoritmo de Computus (Meeus/Jones/Butcher).
/// Quaresma: Quarta-feira de Cinzas (Páscoa − 46 dias) até o Sábado Santo.
/// Advento: do 1º domingo (4 domingos antes do Natal) até 24/12.
/// Natal: de 25/12 até o Batismo do Senhor (domingo após 6/1; se 6/1
/// cai em domingo, o Batismo é na segunda-feira 7/1).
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

/// Nome completo para o selo da tela inicial ("Tempo Comum", nunca
/// "Tempo Tempo Comum"; "Tempo do Advento", "Tempo da Quaresma"...).
String nomeTempoCompleto(TempoLiturgico t) {
  switch (t) {
    case TempoLiturgico.quaresma:
      return 'Tempo da Quaresma';
    case TempoLiturgico.advento:
      return 'Tempo do Advento';
    case TempoLiturgico.natal:
      return 'Tempo do Natal';
    case TempoLiturgico.pascoa:
      return 'Tempo da Páscoa';
    case TempoLiturgico.triduo:
      return 'Tríduo Pascal';
    case TempoLiturgico.comum:
      return 'Tempo Comum';
  }
}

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
  // Advento: o 4º domingo é o domingo anterior ao Natal — procurar a
  // partir de 24/12 para trás. (A partir de 25/12, quando o Natal cai
  // em domingo ele mesmo era tomado como 4º do Advento e a primeira
  // semana sumia: em 2033 o Advento começa 27/11, não 4/12.)
  var quartoDomingo = DateTime(ano, 12, 24);
  while (quartoDomingo.weekday != DateTime.sunday) {
    quartoDomingo = quartoDomingo.subtract(const Duration(days: 1));
  }
  final inicioAdvento = quartoDomingo.subtract(const Duration(days: 21));
  if (_entre(data, inicioAdvento, DateTime(ano, 12, 24))) {
    return TempoLiturgico.advento;
  }
  // Natal: 25/12 até o Batismo do Senhor do ano seguinte.
  if (_entre(data, DateTime(ano, 12, 25), batismoDoSenhor(ano + 1))) {
    return TempoLiturgico.natal;
  }
  // Janeiro até o Batismo do Senhor do ano corrente.
  if (_entre(data, DateTime(ano, 1, 1), batismoDoSenhor(ano))) {
    return TempoLiturgico.natal;
  }
  return TempoLiturgico.comum;
}

/// Batismo do Senhor: domingo após a Epifania (6/1). Se 6/1 cai em
/// domingo, a festa passa para a segunda-feira 7/1 (ex.: 2030) — não
/// para o domingo seguinte.
DateTime batismoDoSenhor(int ano) {
  final epifania = DateTime(ano, 1, 6);
  if (epifania.weekday == DateTime.sunday) return DateTime(ano, 1, 7);
  var d = DateTime(ano, 1, 7);
  while (d.weekday != DateTime.sunday) {
    d = d.add(const Duration(days: 1));
  }
  return d;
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
