/* Rezar pelo site — acompanhar imagens e meditações com o terço na mão.
   Dois modos: 1) automático simples (18s, mistério avança no controle);
   2) guiado ajustável (ritmo 12–25s, pausa, ajuste durante, barrinha).
   Dados: dados.js, gerado dos assets do app (tool/gerar_dados_site.py). */
(function () {
  'use strict';
  var D = window.SANTO_TERCO_DADOS;
  if (!D) return;
  var IMG_BASE = 'https://raw.githubusercontent.com/ederdandan/santo-terco/main/assets/';
  var NOMES = { gozosos: 'Gozosos', luminosos: 'Luminosos',
                dolorosos: 'Dolorosos', gloriosos: 'Gloriosos' };
  var ORDEM = ['gozosos', 'luminosos', 'dolorosos', 'gloriosos'];
  var RITMOS = [12, 15, 18, 21, 25];

  function $(id) { return document.getElementById(id); }
  function guardar(k, v) { try { localStorage.setItem('st-' + k, v); } catch (e) {} }
  function ler(k, padrao) {
    try { var v = localStorage.getItem('st-' + k); return v === null ? padrao : v; }
    catch (e) { return padrao; }
  }

  /* ---------- calendário litúrgico (mesma regra do app) ---------- */
  function pascoa(ano) {
    var a = ano % 19, b = Math.floor(ano / 100), c = ano % 100;
    var d = Math.floor(b / 4), e = b % 4, f = Math.floor((b + 8) / 25);
    var g = Math.floor((b - f + 1) / 3);
    var h = (19 * a + b - d - g + 15) % 30;
    var i = Math.floor(c / 4), k = c % 4;
    var l = (32 + 2 * e + 2 * i - h - k) % 7;
    var m = Math.floor((a + 11 * h + 22 * l) / 451);
    var mes = Math.floor((h + l - 7 * m + 114) / 31);
    var dia = ((h + l - 7 * m + 114) % 31) + 1;
    return new Date(ano, mes - 1, dia);
  }
  function dia(d) { return new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime(); }
  /* Batismo do Senhor: domingo após 6/1; 6/1 em domingo -> segunda 7/1. */
  function batismoDoSenhor(ano) {
    if (new Date(ano, 0, 6).getDay() === 0) return new Date(ano, 0, 7);
    var d = new Date(ano, 0, 7);
    while (d.getDay() !== 0) d.setDate(d.getDate() + 1);
    return d;
  }
  function entre(d, ini, fim) { var x = dia(d); return x >= dia(ini) && x <= dia(fim); }
  function tempoLiturgico(data) {
    var ano = data.getFullYear(), p = pascoa(ano);
    var cinzas = new Date(p); cinzas.setDate(cinzas.getDate() - 46);
    var sabSanto = new Date(p); sabSanto.setDate(sabSanto.getDate() - 1);
    if (entre(data, cinzas, sabSanto)) return 'quaresma';
    /* 4º domingo do Advento: domingo anterior ao Natal (procurar de
       24/12 para trás; de 25/12, Natal em domingo comia a 1ª semana). */
    var dom = new Date(ano, 11, 24);
    while (dom.getDay() !== 0) dom.setDate(dom.getDate() - 1);
    var adv = new Date(dom); adv.setDate(adv.getDate() - 21);
    if (entre(data, adv, new Date(ano, 11, 24))) return 'advento';
    if (entre(data, new Date(ano, 0, 1), batismoDoSenhor(ano))) return 'natal';
    if (entre(data, new Date(ano, 11, 25), batismoDoSenhor(ano + 1))) return 'natal';
    return 'comum';
  }
  function grupoDoDia(data) {
    switch (data.getDay()) {
      case 1: case 6: return 'gozosos';
      case 2: case 5: return 'dolorosos';
      case 4: return 'luminosos';
      case 3: return 'gloriosos';
      default: /* domingo */
        var t = tempoLiturgico(data);
        if (t === 'advento' || t === 'natal') return 'gozosos';
        if (t === 'quaresma') return 'dolorosos';
        return 'gloriosos';
    }
  }

  /* ---------- estado da escolha ---------- */
  var hoje = grupoDoDia(new Date());
  var escolha = {
    grupo: hoje,
    modo: parseInt(ler('modo', '1'), 10) === 2 ? 2 : 1,
    ritmo: RITMOS.indexOf(parseInt(ler('ritmo', '18'), 10)) >= 0
      ? parseInt(ler('ritmo', '18'), 10) : 18,
    meditacao: ler('meditacao', '1') === '1',
    pintura: ler('pintura', '1') === '1'
  };
  var telaAtual = 'inicio'; /* inicio | config | oracao | parear */

  function mostrarTela(nome) {
    telaAtual = nome;
    window.__siteAtivo = (nome === 'oracao' || nome === 'config');
    ['inicio', 'config', 'parear', 'apresentacao'].forEach(function (t) {
      $(t).className = 'tela' + (
        (t === nome || (nome === 'oracao' && t === 'apresentacao'))
          ? ' ativa' : '');
    });
    if (nome !== 'oracao') {
      $('foto').className = '';
      $('fundo').style.backgroundImage = '';
      $('dica').style.display = 'none';
      $('barraConta').style.display = 'none';
      $('pausado').style.display = 'none';
    }
  }

  /* ---------- foco por controle/teclado nas telas de escolha ---------- */
  var focaveis = [], foco = 0;
  function definirFoco(lista, inicial) {
    focaveis = lista; foco = inicial || 0; pintarFoco();
  }
  function pintarFoco() {
    focaveis.forEach(function (el, i) {
      el.className = el.className.replace(/\s*foco/g, '') +
        (i === foco ? ' foco' : '');
    });
  }
  function moverFoco(delta) {
    if (!focaveis.length) return;
    foco = (foco + delta + focaveis.length) % focaveis.length;
    pintarFoco();
  }

  /* ---------- tela inicial ---------- */
  function abrirInicio() {
    mostrarTela('inicio');
    $('hojeTexto').textContent = 'Hoje: Mistérios ' + NOMES[hoje];
    definirFoco([$('btnRezar'), $('btnParear')], 0);
  }
  $('btnRezar').onclick = function () { abrirConfig(); };
  $('btnParear').onclick = function () {
    mostrarTela('parear');
    definirFoco([], 0);
  };

  /* ---------- tela de configuração ---------- */
  function chip(texto, sel, aoClicar) {
    var b = document.createElement('button');
    b.className = 'chip' + (sel ? ' sel' : '');
    b.textContent = texto;
    b.onclick = aoClicar;
    return b;
  }
  function abrirConfig() {
    mostrarTela('config');
    desenharConfig();
  }
  function desenharConfig() {
    var g = $('cfgGrupos'); g.innerHTML = '';
    ORDEM.forEach(function (gr) {
      g.appendChild(chip(
        NOMES[gr] + (gr === hoje ? ' · hoje' : ''),
        escolha.grupo === gr,
        function () { escolha.grupo = gr; desenharConfig(); }));
    });
    var m = $('cfgModos'); m.innerHTML = '';
    m.appendChild(chip('Automático simples', escolha.modo === 1, function () {
      escolha.modo = 1; guardar('modo', '1'); desenharConfig();
    }));
    m.appendChild(chip('Guiado ajustável', escolha.modo === 2, function () {
      escolha.modo = 2; guardar('modo', '2'); desenharConfig();
    }));
    $('cfgModoDesc').textContent = escolha.modo === 1
      ? 'Você avança cada mistério no controle e as imagens passam sozinhas, 18 segundos por Ave-Maria.'
      : 'Igual ao simples, mas você escolhe o ritmo, pausa quando quiser e ajusta durante a oração.';
    var r = $('cfgRitmos'); r.innerHTML = '';
    $('cfgRitmoLinha').style.display = escolha.modo === 2 ? 'block' : 'none';
    RITMOS.forEach(function (s) {
      r.appendChild(chip(s + 's', escolha.ritmo === s, function () {
        escolha.ritmo = s; guardar('ritmo', String(s)); desenharConfig();
      }));
    });
    var t = $('cfgToggles'); t.innerHTML = '';
    t.appendChild(chip('Meditação: ' + (escolha.meditacao ? 'sim' : 'não'),
      escolha.meditacao, function () {
        escolha.meditacao = !escolha.meditacao;
        guardar('meditacao', escolha.meditacao ? '1' : '0');
        desenharConfig();
      }));
    t.appendChild(chip('Pinturas: ' + (escolha.pintura ? 'sim' : 'não'),
      escolha.pintura, function () {
        escolha.pintura = !escolha.pintura;
        guardar('pintura', escolha.pintura ? '1' : '0');
        desenharConfig();
      }));
    $('cfgNotaIa').style.display =
      (escolha.grupo === 'luminosos' && escolha.meditacao) ? 'block' : 'none';
    var lista = [];
    ['cfgGrupos', 'cfgModos', 'cfgRitmos', 'cfgToggles'].forEach(function (id) {
      var filhos = $(id).children;
      for (var i = 0; i < filhos.length; i++) lista.push(filhos[i]);
    });
    lista.push($('btnComecar'));
    lista.push($('btnVoltarInicio'));
    definirFoco(lista, lista.length - 2);
  }
  $('btnComecar').onclick = function () { comecar(); };
  $('btnVoltarInicio').onclick = function () { abrirInicio(); };

  /* ---------- roteiro da oração ---------- */
  var passos = [], passo = 0, timer = null, pausado = false;
  var restanteMs = 0, inicioTrecho = 0, duracaoMs = 0;

  function embaralhar(lista) {
    var a = lista.slice();
    for (var i = a.length - 1; i > 0; i--) {
      var j = Math.floor(Math.random() * (i + 1));
      var tmp = a[i]; a[i] = a[j]; a[j] = tmp;
    }
    return a;
  }

  function montarPassos() {
    passos = [];
    var ab = D.abertura;
    passos.push({ tipo: 'anuncio', espera: true, medalhao: true,
      rotulo: 'Mistérios ' + NOMES[escolha.grupo],
      titulo: 'Santo Terço',
      detalhe: 'Sinal da cruz e Credo. Aperte OK para começar as contas iniciais.' });
    passos.push({ tipo: 'conta', espera: false, medalhao: true,
      subtitulo: 'Contas iniciais', titulo: 'Credo',
      contaNome: 'Credo', conta: 0, total: 0,
      meditacao: ab.credo.join(' '), medRotulo: 'Credo', ia: false });
    passos.push({ tipo: 'conta', espera: false, medalhao: true,
      subtitulo: 'Contas iniciais', titulo: 'Pai-Nosso',
      contaNome: 'Pai-Nosso', conta: 0, total: 0,
      meditacao: ab.paiNosso, medRotulo: 'Pai-Nosso', ia: false });
    for (var i = 0; i < 3; i++) {
      passos.push({ tipo: 'conta', espera: false, medalhao: true,
        subtitulo: 'Contas iniciais', titulo: 'Ave-Maria',
        contaNome: 'Ave-Maria', conta: i + 1, total: 3,
        meditacao: ab.aveMarias[i],
        medRotulo: (i + 1) + 'ª Ave-Maria', ia: false });
    }
    passos.push({ tipo: 'espera', espera: true, medalhao: true,
      rotulo: 'Contas iniciais', titulo: 'Glória ao Pai',
      detalhe: 'Aperte OK para anunciar o 1º mistério.' });

    var misterios = D.misterios.filter(function (m) {
      return m.grupo === escolha.grupo;
    });
    misterios.forEach(function (m) {
      var imgs = [m.imagens[0]].concat(embaralhar(m.imagens.slice(1)));
      var ia = !!m.montfort.ia;
      passos.push({ tipo: 'anuncio', espera: true, imagem: imgs[0],
        rotulo: m.numero + 'º Mistério ' +
          NOMES[m.grupo].replace(/s$/, '') + ' · ' + m.referencia,
        titulo: m.titulo,
        detalhe: m.meditacao + ' Fruto: ' + m.fruto + '.',
        ia: ia });
      passos.push({ tipo: 'conta', espera: false, imagem: imgs[0],
        subtitulo: m.numero + 'º Mistério · ' + m.titulo,
        titulo: 'Pai-Nosso', contaNome: 'Pai-Nosso', conta: 0, total: 0,
        meditacao: m.montfort.paiNosso, medRotulo: 'Pai-Nosso', ia: ia,
        proxima: imgs[0] });
      for (var k = 0; k < 10; k++) {
        passos.push({ tipo: 'conta', espera: false, imagem: imgs[k],
          subtitulo: m.numero + 'º Mistério · ' + m.titulo,
          titulo: 'Ave-Maria', contaNome: 'Ave-Maria',
          conta: k + 1, total: 10,
          meditacao: m.montfort.aveMarias[k],
          medRotulo: (k + 1) + 'ª Ave-Maria', ia: ia,
          proxima: k < 9 ? imgs[k + 1] : null });
      }
      passos.push({ tipo: 'espera', espera: true, imagem: imgs[9],
        rotulo: m.numero + 'º Mistério · ' + m.titulo,
        titulo: 'Glória ao Pai',
        detalhe: m.numero < 5
          ? 'Ó meu Jesus, perdoai-nos… Aperte OK para o próximo mistério.'
          : 'Ó meu Jesus, perdoai-nos… Aperte OK para encerrar.',
        ia: ia });
    });

    passos.push({ tipo: 'anuncio', espera: true, medalhao: true,
      rotulo: 'Encerramento', titulo: 'Salve Rainha',
      detalhe: 'Rezemos a Salve Rainha e a oração final. Aperte OK para concluir.' });
    passos.push({ tipo: 'fim', espera: true, medalhao: true,
      rotulo: 'Mistérios ' + NOMES[escolha.grupo], titulo: 'Amém.',
      detalhe: 'Oração concluída. Que Deus abençoe a sua família. ' +
        'Aperte OK para voltar ao início.' });
  }

  /* ---------- apresentação ---------- */
  var imagemAtual = '';
  function mostrarFoto(img) {
    var foto = $('foto'), fundo = $('fundo');
    if (!img || !escolha.pintura) {
      imagemAtual = '';
      foto.className = '';
      fundo.style.backgroundImage = '';
      return;
    }
    if (img.arquivo === imagemAtual) return;
    imagemAtual = img.arquivo;
    var url = IMG_BASE + img.arquivo;
    var im = new Image();
    im.onload = function () {
      if (imagemAtual !== img.arquivo) return;
      fundo.style.backgroundImage = 'url(' + url + ')';
      foto.style.backgroundImage = 'url(' + url + ')';
      foto.className = 'visivel';
    };
    im.src = url;
  }
  function precarregar(img) {
    if (img && escolha.pintura) {
      var i = new Image(); i.src = IMG_BASE + img.arquivo;
    }
  }

  function centro(medalhao, rotulo, grande, detalhe) {
    $('centro').style.display = 'block';
    $('medalhao').style.display = medalhao ? 'block' : 'none';
    $('centroRotulo').textContent = rotulo || '';
    $('centroGrande').textContent = grande || '';
    $('centroDetalhe').textContent = detalhe || '';
  }

  function mostrarPasso() {
    var p = passos[passo];
    mostrarFoto(p.imagem || null);
    precarregar(p.proxima || null);
    var med = $('meditacao');
    med.style.top = '56px'; med.style.bottom = 'auto';
    med.style.display = 'none';
    if (escolha.meditacao && p.meditacao) {
      med.style.display = 'block';
      $('medRotulo').textContent =
        (p.ia ? 'Meditação · ' : 'Meditação de Montfort · ') +
        p.medRotulo + (p.ia ? ' · criada por IA' : '');
      $('medTexto').textContent = '\u201C' + p.meditacao + '\u201D';
    }
    if (p.tipo === 'conta') {
      $('centro').style.display = 'none';
      $('rodape').style.display = 'flex';
      $('subtitulo').textContent = p.subtitulo;
      $('titulo').textContent = p.titulo;
      $('obra').textContent = (escolha.pintura && p.imagem)
        ? p.imagem.obra + ' · ' + p.imagem.artista +
          (p.imagem.ano ? ', ' + p.imagem.ano : '')
        : '';
      if (p.conta > 0) {
        $('contaTexto').textContent =
          p.contaNome + ' ' + p.conta + ' de ' + p.total;
        var html = '';
        for (var i = 1; i <= p.total; i++) {
          html += '<span class="' +
            (i < p.conta ? 'rezada' : i === p.conta ? 'atual' : '') +
            '"></span>';
        }
        $('continhas').innerHTML = html;
      } else {
        $('contaTexto').textContent = p.contaNome;
        $('continhas').innerHTML = '';
      }
    } else {
      $('rodape').style.display = 'none';
      centro(p.medalhao, p.rotulo, p.titulo, p.detalhe);
    }
    atualizarDica();
    agendar();
  }

  function atualizarDica() {
    var p = passos[passo];
    var dica = $('dica');
    dica.style.display = 'block';
    if (p.espera) {
      dica.textContent = 'OK / espaço / toque: continuar · ← voltar · Voltar: sair';
    } else if (escolha.modo === 2) {
      dica.textContent = 'OK / espaço / toque: pausar · → próxima conta · ' +
        '↑↓ ritmo (' + escolha.ritmo + 's) · ← voltar';
    } else {
      dica.textContent = 'OK / espaço / toque: pausar · → próxima conta · ← voltar';
    }
    $('pausado').style.display = pausado ? 'block' : 'none';
  }

  /* ---------- relógio da conta ---------- */
  function limparTimer() {
    if (timer) { clearInterval(timer); timer = null; }
  }
  function agendar() {
    limparTimer();
    var p = passos[passo];
    $('barraConta').style.display =
      (escolha.modo === 2 && !p.espera) ? 'block' : 'none';
    if (p.espera) { $('barraContaPreenchida').style.width = '0%'; return; }
    duracaoMs = (escolha.modo === 2 ? escolha.ritmo : 18) * 1000;
    restanteMs = duracaoMs;
    pausado = false;
    $('pausado').style.display = 'none';
    inicioTrecho = Date.now();
    timer = setInterval(tique, 100);
  }
  function tique() {
    if (pausado) return;
    var decorrido = Date.now() - inicioTrecho;
    var falta = restanteMs - decorrido;
    if (escolha.modo === 2) {
      var pct = Math.min(100, Math.max(0,
        (1 - falta / duracaoMs) * 100));
      $('barraContaPreenchida').style.width = pct + '%';
    }
    if (falta <= 0) avancar(1);
  }
  function pausarOuContinuar() {
    if (passos[passo].espera) { avancar(1); return; }
    if (pausado) {
      pausado = false;
      inicioTrecho = Date.now();
    } else {
      pausado = true;
      restanteMs -= (Date.now() - inicioTrecho);
      if (restanteMs < 0) restanteMs = 0;
    }
    atualizarDica();
  }
  function ajustarRitmo(delta) {
    var idx = RITMOS.indexOf(escolha.ritmo);
    idx = Math.min(RITMOS.length - 1, Math.max(0, idx + delta));
    escolha.ritmo = RITMOS[idx];
    guardar('ritmo', String(escolha.ritmo));
    if (!passos[passo].espera) {
      var fracao = duracaoMs > 0
        ? Math.max(0, (restanteMs - (pausado ? 0 : Date.now() - inicioTrecho)) / duracaoMs)
        : 1;
      duracaoMs = escolha.ritmo * 1000;
      restanteMs = duracaoMs * fracao;
      inicioTrecho = Date.now();
    }
    atualizarDica();
  }

  function avancar(delta) {
    var novo = passo + delta;
    if (novo < 0) novo = 0;
    if (novo >= passos.length) { sair(); return; }
    passo = novo;
    pausado = false;
    mostrarPasso();
  }
  function comecar() {
    montarPassos();
    passo = 0;
    pausado = false;
    mostrarTela('oracao');
    try {
      var el = document.documentElement;
      if (el.requestFullscreen) el.requestFullscreen();
    } catch (e) {}
    mostrarPasso();
  }
  function sair() {
    limparTimer();
    try {
      if (document.exitFullscreen && document.fullscreenElement) {
        document.exitFullscreen();
      }
    } catch (e) {}
    abrirConfig();
  }

  /* ---------- controles ---------- */
  function tecla(e) {
    var c = e.keyCode || e.which;
    var nome = e.key || '';
    var voltar = c === 10009 || c === 27 || c === 8 || nome === 'Escape' ||
      nome === 'Backspace' || nome === 'BrowserBack';
    var ok = c === 13 || c === 32 || nome === 'Enter' || nome === ' ';
    var dir = c === 39 || nome === 'ArrowRight';
    var esq = c === 37 || nome === 'ArrowLeft';
    var cima = c === 38 || nome === 'ArrowUp';
    var baixo = c === 40 || nome === 'ArrowDown';

    if (telaAtual === 'inicio' || telaAtual === 'config') {
      if (dir || baixo) { moverFoco(1); e.preventDefault(); }
      else if (esq || cima) { moverFoco(-1); e.preventDefault(); }
      else if (ok) {
        if (focaveis[foco]) focaveis[foco].click();
        e.preventDefault();
      } else if (voltar && telaAtual === 'config') {
        abrirInicio(); e.preventDefault();
      }
      return;
    }
    if (telaAtual === 'parear') {
      if (voltar) { abrirInicio(); e.preventDefault(); }
      return;
    }
    if (telaAtual !== 'oracao') return;
    if (voltar) { sair(); e.preventDefault(); }
    else if (ok) { pausarOuContinuar(); e.preventDefault(); }
    else if (dir) { avancar(1); e.preventDefault(); }
    else if (esq) { avancar(-1); e.preventDefault(); }
    else if (cima && escolha.modo === 2) { ajustarRitmo(1); e.preventDefault(); }
    else if (baixo && escolha.modo === 2) { ajustarRitmo(-1); e.preventDefault(); }
  }
  document.addEventListener('keydown', tecla);

  $('apresentacao').addEventListener('click', function (e) {
    if (telaAtual !== 'oracao') return;
    var x = e.clientX || 0;
    if (x < window.innerWidth * 0.18) avancar(-1);
    else if (x > window.innerWidth * 0.82) avancar(1);
    else pausarOuContinuar();
  });
  $('btnSairOracao').addEventListener('click', function (e) {
    e.stopPropagation();
    if (telaAtual === 'oracao') sair();
  });

  /* Exposto para teste local. */
  window.__siteTeste = {
    grupoDoDia: grupoDoDia, tempoLiturgico: tempoLiturgico,
    comecar: comecar, avancar: avancar, pausarOuContinuar: pausarOuContinuar,
    ajustarRitmo: ajustarRitmo, escolha: escolha,
    estado: function () {
      return { tela: telaAtual, passo: passo, total: passos.length,
               pausado: pausado, atual: passos[passo] || null };
    }
  };

  abrirInicio();
})();
