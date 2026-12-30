// Teste local do modo "Rezar pelo site" com DOM simulado (sem navegador).
const fs = require('fs');
const path = require('path');
const docs = path.join(__dirname, '..', 'docs');

class El {
  constructor(tag) {
    this.tagName = tag; this.children = []; this.style = {};
    this.className = ''; this.textContent = ''; this.innerHTML = '';
    this.onclick = null; this._listeners = {};
  }
  appendChild(c) { this.children.push(c); return c; }
  addEventListener(ev, fn) { this._listeners[ev] = fn; }
  click() { if (this.onclick) this.onclick(); }
  set innerHTML(v) { this._html = v; if (v === '') this.children = []; }
  get innerHTML() { return this._html || ''; }
}
const els = {};
global.document = {
  getElementById: id => els[id] || (els[id] = new El('div')),
  createElement: tag => new El(tag),
  addEventListener: (ev, fn) => { global._tecla = fn; },
  documentElement: {},
};
global.window = global;
global.localStorage = { _m: {}, getItem(k) { return this._m[k] ?? null; },
  setItem(k, v) { this._m[k] = v; } };
global.Image = class { set src(v) { this._src = v; } };
global.innerWidth = 1920;

eval(fs.readFileSync(path.join(docs, 'dados.js'), 'utf8'));
eval(fs.readFileSync(path.join(docs, 'rezar.js'), 'utf8'));

const T = window.__siteTeste;
let falhas = 0;
function ok(cond, nome) {
  console.log((cond ? 'OK  ' : 'FALHA ') + nome);
  if (!cond) falhas++;
}
// Calendário: 13/12/2026 domingo Advento -> gozosos; 17/12 qui -> luminosos
ok(T.grupoDoDia(new Date(2026, 11, 13)) === 'gozosos', 'domingo Advento = Gozosos');
ok(T.grupoDoDia(new Date(2026, 11, 17)) === 'luminosos', 'quinta = Luminosos');
ok(T.grupoDoDia(new Date(2026, 11, 14)) === 'gozosos', 'segunda = Gozosos');
ok(T.grupoDoDia(new Date(2026, 11, 15)) === 'dolorosos', 'terça = Dolorosos');
ok(T.grupoDoDia(new Date(2026, 2, 1)) === 'dolorosos', 'domingo Quaresma 2026 = Dolorosos');
// Natal em domingo (2033): Advento começa 27/11, não 4/12
ok(T.tempoLiturgico(new Date(2033, 10, 27)) === 'advento', '27/11/2033 = Advento');
ok(T.tempoLiturgico(new Date(2033, 10, 26)) === 'comum', '26/11/2033 = Tempo Comum');
ok(T.grupoDoDia(new Date(2033, 10, 27)) === 'gozosos', 'domingo 27/11/2033 = Gozosos');
// Epifania em domingo (2030): Batismo segunda 7/1, 8/1 já é Tempo Comum
ok(T.tempoLiturgico(new Date(2030, 0, 7)) === 'natal', '7/1/2030 = Natal (Batismo)');
ok(T.tempoLiturgico(new Date(2030, 0, 8)) === 'comum', '8/1/2030 = Tempo Comum');
// Anos normais (regressão)
ok(T.tempoLiturgico(new Date(2026, 10, 29)) === 'advento', '29/11/2026 = Advento');
ok(T.tempoLiturgico(new Date(2026, 0, 11)) === 'natal', '11/1/2026 = Natal (Batismo)');
ok(T.tempoLiturgico(new Date(2026, 0, 12)) === 'comum', '12/1/2026 = Tempo Comum');

// Modo 1: fluxo completo contando passos
T.escolha.grupo = 'gozosos'; T.escolha.modo = 1;
T.comecar();
let e = T.estado();
ok(e.tela === 'oracao' && e.atual.espera, 'abre esperando no anúncio inicial');
// anúncio inicial + credo + PN + 3 AM + glória(espera) = 7; por mistério 13; fim 2
ok(e.total === 7 + 5 * 13 + 2, 'total de passos = ' + e.total);
T.avancar(1); // Credo (automático)
ok(T.estado().atual.titulo === 'Credo' && !T.estado().atual.espera, 'Credo automático');
T.pausarOuContinuar();
ok(T.estado().pausado === true, 'pausa no modo 1');
T.pausarOuContinuar();
ok(T.estado().pausado === false, 'continua no modo 1');
// pula até anúncio 1º mistério: passos 0..6 abertura, 7 anúncio
while (T.estado().passo < 7) T.avancar(1);
e = T.estado();
ok(e.atual.tipo === 'anuncio' && e.atual.espera && /Anunciação/.test(e.atual.titulo),
   'anúncio do 1º mistério espera o controle');
T.avancar(1); // Pai-Nosso da dezena
e = T.estado();
ok(e.atual.titulo === 'Pai-Nosso' && /caridade de Deus/.test(e.atual.meditacao),
   'Pai-Nosso com meditação de Montfort');
T.avancar(1); // Ave-Maria 1
e = T.estado();
ok(e.atual.conta === 1 && e.atual.imagem && /lamentar/.test(e.atual.meditacao),
   'Ave-Maria 1: imagem + meditação juntas');
const img1 = e.atual.imagem.arquivo;
T.avancar(1);
ok(T.estado().atual.conta === 2 && T.estado().atual.imagem.arquivo !== img1,
   'Ave-Maria 2 troca a pintura');
// fim da dezena espera
while (T.estado().atual.tipo !== 'espera') T.avancar(1);
ok(/Glória/.test(T.estado().atual.titulo), 'fim da dezena para no Glória esperando');
// voltar manualmente
T.avancar(-1);
ok(T.estado().atual.conta === 10, 'seta esquerda volta uma conta');

// Modo 2: ritmo ajustável
T.escolha.modo = 2; T.escolha.ritmo = 18; T.escolha.grupo = 'luminosos';
T.comecar();
while (T.estado().atual.tipo !== 'conta') T.avancar(1);
T.ajustarRitmo(1);
ok(T.escolha.ritmo === 21, 'seta cima: 18s -> 21s');
T.ajustarRitmo(-1); T.ajustarRitmo(-1);
ok(T.escolha.ritmo === 15, 'seta baixo: -> 15s');
ok(localStorage.getItem('st-ritmo') === '15', 'ritmo lembrado');
// Luminosos marcados como IA
while (!(T.estado().atual.meditacao && T.estado().atual.ia)) T.avancar(1);
ok(T.estado().atual.ia === true, 'meditação dos Luminosos marcada IA');
// interruptores
T.escolha.meditacao = false; T.escolha.pintura = false;
T.comecar(); T.avancar(1);
ok(els['meditacao'].style.display === 'none', 'sem meditação: cartão some');
ok(els['foto'].className === '', 'sem pintura: foto some');

console.log(falhas === 0 ? '\nTODOS PASSARAM' : '\n' + falhas + ' FALHAS');
process.exit(falhas ? 1 : 0);
