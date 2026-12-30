import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models.dart';
import '../data/repository.dart';

enum ModoOracao { volume, toque, guiado }

String nomeModo(ModoOracao m) {
  switch (m) {
    case ModoOracao.volume:
      return 'Volume';
    case ModoOracao.toque:
      return 'Toque';
    case ModoOracao.guiado:
      return 'Guiado';
  }
}

/// Tipos de oração. Os três primeiros mantêm os índices originais porque o
/// progresso salvo guarda `tipo.index` — novas devoções entram no fim.
enum TipoTerco {
  mariano,
  misericordia,
  livre,
  rosario3,
  rosario4,
  saoMiguel,
  saoJose,
  lagrimas,
  espiritoSanto,
  santaTeresinha,
}

String nomeDevocao(TipoTerco t, String grupo) {
  switch (t) {
    case TipoTerco.mariano:
      return 'Mistérios ${nomeGrupoPt(grupo)}';
    case TipoTerco.misericordia:
      return 'Divina Misericórdia';
    case TipoTerco.livre:
      return 'Terço Livre';
    case TipoTerco.rosario3:
      return 'Rosário completo (3 terços)';
    case TipoTerco.rosario4:
      return 'Rosário completo (4 terços)';
    case TipoTerco.saoMiguel:
      return 'São Miguel Arcanjo';
    case TipoTerco.saoJose:
      return 'São José';
    case TipoTerco.lagrimas:
      return 'Lágrimas de Nossa Senhora';
    case TipoTerco.espiritoSanto:
      return 'Espírito Santo';
    case TipoTerco.santaTeresinha:
      return 'Santa Teresinha';
  }
}

/// Quantos terços a conclusão vale no histórico/sequência.
int tercosDaDevocao(TipoTerco t) {
  switch (t) {
    case TipoTerco.rosario3:
      return 3;
    case TipoTerco.rosario4:
      return 4;
    default:
      return 1;
  }
}

String nomeGrupoPt(String grupo) {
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

/// Gera a lista linear de passos de cada devoção.
/// Estruturas e fontes: assets/data/DEVOCoes_FONTES.md.
List<Passo> _aberturaMariana() {
  final passos = <Passo>[];
  passos.add(
    const Passo(
      fase: 'abertura',
      dezena: 0,
      conta: 0,
      oracaoId: 'sinal_cruz',
      feedback: 'longo',
    ),
  );
  passos.add(
    const Passo(
      fase: 'abertura',
      dezena: 0,
      conta: 0,
      oracaoId: 'oferecimento',
      feedback: 'longo',
    ),
  );
  passos.add(
    const Passo(
      fase: 'abertura',
      dezena: 0,
      conta: 0,
      oracaoId: 'creio',
      feedback: 'longo',
    ),
  );
  passos.add(
    const Passo(
      fase: 'contas_iniciais',
      dezena: 0,
      conta: 0,
      oracaoId: 'pai_nosso',
      feedback: 'longo',
    ),
  );
  const intencoes = ['Fé', 'Esperança', 'Caridade'];
  for (var i = 0; i < 3; i++) {
    passos.add(
      Passo(
        fase: 'contas_iniciais',
        dezena: 0,
        conta: i + 1,
        totalContas: 3,
        oracaoId: 'ave_maria',
        feedback: 'curto',
        tituloExtra: 'Ave-Maria (${intencoes[i]})',
      ),
    );
  }
  passos.add(
    const Passo(
      fase: 'contas_iniciais',
      dezena: 0,
      conta: 0,
      oracaoId: 'gloria',
      feedback: 'longo',
    ),
  );
  return passos;
}

/// As 5 dezenas de um conjunto mariano (12 passos por dezena).
/// [secaoBase] desloca a numeração das barrinhas no Rosário completo.
List<Passo> _dezenasGrupo(
  String grupo, {
  int secaoBase = 0,
  int totalSecoes = 5,
}) {
  final misterios = Repository.instance.misteriosDoGrupo(grupo);
  final passos = <Passo>[];
  for (var d = 0; d < 5; d++) {
    final mist = misterios.length > d ? misterios[d] : null;
    final secao = secaoBase + d + 1;
    passos.add(
      Passo(
        fase: 'dezena',
        dezena: d + 1,
        conta: 0,
        secao: secao,
        totalSecoes: totalSecoes,
        grupo: grupo,
        oracaoId: 'pai_nosso',
        misterioId: mist?.id,
        feedback: 'sino',
        tituloExtra: 'Anúncio do mistério',
      ),
    );
    for (var c = 1; c <= 10; c++) {
      passos.add(
        Passo(
          fase: 'dezena',
          dezena: d + 1,
          conta: c,
          secao: secao,
          totalSecoes: totalSecoes,
          grupo: grupo,
          oracaoId: 'ave_maria',
          misterioId: mist?.id,
          feedback: c == 5 ? 'curto_duplo' : 'curto',
        ),
      );
    }
    passos.add(
      Passo(
        fase: 'dezena',
        dezena: d + 1,
        conta: 0,
        secao: secao,
        totalSecoes: totalSecoes,
        grupo: grupo,
        oracaoId: 'gloria',
        misterioId: mist?.id,
        feedback: 'longo',
        oracoesExtras: const ['o_meu_jesus'],
      ),
    );
  }
  return passos;
}

List<Passo> _encerramentoMariano() => const [
  Passo(
    fase: 'encerramento',
    dezena: 0,
    conta: 0,
    oracaoId: 'infinitas_gracas',
    feedback: 'longo',
  ),
  Passo(
    fase: 'encerramento',
    dezena: 0,
    conta: 0,
    oracaoId: 'salve_rainha',
    feedback: 'longo',
  ),
  Passo(
    fase: 'encerramento',
    dezena: 0,
    conta: 0,
    oracaoId: 'sinal_cruz',
    feedback: 'longo',
  ),
];

/// Terço mariano de um conjunto: 71 passos.
List<Passo> gerarPassosMariano(String grupo) => [
  ..._aberturaMariana(),
  ..._dezenasGrupo(grupo),
  ..._encerramentoMariano(),
];

/// Rosário completo: abertura e encerramento únicos.
/// 3 terços = Gozosos → Dolorosos → Gloriosos (15 mistérios, 191 passos).
/// 4 terços = Gozosos → Luminosos → Dolorosos → Gloriosos (20, 251 passos).
List<Passo> gerarPassosRosario(int tercos) {
  final grupos = tercos == 3
      ? ['gozosos', 'dolorosos', 'gloriosos']
      : ['gozosos', 'luminosos', 'dolorosos', 'gloriosos'];
  final totalSecoes = grupos.length * 5;
  return [
    ..._aberturaMariana(),
    for (var i = 0; i < grupos.length; i++)
      ..._dezenasGrupo(grupos[i], secaoBase: i * 5, totalSecoes: totalSecoes),
    ..._encerramentoMariano(),
  ];
}

/// Divina Misericórdia: 63 passos.
List<Passo> gerarPassosMisericordia() {
  final passos = <Passo>[];
  passos.add(
    const Passo(
      fase: 'abertura',
      dezena: 0,
      conta: 0,
      oracaoId: 'sinal_cruz',
      feedback: 'longo',
    ),
  );
  passos.add(
    const Passo(
      fase: 'abertura',
      dezena: 0,
      conta: 0,
      oracaoId: 'pai_nosso',
      feedback: 'longo',
    ),
  );
  passos.add(
    const Passo(
      fase: 'abertura',
      dezena: 0,
      conta: 0,
      oracaoId: 'ave_maria',
      feedback: 'curto',
    ),
  );
  passos.add(
    const Passo(
      fase: 'abertura',
      dezena: 0,
      conta: 0,
      oracaoId: 'creio',
      feedback: 'longo',
    ),
  );
  for (var d = 1; d <= 5; d++) {
    passos.add(
      Passo(
        fase: 'dezena',
        dezena: d,
        conta: 0,
        secao: d,
        totalSecoes: 5,
        oracaoId: 'eterno_pai',
        feedback: 'longo',
      ),
    );
    for (var c = 1; c <= 10; c++) {
      passos.add(
        Passo(
          fase: 'dezena',
          dezena: d,
          conta: c,
          secao: d,
          totalSecoes: 5,
          oracaoId: 'pela_dolorosa_paixao',
          feedback: c == 5 ? 'curto_duplo' : 'curto',
        ),
      );
    }
  }
  for (var i = 0; i < 3; i++) {
    passos.add(
      Passo(
        fase: 'encerramento',
        dezena: 0,
        conta: 0,
        oracaoId: 'deus_santo',
        feedback: 'longo',
        tituloExtra: 'Deus Santo (${i + 1}/3)',
      ),
    );
  }
  passos.add(
    const Passo(
      fase: 'encerramento',
      dezena: 0,
      conta: 0,
      oracaoId: 'sinal_cruz',
      feedback: 'longo',
    ),
  );
  return passos;
}

/// São Miguel Arcanjo — Coroa Angélica: 53 passos.
/// Abertura (Sinal + "Deus, vinde" com Glória), 9 saudações aos coros
/// (invocação + Pai-Nosso + 3 Ave-Marias), 4 Pai-Nossos finais
/// (Miguel, Gabriel, Rafael, Anjo da Guarda), oração final e Sinal.
List<Passo> gerarPassosSaoMiguel() {
  const coros = [
    'serafins',
    'querubins',
    'tronos',
    'dominacoes',
    'potestades',
    'virtudes',
    'principados',
    'arcanjos',
    'anjos',
  ];
  const nomes = [
    'Serafins',
    'Querubins',
    'Tronos',
    'Dominações',
    'Potestades',
    'Virtudes',
    'Principados',
    'Arcanjos',
    'Anjos',
  ];
  final passos = <Passo>[
    const Passo(
      fase: 'abertura',
      dezena: 0,
      conta: 0,
      oracaoId: 'sinal_cruz',
      feedback: 'longo',
    ),
    const Passo(
      fase: 'abertura',
      dezena: 0,
      conta: 0,
      oracaoId: 'deus_vinde',
      feedback: 'longo',
      oracoesExtras: ['gloria'],
    ),
  ];
  for (var i = 0; i < 9; i++) {
    passos.add(
      Passo(
        fase: 'dezena',
        dezena: i + 1,
        conta: 0,
        secao: i + 1,
        totalSecoes: 9,
        oracaoId: 'miguel_${coros[i]}',
        misterioId: 'sao_miguel',
        feedback: 'sino',
        tituloExtra: '${i + 1}ª saudação — ${nomes[i]}',
      ),
    );
    passos.add(
      Passo(
        fase: 'dezena',
        dezena: i + 1,
        conta: 0,
        secao: i + 1,
        totalSecoes: 9,
        oracaoId: 'pai_nosso',
        misterioId: 'sao_miguel',
        feedback: 'longo',
      ),
    );
    for (var c = 1; c <= 3; c++) {
      passos.add(
        Passo(
          fase: 'dezena',
          dezena: i + 1,
          conta: c,
          totalContas: 3,
          secao: i + 1,
          totalSecoes: 9,
          oracaoId: 'ave_maria',
          misterioId: 'sao_miguel',
          feedback: 'curto',
        ),
      );
    }
  }
  const finais = [
    'São Miguel Arcanjo',
    'São Gabriel Arcanjo',
    'São Rafael Arcanjo',
    'Anjo da Guarda',
  ];
  for (final quem in finais) {
    passos.add(
      Passo(
        fase: 'encerramento',
        dezena: 0,
        conta: 0,
        oracaoId: 'pai_nosso',
        feedback: 'longo',
        tituloExtra: 'Pai-Nosso em honra de $quem',
      ),
    );
  }
  passos.add(
    const Passo(
      fase: 'encerramento',
      dezena: 0,
      conta: 0,
      oracaoId: 'miguel_oracao_final',
      feedback: 'longo',
    ),
  );
  passos.add(
    const Passo(
      fase: 'encerramento',
      dezena: 0,
      conta: 0,
      oracaoId: 'sinal_cruz',
      feedback: 'longo',
    ),
  );
  return passos;
}

/// São José: 70 passos. Estrutura do terço comum, 5 mistérios da vida de
/// São José, conta grande "Meu glorioso São José...", 10× "São José,
/// valei-me!", Glória; encerramento com o "Oremos" e o Sinal.
List<Passo> gerarPassosSaoJose() {
  const misterios = [
    '1º Mistério — A aceitação do chamado de Deus (Mt 1,19-21)',
    '2º Mistério — O acolhimento de Maria e Jesus (Mt 1,24-25)',
    '3º Mistério — A fuga para o Egito (Mt 2,13-14)',
    '4º Mistério — O retorno do Egito (Mt 2,19-20)',
    '5º Mistério — A vida em Nazaré (Mt 2,22-23)',
  ];
  final passos = <Passo>[
    const Passo(
      fase: 'abertura',
      dezena: 0,
      conta: 0,
      oracaoId: 'sinal_cruz',
      feedback: 'longo',
    ),
    const Passo(
      fase: 'abertura',
      dezena: 0,
      conta: 0,
      oracaoId: 'oferecimento_jose',
      feedback: 'longo',
    ),
    const Passo(
      fase: 'abertura',
      dezena: 0,
      conta: 0,
      oracaoId: 'creio',
      feedback: 'longo',
    ),
    const Passo(
      fase: 'contas_iniciais',
      dezena: 0,
      conta: 0,
      oracaoId: 'pai_nosso',
      feedback: 'longo',
    ),
  ];
  const intencoes = ['Fé', 'Esperança', 'Caridade'];
  for (var i = 0; i < 3; i++) {
    passos.add(
      Passo(
        fase: 'contas_iniciais',
        dezena: 0,
        conta: i + 1,
        totalContas: 3,
        oracaoId: 'ave_maria',
        feedback: 'curto',
        tituloExtra: 'Ave-Maria (${intencoes[i]})',
      ),
    );
  }
  passos.add(
    const Passo(
      fase: 'contas_iniciais',
      dezena: 0,
      conta: 0,
      oracaoId: 'gloria',
      feedback: 'longo',
    ),
  );
  for (var d = 1; d <= 5; d++) {
    passos.add(
      Passo(
        fase: 'dezena',
        dezena: d,
        conta: 0,
        secao: d,
        totalSecoes: 5,
        oracaoId: 'meu_glorioso_jose',
        misterioId: 'gozosos_3',
        feedback: 'sino',
        tituloExtra: misterios[d - 1],
      ),
    );
    for (var c = 1; c <= 10; c++) {
      passos.add(
        Passo(
          fase: 'dezena',
          dezena: d,
          conta: c,
          secao: d,
          totalSecoes: 5,
          oracaoId: 'jose_valei_me',
          misterioId: 'gozosos_3',
          feedback: c == 5 ? 'curto_duplo' : 'curto',
        ),
      );
    }
    passos.add(
      Passo(
        fase: 'dezena',
        dezena: d,
        conta: 0,
        secao: d,
        totalSecoes: 5,
        oracaoId: 'gloria',
        misterioId: 'gozosos_3',
        feedback: 'longo',
        oracoesExtras: const ['jose_rogai'],
      ),
    );
  }
  passos.add(
    const Passo(
      fase: 'encerramento',
      dezena: 0,
      conta: 0,
      oracaoId: 'oremos_jose',
      feedback: 'longo',
    ),
  );
  passos.add(
    const Passo(
      fase: 'encerramento',
      dezena: 0,
      conta: 0,
      oracaoId: 'sinal_cruz',
      feedback: 'longo',
    ),
  );
  return passos;
}

/// Lágrimas de Nossa Senhora — Coroa das Lágrimas: 63 passos.
/// Sinal + oração inicial; 7 grupos (Sete Dores) de conta grande + 7 contas
/// pequenas; 3 vezes a invocação grande; oração final e Sinal.
List<Passo> gerarPassosLagrimas() {
  // Pintura do acervo para cada dor (chave curta de imagem: não é um
  // mistério mariano, então a tela segue sendo a da devoção).
  const pinturas = ['goz_4', 'goz_3', 'goz_5', 'dol_4', 'dol_5', 'dol_5', 'dol_5'];
  const dores = [
    '1ª Dor — A profecia de Simeão',
    '2ª Dor — A fuga para o Egito',
    '3ª Dor — A perda do Menino Jesus por três dias',
    '4ª Dor — O encontro com Jesus carregando a Cruz',
    '5ª Dor — A crucificação e morte de Jesus',
    '6ª Dor — Maria recebe Jesus descido da Cruz',
    '7ª Dor — Maria acompanha Jesus à sepultura',
  ];
  final passos = <Passo>[
    const Passo(
      fase: 'abertura',
      dezena: 0,
      conta: 0,
      oracaoId: 'sinal_cruz',
      feedback: 'longo',
    ),
    const Passo(
      fase: 'abertura',
      dezena: 0,
      conta: 0,
      oracaoId: 'lagrimas_inicial',
      feedback: 'longo',
    ),
  ];
  for (var d = 1; d <= 7; d++) {
    passos.add(
      Passo(
        fase: 'dezena',
        dezena: d,
        conta: 0,
        secao: d,
        totalSecoes: 7,
        oracaoId: 'lagrimas_grande',
        misterioId: pinturas[d - 1],
        feedback: 'sino',
        tituloExtra: dores[d - 1],
      ),
    );
    for (var c = 1; c <= 7; c++) {
      passos.add(
        Passo(
          fase: 'dezena',
          dezena: d,
          conta: c,
          totalContas: 7,
          secao: d,
          totalSecoes: 7,
          oracaoId: 'lagrimas_pequena',
          misterioId: pinturas[d - 1],
          feedback: c == 4 ? 'curto_duplo' : 'curto',
        ),
      );
    }
  }
  for (var i = 0; i < 3; i++) {
    passos.add(
      Passo(
        fase: 'encerramento',
        dezena: 0,
        conta: 0,
        oracaoId: 'lagrimas_grande',
        feedback: 'longo',
        tituloExtra: 'Vede, ó Jesus (${i + 1}/3)',
      ),
    );
  }
  passos.add(
    const Passo(
      fase: 'encerramento',
      dezena: 0,
      conta: 0,
      oracaoId: 'lagrimas_final',
      feedback: 'longo',
    ),
  );
  passos.add(
    const Passo(
      fase: 'encerramento',
      dezena: 0,
      conta: 0,
      oracaoId: 'sinal_cruz',
      feedback: 'longo',
    ),
  );
  return passos;
}

/// Espírito Santo — terço dos 7 dons: 67 passos.
/// Sinal, Creio, Pai-Nosso, 3 Ave-Marias, Glória; 7 mistérios (um por dom,
/// ordem de Is 11,2) com invocação do dom + 7× "Vinde, Espírito Santo";
/// 3 Glórias finais e Sinal.
List<Passo> gerarPassosEspiritoSanto() {
  const dons = [
    'sabedoria',
    'entendimento',
    'conselho',
    'fortaleza',
    'ciencia',
    'piedade',
    'temor',
  ];
  const nomes = [
    'Sabedoria',
    'Entendimento',
    'Conselho',
    'Fortaleza',
    'Ciência',
    'Piedade',
    'Temor de Deus',
  ];
  final passos = <Passo>[
    const Passo(
      fase: 'abertura',
      dezena: 0,
      conta: 0,
      oracaoId: 'sinal_cruz',
      feedback: 'longo',
    ),
    const Passo(
      fase: 'abertura',
      dezena: 0,
      conta: 0,
      oracaoId: 'creio',
      feedback: 'longo',
    ),
    const Passo(
      fase: 'contas_iniciais',
      dezena: 0,
      conta: 0,
      oracaoId: 'pai_nosso',
      feedback: 'longo',
    ),
  ];
  const intencoes = ['Fé', 'Esperança', 'Caridade'];
  for (var i = 0; i < 3; i++) {
    passos.add(
      Passo(
        fase: 'contas_iniciais',
        dezena: 0,
        conta: i + 1,
        totalContas: 3,
        oracaoId: 'ave_maria',
        feedback: 'curto',
        tituloExtra: 'Ave-Maria (${intencoes[i]})',
      ),
    );
  }
  passos.add(
    const Passo(
      fase: 'contas_iniciais',
      dezena: 0,
      conta: 0,
      oracaoId: 'gloria',
      feedback: 'longo',
    ),
  );
  for (var d = 1; d <= 7; d++) {
    passos.add(
      Passo(
        fase: 'dezena',
        dezena: d,
        conta: 0,
        secao: d,
        totalSecoes: 7,
        oracaoId: 'espirito_${dons[d - 1]}',
        misterioId: 'gloriosos_3',
        feedback: 'sino',
        tituloExtra: 'º Mistério — Dom da ${nomes[d - 1]}'
            .replaceFirst('Dom da Temor', 'Dom do Temor')
            .replaceFirst('Dom da Entendimento', 'Dom do Entendimento')
            .replaceFirst('Dom da Conselho', 'Dom do Conselho'),
      ),
    );
    for (var c = 1; c <= 7; c++) {
      passos.add(
        Passo(
          fase: 'dezena',
          dezena: d,
          conta: c,
          totalContas: 7,
          secao: d,
          totalSecoes: 7,
          oracaoId: 'vinde_espirito',
          misterioId: 'gloriosos_3',
          feedback: c == 4 ? 'curto_duplo' : 'curto',
        ),
      );
    }
  }
  for (var i = 0; i < 3; i++) {
    passos.add(
      Passo(
        fase: 'encerramento',
        dezena: 0,
        conta: 0,
        oracaoId: 'gloria',
        feedback: 'longo',
        tituloExtra: 'Glória ao Pai (${i + 1}/3)',
      ),
    );
  }
  passos.add(
    const Passo(
      fase: 'encerramento',
      dezena: 0,
      conta: 0,
      oracaoId: 'sinal_cruz',
      feedback: 'longo',
    ),
  );
  return passos;
}

/// Santa Teresinha — terço das 24 Glórias: 29 passos.
/// Sinal + oração à Santíssima Trindade; 24 Glórias (um por ano de vida da
/// santa) com a jaculatória; Pai-Nosso, Ave-Maria e Sinal.
List<Passo> gerarPassosSantaTeresinha() {
  final passos = <Passo>[
    const Passo(
      fase: 'abertura',
      dezena: 0,
      conta: 0,
      oracaoId: 'sinal_cruz',
      feedback: 'longo',
    ),
    const Passo(
      fase: 'abertura',
      dezena: 0,
      conta: 0,
      oracaoId: 'teresinha_inicial',
      feedback: 'longo',
    ),
  ];
  for (var c = 1; c <= 24; c++) {
    passos.add(
      Passo(
        fase: 'dezena',
        dezena: 1,
        conta: c,
        totalContas: 24,
        secao: c,
        totalSecoes: 24,
        oracaoId: 'gloria',
        misterioId: 'santa_teresinha',
        feedback: c % 6 == 0 ? 'curto_duplo' : 'curto',
        tituloExtra: 'Glória $c de 24',
        oracoesExtras: const ['teresinha_rogai'],
      ),
    );
  }
  passos.add(
    const Passo(
      fase: 'encerramento',
      dezena: 0,
      conta: 0,
      oracaoId: 'pai_nosso',
      feedback: 'longo',
    ),
  );
  passos.add(
    const Passo(
      fase: 'encerramento',
      dezena: 0,
      conta: 0,
      oracaoId: 'ave_maria',
      feedback: 'curto',
    ),
  );
  passos.add(
    const Passo(
      fase: 'encerramento',
      dezena: 0,
      conta: 0,
      oracaoId: 'sinal_cruz',
      feedback: 'longo',
    ),
  );
  return passos;
}

/// Gera os passos de qualquer tipo (ponto único usado pelo controller,
/// pela descrição de progresso e pelos testes).
List<Passo> gerarPassos(TipoTerco tipo, String grupo, {int livreTotal = 50}) {
  switch (tipo) {
    case TipoTerco.mariano:
      return gerarPassosMariano(grupo);
    case TipoTerco.misericordia:
      return gerarPassosMisericordia();
    case TipoTerco.rosario3:
      return gerarPassosRosario(3);
    case TipoTerco.rosario4:
      return gerarPassosRosario(4);
    case TipoTerco.saoMiguel:
      return gerarPassosSaoMiguel();
    case TipoTerco.saoJose:
      return gerarPassosSaoJose();
    case TipoTerco.lagrimas:
      return gerarPassosLagrimas();
    case TipoTerco.espiritoSanto:
      return gerarPassosEspiritoSanto();
    case TipoTerco.santaTeresinha:
      return gerarPassosSantaTeresinha();
    case TipoTerco.livre:
      return List.generate(
        livreTotal,
        (i) => Passo(
          fase: 'dezena',
          dezena: (i ~/ 10) + 1,
          conta: (i % 10) + 1,
          secao: (i ~/ 10) + 1,
          totalSecoes: (livreTotal + 9) ~/ 10,
          oracaoId: 'livre',
          feedback: (i % 10 == 9) ? 'longo' : 'curto',
          tituloExtra: 'Conta ${i + 1}',
        ),
      );
  }
}

/// Descrição de onde a oração parou, para o cartão "Continuar".
String descricaoOndeParou(
  TipoTerco tipo,
  String grupo,
  int indice, {
  int livreTotal = 50,
}) {
  final passos = gerarPassos(tipo, grupo, livreTotal: livreTotal);
  if (passos.isEmpty) return '';
  final i = indice.clamp(0, passos.length - 1);
  final p = passos[i];
  final faltam = passos.length - i;
  final partes = <String>[nomeDevocao(tipo, grupo)];
  if ((tipo == TipoTerco.rosario3 || tipo == TipoTerco.rosario4) &&
      p.grupo != null) {
    final tercos = tipo == TipoTerco.rosario3 ? 3 : 4;
    final ordem = tercos == 3
        ? ['gozosos', 'dolorosos', 'gloriosos']
        : ['gozosos', 'luminosos', 'dolorosos', 'gloriosos'];
    partes.add(
      '${ordem.indexOf(p.grupo!) + 1}º terço · Mistérios ${nomeGrupoPt(p.grupo!)}',
    );
  }
  if (p.secao > 0 && p.totalSecoes > 0) {
    final rotulo = switch (tipo) {
      TipoTerco.saoMiguel => 'saudação',
      TipoTerco.lagrimas => 'dor',
      TipoTerco.espiritoSanto => 'dom',
      TipoTerco.santaTeresinha => 'Glória',
      _ => 'mistério',
    };
    partes.add('${p.secao}º $rotulo de ${p.totalSecoes}');
  }
  if (p.conta > 0) partes.add('conta ${p.conta} de ${p.totalContas}');
  partes.add('faltam $faltam passos');
  return partes.join(' · ');
}

/// Uma devoção do catálogo (tela Devoções e "Minhas devoções").
class DevocaoInfo {
  final String id;
  final TipoTerco tipo;
  final String nome;
  final String subtitulo;
  final String categoria;
  final int minutos;
  final String estrutura; // texto do detalhe
  const DevocaoInfo({
    required this.id,
    required this.tipo,
    required this.nome,
    required this.subtitulo,
    required this.categoria,
    required this.minutos,
    required this.estrutura,
  });
  int get passos => gerarPassos(tipo, 'gozosos').length;
}

const catalogoDevocoes = <DevocaoInfo>[
  DevocaoInfo(
    id: 'misericordia',
    tipo: TipoTerco.misericordia,
    nome: 'Divina Misericórdia',
    subtitulo: '63 passos · ± 15 min',
    categoria: 'Misericórdia e Paixão',
    minutos: 15,
    estrutura:
        'Abertura com Pai-Nosso, Ave-Maria e Creio. Cinco dezenas: "Eterno Pai" '
        'e dez vezes "Pela sua dolorosa Paixão, tende misericórdia de nós e do '
        'mundo inteiro". Encerramento com três vezes "Deus Santo, Deus Forte, '
        'Deus Imortal".',
  ),
  DevocaoInfo(
    id: 'lagrimas',
    tipo: TipoTerco.lagrimas,
    nome: 'Lágrimas de Nossa Senhora',
    subtitulo: '7 dores · ± 12 min',
    categoria: 'Misericórdia e Paixão',
    minutos: 12,
    estrutura:
        'Coroa das Lágrimas (Irmã Amália, Campinas). Oração inicial diante de '
        'Jesus Crucificado e sete grupos, um por cada Dor de Maria: na conta '
        'grande, "Vede, ó Jesus, que são as lágrimas daquela que mais vos amou '
        'na Terra"; nas sete contas pequenas, "Meu Jesus, ouvi os nossos rogos, '
        'pelas lágrimas de vossa Mãe Santíssima". No fim, a invocação grande '
        'três vezes e a oração final.',
  ),
  DevocaoInfo(
    id: 'sao_miguel',
    tipo: TipoTerco.saoMiguel,
    nome: 'São Miguel Arcanjo',
    subtitulo: 'Coroa Angélica · 9 coros · ± 15 min',
    categoria: 'Anjos e santos',
    minutos: 15,
    estrutura:
        'Coroa Angélica: abertura "Deus, vinde em meu auxílio" com o Glória; '
        'nove saudações aos coros dos anjos — Serafins, Querubins, Tronos, '
        'Dominações, Potestades, Virtudes, Principados, Arcanjos e Anjos — '
        'cada uma com a sua invocação, um Pai-Nosso e três Ave-Marias. '
        'Encerramento com quatro Pai-Nossos: São Miguel, São Gabriel, São '
        'Rafael e o Anjo da Guarda, e a oração final.',
  ),
  DevocaoInfo(
    id: 'sao_jose',
    tipo: TipoTerco.saoJose,
    nome: 'São José',
    subtitulo: '5 mistérios · ± 15 min',
    categoria: 'Anjos e santos',
    minutos: 15,
    estrutura:
        'Estrutura do terço comum, meditando cinco mistérios da vida de São '
        'José no Evangelho de Mateus. Na conta grande: "Meu glorioso São José, '
        'nas vossas maiores aflições e tribulações, não vos valeu o anjo do '
        'Senhor? Valei-me, São José!"; nas dez contas pequenas: "São José, '
        'valei-me!". Encerramento com o "Oremos" a São José.',
  ),
  DevocaoInfo(
    id: 'santa_teresinha',
    tipo: TipoTerco.santaTeresinha,
    nome: 'Santa Teresinha',
    subtitulo: '24 Glórias · ± 5 min',
    categoria: 'Anjos e santos',
    minutos: 5,
    estrutura:
        'Terço das 24 Glórias: oração à Santíssima Trindade agradecendo os 24 '
        'anos de Santa Teresinha na Terra e pedindo uma graça; 24 Glórias ao '
        'Pai, um por ano de vida da santa, cada um com "Santa Teresinha do '
        'Menino Jesus e da Sagrada Face, rogai por nós". Encerramento com '
        'Pai-Nosso e Ave-Maria.',
  ),
  DevocaoInfo(
    id: 'espirito_santo',
    tipo: TipoTerco.espiritoSanto,
    nome: 'Espírito Santo',
    subtitulo: '7 dons · ± 12 min',
    categoria: 'Espírito Santo',
    minutos: 12,
    estrutura:
        'Terço dos sete dons: abertura com Creio, Pai-Nosso, três Ave-Marias e '
        'Glória; sete mistérios, um por dom — Sabedoria, Entendimento, '
        'Conselho, Fortaleza, Ciência, Piedade e Temor de Deus — cada um com a '
        'invocação do dom e sete vezes "Vinde, Espírito Santo, e enchei o '
        'coração dos vossos fiéis". Encerramento com três Glórias.',
  ),
  DevocaoInfo(
    id: 'livre',
    tipo: TipoTerco.livre,
    nome: 'Terço Livre',
    subtitulo: 'Contador 1–N',
    categoria: 'Espírito Santo',
    minutos: 0,
    estrutura:
        'Contador livre de contas para a sua oração pessoal, no número que '
        'você escolher nos Ajustes.',
  ),
];

DevocaoInfo? devocaoPorId(String id) {
  for (final d in catalogoDevocoes) {
    if (d.id == id) return d;
  }
  return null;
}

class HistoricoItem {
  final DateTime data;
  final String devocao;
  final int duracaoSegundos; // 0 quando manual (sem duração inventada)
  final int tercos; // Rosário completo vale 3 ou 4
  final bool manual; // marcado à mão: rezou fora do app
  HistoricoItem({
    required this.data,
    required this.devocao,
    required this.duracaoSegundos,
    this.tercos = 1,
    this.manual = false,
  });
  Map<String, dynamic> toJson() => {
    'data': data.toIso8601String(),
    'devocao': devocao,
    'duracaoSegundos': duracaoSegundos,
    'tercos': tercos,
    'manual': manual,
  };
  factory HistoricoItem.fromJson(Map<String, dynamic> j) => HistoricoItem(
    data: DateTime.parse(j['data'] as String),
    devocao: j['devocao'] as String,
    duracaoSegundos: (j['duracaoSegundos'] as num?)?.toInt() ?? 0,
    tercos: (j['tercos'] as num?)?.toInt() ?? 1,
    // JSON antigo (anterior) não tem o campo: não é manual.
    manual: j['manual'] as bool? ?? false,
  );
}

/// Configurações persistentes (SharedPreferences).
class Settings extends ChangeNotifier {
  static final Settings instance = Settings._();
  Settings._();

  ModoOracao modoPadrao = ModoOracao.volume;
  bool vibracao = true;
  bool sons = true;
  int ritmoSegundos = 18; // modo guiado, 8..40
  double velocidadeNaracao = 1.0;
  bool narracao = false;
  bool domingosPeloTempo = true;
  int tema = 0; // 0 Pergaminho, 1 Azul Mariano, 2 Noite
  int tamanhoTexto = 1; // 0 pequeno, 1 normal, 2 grande
  bool incluirMinhasImagens = false; // fotos do usuário na rotação
  bool meditacaoMontfort = true; // ponto de meditação em cada conta
  bool mostrarPinturas = true; // pinturas durante a oração
  bool lerMeditacaoGuiado = false; // narração lê o ponto antes da conta
  bool alertaBateriaMostrado = false; // alerta de isenção: só na 1ª oração
  bool notificacaoPedida = false; // permissão de notificação: pedir 1 vez
  int tercoLivreN = 50;
  List<String> favoritas = ['misericordia', 'sao_miguel', 'sao_jose'];
  Map<String, int> modosPorDevocao = {}; // id da devoção -> ModoOracao.index
  List<String> diasRezados = []; // 'yyyy-MM-dd'
  List<HistoricoItem> historico = [];

  SharedPreferences? _prefs;

  /// Histórico/dias salvos não puderam ser lidos (corrompido ou de
  /// versão futura): o _save NÃO grava por cima, para não apagar o
  /// registro real com lista vazia ao mexer em qualquer ajuste.
  bool _historicoIlegivel = false;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final p = _prefs!;
    // Leitura defensiva: tipo errado ou índice fora da faixa (dado
    // corrompido/versão futura) cai no padrão, nunca estoura a abertura.
    int inteiro(String chave, int padrao, int min, int max) {
      final v = p.get(chave);
      if (v is! num) return padrao;
      return v.toInt().clamp(min, max);
    }

    bool booleano(String chave, bool padrao) {
      final v = p.get(chave);
      return v is bool ? v : padrao;
    }

    modoPadrao =
        ModoOracao.values[inteiro('modoPadrao', 0, 0, ModoOracao.values.length - 1)];
    vibracao = booleano('vibracao', true);
    sons = booleano('sons', true);
    ritmoSegundos = inteiro('ritmoSegundos', 18, 8, 40);
    final vel = p.get('velocidadeNaracao');
    velocidadeNaracao = vel is num ? vel.toDouble().clamp(0.5, 2.0) : 1.0;
    narracao = booleano('narracao', false);
    domingosPeloTempo = booleano('domingosPeloTempo', true);
    tema = inteiro('tema', 0, 0, 2);
    tamanhoTexto = inteiro('tamanhoTexto', 1, 0, 2);
    incluirMinhasImagens = booleano('incluirMinhasImagens', false);
    meditacaoMontfort = booleano('meditacaoMontfort', true);
    mostrarPinturas = booleano('mostrarPinturas', true);
    lerMeditacaoGuiado = booleano('lerMeditacaoGuiado', false);
    alertaBateriaMostrado = booleano('alertaBateriaMostrado', false);
    notificacaoPedida = booleano('notificacaoPedida', false);
    tercoLivreN = inteiro('tercoLivreN', 50, 1, 500);
    final fav = p.get('favoritas');
    favoritas = fav is List
        ? fav.whereType<String>().toList()
        : ['misericordia', 'sao_miguel', 'sao_jose'];
    final modos = p.get('modosPorDevocao');
    if (modos is String) {
      try {
        modosPorDevocao = (jsonDecode(modos) as Map<String, dynamic>).map(
          (k, v) => MapEntry(
            k,
            v is num
                ? v.toInt().clamp(0, ModoOracao.values.length - 1)
                : 0,
          ),
        );
      } catch (_) {}
    }
    final dias = p.get('diasRezados');
    diasRezados = dias is List
        ? dias
              .whereType<String>()
              .where((s) => DateTime.tryParse(s) != null)
              .toList()
        : [];
    final hist = p.get('historico');
    _historicoIlegivel = false;
    if (hist is String) {
      try {
        historico = (jsonDecode(hist) as List)
            .map((e) => HistoricoItem.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _historicoIlegivel = true;
      }
    } else if (hist != null) {
      _historicoIlegivel = true;
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final p = _prefs;
    if (p == null) return;
    await p.setInt('modoPadrao', modoPadrao.index);
    await p.setBool('vibracao', vibracao);
    await p.setBool('sons', sons);
    await p.setInt('ritmoSegundos', ritmoSegundos);
    await p.setDouble('velocidadeNaracao', velocidadeNaracao);
    await p.setBool('narracao', narracao);
    await p.setBool('domingosPeloTempo', domingosPeloTempo);
    await p.setInt('tema', tema);
    await p.setInt('tamanhoTexto', tamanhoTexto);
    await p.setBool('incluirMinhasImagens', incluirMinhasImagens);
    await p.setBool('meditacaoMontfort', meditacaoMontfort);
    await p.setBool('mostrarPinturas', mostrarPinturas);
    await p.setBool('lerMeditacaoGuiado', lerMeditacaoGuiado);
    await p.setBool('alertaBateriaMostrado', alertaBateriaMostrado);
    await p.setBool('notificacaoPedida', notificacaoPedida);
    await p.setInt('tercoLivreN', tercoLivreN);
    await p.setStringList('favoritas', favoritas);
    await p.setString('modosPorDevocao', jsonEncode(modosPorDevocao));
    // Histórico ilegível na carga: preserva o que está gravado em vez
    // de sobrescrever com vazio (ver _historicoIlegivel).
    if (!_historicoIlegivel) {
      await p.setStringList('diasRezados', diasRezados);
      await p.setString(
        'historico',
        jsonEncode(historico.map((e) => e.toJson()).toList()),
      );
    }
  }

  Future<void> update(void Function() fn) async {
    fn();
    notifyListeners();
    await _save();
  }

  int get sequenciaDias {
    if (diasRezados.isEmpty) return 0;
    final dias =
        diasRezados
            .map((s) => DateTime.tryParse(s))
            .whereType<DateTime>()
            .map((d) => DateTime(d.year, d.month, d.day))
            .toSet()
            .toList()
          ..sort();
    if (dias.isEmpty) return 0;
    var seq = 1;
    for (var i = dias.length - 1; i > 0; i--) {
      if (dias[i].difference(dias[i - 1]).inDays == 1) {
        seq++;
      } else {
        break;
      }
    }
    // Só conta se o último dia for hoje ou ontem.
    final hoje = DateTime.now();
    final hojeD = DateTime(hoje.year, hoje.month, hoje.day);
    if (dias.last != hojeD &&
        dias.last != hojeD.subtract(const Duration(days: 1))) {
      return 0;
    }
    return seq;
  }

  bool rezouNoDia(DateTime dia) {
    final chave = _chaveDia(dia);
    return diasRezados.contains(chave);
  }

  static String _chaveDia(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  int get totalTercos => historico.fold(0, (soma, h) => soma + h.tercos);

  bool ehFavorita(String id) => favoritas.contains(id);

  Future<void> alternarFavorita(String id) async {
    await update(() {
      if (favoritas.contains(id)) {
        favoritas.remove(id);
      } else {
        favoritas.add(id);
      }
    });
  }

  /// Último modo usado nesta devoção (ou o modo padrão).
  ModoOracao modoDaDevocao(String id) {
    final i = modosPorDevocao[id];
    if (i == null || i < 0 || i >= ModoOracao.values.length) {
      return modoPadrao;
    }
    return ModoOracao.values[i];
  }

  Future<void> lembrarModo(String id, ModoOracao modo) async {
    await update(() => modosPorDevocao[id] = modo.index);
  }

  Future<void> registrarConclusao({
    required DateTime inicio,
    required String devocao,
    int tercos = 1,
  }) async {
    final duracao = DateTime.now().difference(inicio).inSeconds;
    historico.add(
      HistoricoItem(
        data: inicio,
        devocao: devocao,
        duracaoSegundos: duracao,
        tercos: tercos,
      ),
    );
    final chave = _chaveDia(inicio);
    if (!diasRezados.contains(chave)) diasRezados.add(chave);
    notifyListeners();
    await _save();
  }

  /// Já existe marcação manual desta devoção neste dia? (aviso de
  /// duplicada antes de marcar de novo)
  bool jaMarcouManual({required String devocao, required DateTime dia}) {
    return historico.any(
      (h) =>
          h.manual &&
          h.devocao == devocao &&
          h.data.year == dia.year &&
          h.data.month == dia.month &&
          h.data.day == dia.day,
    );
  }

  /// Marca que rezou fora do app: entra no histórico, conta
  /// para a sequência e para o total igual a uma conclusão pelo app,
  /// sem duração inventada. [dia] é hoje ou ontem.
  Future<HistoricoItem> registrarManual({
    required String devocao,
    required DateTime dia,
    int tercos = 1,
  }) async {
    final agora = DateTime.now();
    final ehHoje =
        dia.year == agora.year && dia.month == agora.month && dia.day == agora.day;
    final item = HistoricoItem(
      // Hoje: hora real da marcação. Ontem: meio-dia (sem inventar hora
      // e longe da virada do dia).
      data: ehHoje ? agora : DateTime(dia.year, dia.month, dia.day, 12),
      devocao: devocao,
      duracaoSegundos: 0,
      tercos: tercos,
      manual: true,
    );
    historico.add(item);
    final chave = _chaveDia(item.data);
    if (!diasRezados.contains(chave)) diasRezados.add(chave);
    notifyListeners();
    await _save();
    return item;
  }

  /// Apaga um lançamento do histórico (desfazer marcação manual).
  /// O dia só sai da sequência se nenhum outro lançamento restar nele.
  Future<void> removerHistoricoItem(HistoricoItem item) async {
    historico.remove(item);
    final restaNoDia = historico.any(
      (h) =>
          h.data.year == item.data.year &&
          h.data.month == item.data.month &&
          h.data.day == item.data.day,
    );
    if (!restaNoDia) diasRezados.remove(_chaveDia(item.data));
    notifyListeners();
    await _save();
  }

  /// Recoloca um lançamento apagado (desfazer do apagar no Histórico).
  Future<void> restaurarHistoricoItem(HistoricoItem item) async {
    historico.add(item);
    final chave = _chaveDia(item.data);
    if (!diasRezados.contains(chave)) diasRezados.add(chave);
    notifyListeners();
    await _save();
  }

  /// Embaralha as imagens 2 e 3 de cada mistério (a 1ª é fixa).
  /// Retorna a ordem de índices por mistério para este terço.
  Map<String, List<int>> sortearOrdemImagens() {
    final rnd = Random();
    final ordem = <String, List<int>>{};
    for (final entry in Repository.instance.imagensPorMisterio.entries) {
      final n = entry.value.length;
      if (n <= 1) {
        ordem[entry.key] = List.generate(n, (i) => i);
      } else {
        final resto = List.generate(n - 1, (i) => i + 1)..shuffle(rnd);
        ordem[entry.key] = [0, ...resto];
      }
    }
    return ordem;
  }
}

/// Posição da imagem na dezena: Ave-Maria [conta] (1..10) → imagem
/// conta-1 quando há 10 imagens; com menos imagens, distribui as
/// Ave-Marias proporcionalmente. Conta 0 (anúncio/Glória) → imagem 1.
int posicaoImagem(int conta, int totalImagens) {
  if (conta <= 1 || totalImagens <= 1) return 0;
  if (totalImagens >= 10) return (conta - 1).clamp(0, totalImagens - 1);
  return ((conta - 1) * totalImagens ~/ 10).clamp(0, totalImagens - 1);
}

/// Controlador da sessão de oração em curso.
class TercoController extends ChangeNotifier {
  static final TercoController instance = TercoController._();
  TercoController._();

  TipoTerco tipo = TipoTerco.mariano;
  String grupo = 'luminosos';
  ModoOracao modo = ModoOracao.volume;
  List<Passo> passos = [];
  int indice = 0;
  DateTime inicio = DateTime.now();
  bool ativo = false;
  bool bolso = false;
  bool tv = false; // Modo TV: apresentação horizontal em tela cheia
  bool pausado = false; // modo guiado
  /// Pausa natural entre terços do Rosário completo: ao fim de um conjunto,
  /// o app espera o próximo avanço (Volume+/toque) em vez de seguir direto.
  bool aguardandoTransicao = false;
  String? proximoGrupoTransicao;
  Timer? _timerGuiado;
  DateTime? _inicioPasso;
  int tercoLivreTotal = 50;
  Map<String, List<int>> ordemImagens = {};
  void Function(Passo passo)? onPasso; // feedback (vibração/som/TTS)
  void Function()? onConcluir;
  DateTime _ultimoAvanco = DateTime.fromMillisecondsSinceEpoch(0);

  Passo get passoAtual => passos[indice];
  int get totalPassos => passos.length;
  bool get noPrimeiro => indice == 0;
  bool get noUltimo => indice == passos.length - 1;

  /// Imagem atual do mistério: uma imagem por Ave-Maria (10 imagens por
  /// mistério). Ave-Maria 1 → imagem 1 (a mais representativa, fixa);
  /// Ave-Marias 2–10 → imagens 2–10, embaralhadas a cada terço. Se o
  /// mistério tiver menos de 10 imagens, as Ave-Marias se distribuem
  /// entre as existentes. Fora das Ave-Marias, imagem 1.
  ImagemInfo? imagemAtual() {
    final p = passoAtual;
    if (p.misterioId == null) return null;
    final mid = p.misterioId!;
    final lista = Repository.instance.imagensDe(mid);
    if (lista.isEmpty) return null;
    final ordem =
        ordemImagens[mid] ??
        ordemImagens[_chaveCurta(mid)] ??
        List.generate(lista.length, (i) => i);
    int pos;
    if (tipo != TipoTerco.mariano &&
        tipo != TipoTerco.rosario3 &&
        tipo != TipoTerco.rosario4 &&
        p.secao > 0) {
      // Devoções: a imagem gira a cada seção (coro, dor, dom, Glória).
      pos = (p.secao - 1) % lista.length;
      final ordemDev =
          ordemImagens[mid] ?? List.generate(lista.length, (i) => i);
      return lista[ordemDev[pos.clamp(0, ordemDev.length - 1)]];
    }
    pos = posicaoImagem(p.conta, lista.length);
    if (pos >= ordem.length) pos = ordem.length - 1;
    final idx = ordem[pos];
    return lista[idx];
  }

  int indiceImagemAtual() {
    final p = passoAtual;
    final total = p.misterioId == null
        ? 10
        : Repository.instance.imagensDe(p.misterioId!).length;
    return posicaoImagem(p.conta, total == 0 ? 10 : total);
  }

  String _chaveCurta(String id) {
    const curto = {
      'gozosos': 'goz',
      'dolorosos': 'dol',
      'gloriosos': 'glo',
      'luminosos': 'lum',
    };
    final m = Repository.instance.misterioPorId(id);
    if (m == null) return id;
    return '${curto[m.grupo]}_${m.numero}';
  }

  Future<void> iniciar({
    required TipoTerco tipo,
    required String grupo,
    required ModoOracao modo,
    int? continuarDe,
    int? livreTotal,
  }) async {
    this.tipo = tipo;
    this.grupo = grupo;
    this.modo = modo;
    tercoLivreTotal = livreTotal ?? Settings.instance.tercoLivreN;
    passos = gerarPassos(tipo, grupo, livreTotal: tercoLivreTotal);
    aguardandoTransicao = false;
    proximoGrupoTransicao = null;
    ordemImagens = Settings.instance.sortearOrdemImagens();
    indice = continuarDe ?? 0;
    inicio = DateTime.now();
    ativo = true;
    bolso = false;
    tv = false;
    pausado = false;
    _inicioPasso = DateTime.now();
    await _salvarProgresso();
    _dispararFeedback();
    if (modo == ModoOracao.guiado) _agendarGuiado();
    notifyListeners();
  }

  bool _debounce() {
    final agora = DateTime.now();
    if (agora.difference(_ultimoAvanco).inMilliseconds < 250) return false;
    _ultimoAvanco = agora;
    return true;
  }

  /// Verdadeiro quando o passo atual fecha um conjunto do Rosário completo
  /// (Glória da 5ª dezena) e ainda há outro terço pela frente.
  bool get _fechaConjuntoRosario {
    if (tipo != TipoTerco.rosario3 && tipo != TipoTerco.rosario4) {
      return false;
    }
    if (indice + 1 >= passos.length) return false;
    final atual = passoAtual;
    final proximo = passos[indice + 1];
    return atual.grupo != null &&
        proximo.grupo != null &&
        atual.grupo != proximo.grupo;
  }

  Future<void> avancar() async {
    if (!ativo || !_debounce()) return;
    if (aguardandoTransicao) {
      // A pausa entre terços termina neste avanço: segue para o próximo
      // conjunto. Nunca avança sozinho no modo volume/toque.
      aguardandoTransicao = false;
      proximoGrupoTransicao = null;
    } else if (_fechaConjuntoRosario) {
      aguardandoTransicao = true;
      proximoGrupoTransicao = passos[indice + 1].grupo;
      _timerGuiado?.cancel();
      onPasso?.call(
        const Passo(
          fase: 'transicao',
          dezena: 0,
          conta: 0,
          oracaoId: 'transicao',
          feedback: 'sino',
        ),
      );
      notifyListeners();
      return;
    }
    if (noUltimo) {
      await concluir();
      return;
    }
    indice++;
    _inicioPasso = DateTime.now();
    await _salvarProgresso();
    _dispararFeedback();
    if (modo == ModoOracao.guiado) _agendarGuiado();
    notifyListeners();
  }

  Future<void> voltar() async {
    if (!ativo || !_debounce()) return;
    if (aguardandoTransicao) {
      aguardandoTransicao = false;
      proximoGrupoTransicao = null;
      notifyListeners();
      return;
    }
    if (noPrimeiro) return;
    indice--;
    _inicioPasso = DateTime.now();
    await _salvarProgresso();
    _dispararFeedback();
    if (modo == ModoOracao.guiado) _agendarGuiado();
    notifyListeners();
  }

  void _dispararFeedback() {
    if (passos.isEmpty) return;
    onPasso?.call(passoAtual);
  }

  /// Troca de modo no meio da oração: entrar no guiado agenda o timer
  /// (senão o app fica parado esperando avanço que nunca vem) e sair
  /// do guiado cancela (senão continua avançando sozinho no volume/toque).
  void trocarModo(ModoOracao novo) {
    if (novo == modo) return;
    modo = novo;
    if (novo == ModoOracao.guiado) {
      pausado = false;
      _inicioPasso = DateTime.now();
      _agendarGuiado();
    } else {
      _timerGuiado?.cancel();
    }
    notifyListeners();
  }

  void _agendarGuiado() {
    _timerGuiado?.cancel();
    if (modo != ModoOracao.guiado || pausado || aguardandoTransicao) return;
    final segundos = Settings.instance.ritmoSegundos;
    _timerGuiado = Timer(Duration(seconds: segundos), () {
      if (ativo && !pausado && modo == ModoOracao.guiado) avancar();
    });
  }

  void pausarGuiado() {
    pausado = true;
    _timerGuiado?.cancel();
    notifyListeners();
  }

  void retomarGuiado() {
    pausado = false;
    _agendarGuiado();
    notifyListeners();
  }

  Duration get tempoRestantePasso {
    if (modo != ModoOracao.guiado || _inicioPasso == null) {
      return Duration(seconds: Settings.instance.ritmoSegundos);
    }
    final decorrido = DateTime.now().difference(_inicioPasso!);
    final total = Duration(seconds: Settings.instance.ritmoSegundos);
    final resto = total - decorrido;
    return resto.isNegative ? Duration.zero : resto;
  }

  Future<void> concluir() async {
    _timerGuiado?.cancel();
    ativo = false;
    tv = false;
    bolso = false;
    final devocao = nomeDevocao(tipo, grupo);
    await Settings.instance.registrarConclusao(
      inicio: inicio,
      devocao: devocao,
      tercos: tercosDaDevocao(tipo),
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('progresso');
    onConcluir?.call();
    notifyListeners();
  }

  /// Encerra sem concluir: apaga o progresso (só com confirmação na tela).
  Future<void> encerrarSemConcluir() async {
    _timerGuiado?.cancel();
    ativo = false;
    tv = false;
    bolso = false;
    aguardandoTransicao = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('progresso');
    notifyListeners();
  }

  Future<void> sairESalvar() async {
    _timerGuiado?.cancel();
    ativo = false;
    tv = false;
    bolso = false;
    await _salvarProgresso();
    notifyListeners();
  }

  Future<void> _salvarProgresso() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'progresso',
      jsonEncode({
        'tipo': tipo.index,
        'grupo': grupo,
        'modo': modo.index,
        'indice': indice,
        'total': passos.length,
        'inicio': inicio.toIso8601String(),
        'livreTotal': tercoLivreTotal,
      }),
    );
  }

  /// Progresso salvo há menos de 24 h, se houver e estiver íntegro.
  /// Valida tipo/modo/grupo/índice: progresso corrompido ou de versão
  /// futura é ignorado (a home faz cast direto nesses campos).
  static Future<Map<String, dynamic>?> progressoSalvo() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('progresso');
    if (raw == null) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final inicio = DateTime.parse(m['inicio'] as String);
      if (DateTime.now().difference(inicio).inHours >= 24) return null;
      final tipo = m['tipo'];
      final modo = m['modo'];
      final grupo = m['grupo'];
      final indice = m['indice'];
      if (tipo is! num ||
          tipo.toInt() < 0 ||
          tipo.toInt() >= TipoTerco.values.length) {
        return null;
      }
      if (modo is! num ||
          modo.toInt() < 0 ||
          modo.toInt() >= ModoOracao.values.length) {
        return null;
      }
      if (grupo is! String ||
          !const {'gozosos', 'luminosos', 'dolorosos', 'gloriosos'}
              .contains(grupo)) {
        return null;
      }
      final livreTotal = m['livreTotal'] is num
          ? (m['livreTotal'] as num).toInt().clamp(1, 500)
          : 50;
      final total = gerarPassos(
        TipoTerco.values[tipo.toInt()],
        grupo,
        livreTotal: livreTotal,
      ).length;
      if (indice is! num || indice.toInt() < 0 || indice.toInt() >= total) {
        return null;
      }
      return {
        'tipo': tipo.toInt(),
        'modo': modo.toInt(),
        'grupo': grupo,
        'indice': indice.toInt(),
        'total': total,
        'inicio': m['inicio'],
        'livreTotal': livreTotal,
      };
    } catch (_) {
      return null;
    }
  }
}
