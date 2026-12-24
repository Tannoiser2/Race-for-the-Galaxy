// Il telefono del giocatore: entra nella stanza con il QR code, vede la sua mano e decide da qui.
// Il tavolo resta sullo schermo grande (TV, iPad o computer).
import { creaRete, RADICE, unisci } from './rete.js';

const VERSIONE = '__VERSIONE__';
const q = new URLSearchParams(location.search);
const vera = document.getElementById('app');
let app = vera;      // durante il disegno è un foglio nuovo, poi si cambia solo ciò che è diverso
let ditoGiu = false;
let daRifare = false;
const COLORI = ['#338ceb', '#ed852e', '#dbcc2e', '#2ec7d9', '#4dc76b', '#e0474d'];
const TIPI = { NOVELTY: 'N', RARE: 'R', GENE: 'G', ALIEN: 'A' };
const FASI = { I: 'Esplora', II: 'Sviluppa', III: 'Colonizza', IV: 'Consuma', V: 'Produci' };

let CARTE = [];
let rete = null;
let uid = '';
let codice = (q.get('s') || '').toUpperCase().slice(0, 4);
let nome = '';
try { nome = localStorage.getItem('racegalaxy_nome') || ''; } catch (e) { /* ok */ }
let stato = null;
let dentro = false;
let sel = [];
let nd = -1;          // decisione a cui si riferisce la scelta
let inviata = -1;     // decisione a cui ho già risposto
let errore = '';
let grande = null;
let aperti = {};

function el(tag, attr, figli) {
  const e = document.createElement(tag);
  for (const [k, v] of Object.entries(attr || {})) {
    if (v === undefined || v === null || v === false) continue;
    if (k === 'testo') e.textContent = v;
    else if (k === 'tocca') e.addEventListener('click', v);
    else if (k === 'classe') e.className = v;
    else e.setAttribute(k, v === true ? '' : v);
  }
  for (const f of figli || []) if (f) e.appendChild(f);
  return e;
}
// testo con le icone fra graffe, come sulle carte
function ricco(t) {
  const s = el('span');
  for (const p of String(t).split(/(\{[^}]*\})/)) {
    if (p[0] === '{') {
      const k = p.slice(1, -1);
      if (/^[123]$/.test(k)) s.appendChild(el('b', { testo: k + ' PV' }));
      else if (k === '$') s.appendChild(el('b', { testo: '$' }));
      else s.appendChild(el('img', { classe: 'ic', src: `img/icone/${k}.png`, alt: '' }));
    } else if (p) s.appendChild(document.createTextNode(p));
  }
  return s;
}
const imgCarta = (c) => `img/carte/${CARTE[c].id}.webp`;
const semplice = (t) => String(t).replace(/\{([^}]*)\}/g, (_, k) => (/^[123]$/.test(k) ? k + ' PV' : ''));

async function entra() {
  errore = '';
  try {
    if (!CARTE.length) CARTE = await (await fetch('dati/carte.json?v=' + VERSIONE)).json();
    if (!rete) { const r = creaRete(); uid = await r.init(); rete = r; }
    const h = await rete.get(`${RADICE}/${codice}/host`);
    if (!h) { errore = 'La stanza ' + codice + ' non esiste. Controlla il codice sulla TV.'; disegna(); return; }
    try { localStorage.setItem('racegalaxy_nome', nome); } catch (e) { /* ok */ }
    await rete.set(`${RADICE}/${codice}/seats/${uid}`, { uid, name: nome.trim().slice(0, 14) || 'Giocatore' });
    dentro = true;
    try { if ('wakeLock' in navigator) await navigator.wakeLock.request('screen'); } catch (e) { /* ok */ }
    rete.on(`${RADICE}/${codice}/game`, (v) => {
      const j = unisci(v);
      if (!j) return;
      try { stato = JSON.parse(j); } catch (e) { return; }
      const p = stato.mani?.[uid]?.pend;
      if ((p ? p.nd : -1) !== nd) {
        nd = p ? p.nd : -1;
        sel = [];
        if (p) { try { navigator.vibrate?.(40); } catch (e) { /* ok */ } window.scrollTo(0, 0); }
      }
      disegna();
    });
  } catch (e) {
    errore = 'Non riesco a collegarmi: ' + (e?.message || e);
  }
  disegna();
}
document.addEventListener('visibilitychange', async () => {
  if (dentro && document.visibilityState === 'visible') { try { await navigator.wakeLock.request('screen'); } catch (e) { /* ok */ } }
});

const manda = (k, v) => rete.push(`${RADICE}/${codice}/acts`, { s: uid, k, v: JSON.stringify(v) });

function tocca(d, k) {
  if (inviata === d.nd) return;
  if (sel.includes(k)) sel = sel.filter((z) => z !== k);
  else {
    if (d.max === 1) sel = [];
    else if (d.vinc === 'azioni') {
      const extra = ['P', 'C'].includes(d.opz[k].id);
      const simili = sel.filter((z) => ['P', 'C'].includes(d.opz[z].id) === extra);
      if (simili.length >= (extra ? 1 : d.serve)) sel = sel.filter((z) => z !== simili[0]);
    } else if (d.vinc === 'diversi') sel = sel.filter((z) => d.opz[z].b !== d.opz[k].b);
    else if (sel.length >= d.max) sel = sel.slice(1);
    sel.push(k);
  }
  disegna();
}
function valida(d) {
  if (sel.length < d.min || sel.length > d.max) return false;
  if (d.vinc === 'azioni') return sel.filter((z) => !['P', 'C'].includes(d.opz[z].id)).length === d.serve;
  return true;
}
function invia(d, sc) {
  if (inviata === d.nd) return;
  inviata = d.nd;
  manda('a', { nd: d.nd, sc });
  // se la TV non risponde entro qualche secondo si può riprovare
  setTimeout(() => { if (inviata === d.nd && nd === d.nd) { inviata = -1; disegna(); } }, 8000);
  disegna();
}

function disegna() {
  // mentre il dito è sullo schermo non si cambia niente, altrimenti il tocco andrebbe perso
  if (ditoGiu) { daRifare = true; return; }
  daRifare = false;
  app = document.createElement('div');
  if (grande) app.appendChild(el('div', { id: 'grande', tocca: () => { grande = null; disegna(); } }, [el('img', { src: grande }), el('div', { classe: 'piccolo', testo: 'Tocca per chiudere' })]));
  if (!dentro) paginaIngresso();
  else if (!stato) paginaAttesa();
  else paginaGioco();
  const nuovi = [...app.children];
  const vecchi = [...vera.children];
  nuovi.forEach((n, i) => {
    if (!vecchi[i]) vera.appendChild(n);
    else if (vecchi[i].outerHTML !== n.outerHTML) vera.replaceChild(n, vecchi[i]);
  });
  for (const x of vecchi.slice(nuovi.length)) x.remove();
}
document.addEventListener('pointerdown', () => { ditoGiu = true; }, true);
const alza = () => setTimeout(() => { ditoGiu = false; if (daRifare) disegna(); }, 30);
document.addEventListener('pointerup', alza, true);
document.addEventListener('pointercancel', alza, true);

function paginaIngresso() {
  app.appendChild(el('img', { classe: 'logo', src: 'logo.webp', alt: 'Race for the Galaxy' }));
  const box = el('div', { classe: 'box' });
  box.appendChild(el('div', { classe: 'titolo', testo: 'Entra nella stanza' }));
  const ic = el('input', { placeholder: 'Codice di 4 lettere', maxlength: '4', value: codice, autocapitalize: 'characters', autocomplete: 'off' });
  ic.addEventListener('input', () => { codice = ic.value.toUpperCase().trim(); });
  const inn = el('input', { placeholder: 'Il tuo nome', maxlength: '14', value: nome, autocomplete: 'off' });
  inn.addEventListener('input', () => { nome = inn.value; });
  box.appendChild(ic);
  box.appendChild(inn);
  box.appendChild(el('button', { testo: 'Entra', tocca: () => { if (codice.length === 4 && nome.trim()) entra(); else { errore = 'Scrivi il codice della stanza e il tuo nome.'; disegna(); } } }));
  if (errore) box.appendChild(el('div', { classe: 'errore', testo: errore }));
  app.appendChild(box);
}

function paginaAttesa() {
  app.appendChild(el('img', { classe: 'logo', src: 'logo.webp', alt: 'Race for the Galaxy' }));
  app.appendChild(el('div', { classe: 'box' }, [
    el('div', { classe: 'titolo', testo: nome + ', sei nella stanza ' + codice }),
    el('div', { testo: 'La partita comincia dalla TV. Qui compariranno la tua mano e le tue scelte.' }),
  ]));
}

function num(ic, v, t) {
  return el('span', { classe: 'num', title: t }, [el('img', { src: `img/icone/${ic}.png`, alt: t }), document.createTextNode(String(v))]);
}
function carta(c, o) {
  // o: classe, tocca, costo, sotto (testo), beni
  const d = el('div', { classe: 'carta ' + (o?.classe || '') });
  d.appendChild(el('img', { src: imgCarta(c), alt: CARTE[c].n, tocca: o?.tocca || (() => { grande = imgCarta(c); disegna(); }) }));
  if (o?.costo !== undefined) d.appendChild(el('span', { classe: 'costo', testo: 'Paghi ' + o.costo }));
  if (o?.beni?.length) d.appendChild(el('span', { classe: 'beni' }, o.beni.map((b) => el('i', { classe: TIPI[b] || b }))));
  if (o?.tocca) d.appendChild(el('button', { classe: 'lente', 'aria-label': 'Ingrandisci', tocca: () => { grande = imgCarta(c); disegna(); } }));
  if (o?.sotto) { const x = ricco(o.sotto); x.className = 'didascalia'; x.style.display = 'block'; d.appendChild(x); }
  return d;
}

function paginaGioco() {
  const v = stato;
  const mia = v.mani?.[uid];
  if (!mia) { paginaPosto(); return; }
  const io = v.g[mia.i];
  const col = COLORI[io.col];
  const d = mia.pend;
  const testa = el('div', { classe: 'box testa', style: `--col:${col}` }, [el('span', { classe: 'nome', testo: io.nome }), num('pv', io.tot, 'Punti'), num('mano', mia.mano.length, 'Carte in mano'), num('mil', io.mil, 'Militare')]);
  if (v.cfg.esp === 'bow') testa.appendChild(num('pre', io.pre, 'Prestigio'));
  app.appendChild(testa);

  if (v.fine) paginaFine(v);
  else {
    const box = el('div', { classe: 'box ' + (d ? 'mio' : ''), 'data-nd': d ? d.nd : -1 });
    const fasi = el('div', { classe: 'fasi' }, Object.keys(FASI).map((f) => el('b', { classe: (v.riv && v.fasi.includes(f) ? 'si ' : '') + (v.fase === f ? 'ora' : ''), testo: f })));
    if (!d) {
      const chi = v.g.filter((g) => g.attende).map((g) => g.nome);
      box.appendChild(el('div', { classe: 'titolo', testo: chi.length ? 'Aspetto ' + chi.join(', ') : 'Un momento...' }));
      box.appendChild(el('div', { classe: 'piccolo', testo: `Round ${v.round}` + (FASI[v.fase] ? ' - fase ' + FASI[v.fase] : '') }));
      box.appendChild(fasi);
      app.appendChild(box);
    } else decisione(d, mia, box, fasi, io);
  }
  // la mano, se non è già dentro la decisione
  const usate = new Set((d && !v.fine ? d.opz : []).filter((o) => o.u !== undefined).map((o) => o.u));
  const resto = mia.mano.filter((x) => !(d && d.mano && usate.has(x[0])));
  if (resto.length) {
    app.appendChild(el('h2', { testo: v.fase === 'draft' ? `Le carte scelte finora (${Math.max(0, resto.length - 2)}) e i tuoi mondi iniziali` : d?.mano && usate.size ? 'Il resto della mano' : 'La tua mano' }));
    app.appendChild(el('div', { classe: 'griglia tante' }, resto.map((x) => carta(x[1], { classe: d?.mano ? 'no' : '', sotto: '' }))));
  }
  app.appendChild(el('h2', { testo: `Il tuo impero (${io.tab.length} ${io.tab.length === 1 ? 'carta' : 'carte'})` }));
  app.appendChild(tableau(io));
  if (mia.sotto?.length) {
    app.appendChild(el('h2', { testo: 'Carte messe da parte' }));
    app.appendChild(el('div', { classe: 'griglia tante' }, mia.sotto.map((x) => carta(x[1]))));
  }
  app.appendChild(el('h2', { testo: 'Gli altri imperi' }));
  v.g.forEach((g, i) => { if (i !== mia.i) app.appendChild(avversario(g, i, mia.spia?.[i])); });
}

function tableau(g) {
  return el('div', { classe: 'griglia tante' }, g.tab.map((x) => carta(x[1], { beni: g.beni[x[0]], classe: g.danni.includes(x[0]) ? 'no' : '' })));
}
function avversario(g, i, spia) {
  const az = g.az.length ? g.az : (spia || []);
  const b = el('div', { classe: 'box altro', style: `--col:${COLORI[g.col]}` }, [
    el('div', { classe: 'fila' }, [el('b', { testo: g.nome }), num('pv', g.tot, 'Punti'), num('mano', g.mano, 'Mano'), num('mil', g.mil, 'Militare'), num('s', g.tab.length, 'Carte giocate')]),
  ]);
  if (az.length) b.appendChild(el('div', { classe: 'azioni' }, az.map((a) => el('img', { src: `img/azioni/${g.col}_${a}.webp`, alt: a }))));
  b.appendChild(el('button', { classe: 'scuro', testo: aperti[i] ? 'Chiudi' : 'Guarda le sue carte', tocca: () => { aperti[i] = !aperti[i]; disegna(); } }));
  if (aperti[i]) b.appendChild(tableau(g));
  return b;
}

function decisione(d, mia, box, fasi, io) {
  const mandata = inviata === d.nd;
  box.appendChild(el('div', { classe: 'titolo', testo: semplice(d.tit) }));
  if (d.max > 1 && d.vinc !== 'azioni') box.appendChild(el('div', { classe: 'piccolo', testo: d.min === d.max ? `Scelte ${sel.length} di ${d.max}` : `Scelte ${sel.length}, massimo ${d.max}` }));
  const nomeCarta = (o) => !o.t || (o.c !== undefined && o.t === CARTE[o.c].n);
  const figure = d.opz.every((o) => (o.c !== undefined && nomeCarta(o)) || (o.a !== undefined && o.id !== 'C'));
  const azioni = d.opz.some((o) => o.a !== undefined);
  if (figure || azioni) {
    const g = el('div', { classe: 'griglia' });
    d.opz.forEach((o, k) => {
      const cl = sel.includes(k) ? 'sel' : 'si';
      if (o.a !== undefined && o.id !== 'C') {
        const src = `img/azioni/${io.col}_${o.id}.webp`;
        const e = el('div', { classe: 'carta ' + cl }, [el('img', { src, alt: o.t, tocca: () => tocca(d, k) })]);
        g.appendChild(e);
      } else if (o.c !== undefined) g.appendChild(carta(o.c, { classe: cl, costo: o.costo, tocca: () => tocca(d, k), beni: o.b ? [o.b] : [] }));
    });
    box.appendChild(g);
  }
  d.opz.forEach((o, k) => {
    if ((figure || azioni) && !(o.id === 'C')) return;
    const x = el('div', { classe: 'voce ' + (sel.includes(k) ? 'sel' : ''), tocca: () => tocca(d, k) });
    if (o.c !== undefined) x.appendChild(el('img', { classe: 'c', src: imgCarta(o.c), alt: '' }));
    if (o.b) x.appendChild(el('i', { classe: TIPI[o.b] || '' }));
    x.appendChild(ricco(o.t || (o.c !== undefined ? CARTE[o.c].n : '')));
    box.appendChild(x);
  });
  box.appendChild(fasi);
  app.appendChild(box);
  // i comandi restano sempre in fondo allo schermo
  const riga = el('div');
  if (mandata) riga.appendChild(el('button', { disabled: true, testo: 'Scelta inviata' }));
  else {
    if (d.min === 0) riga.appendChild(el('button', { classe: 'scuro', testo: d.passa || 'Niente', tocca: () => invia(d, []) }));
    if (d.min > 0 || sel.length) riga.appendChild(el('button', { disabled: !valida(d) || !sel.length, testo: 'Conferma', tocca: () => invia(d, [...sel]) }));
  }
  app.appendChild(el('div', { id: 'barra', 'data-nd': d.nd }, [riga]));
}

function paginaPosto() {
  const v = stato;
  const box = el('div', { classe: 'box' });
  const ia = v.g.map((g, i) => [g, i]).filter(([g]) => g.ia);
  box.appendChild(el('div', { classe: 'titolo', testo: 'La partita è già cominciata' }));
  if (v.fine) box.appendChild(el('div', { testo: 'È finita: aspetta la prossima partita.' }));
  else if (!ia.length) box.appendChild(el('div', { testo: 'Tutti i posti sono occupati. Guarda la TV.' }));
  else {
    box.appendChild(el('div', { testo: 'Puoi prendere il posto di un giocatore guidato dal computer:' }));
    for (const [g, i] of ia) box.appendChild(el('button', { testo: `${g.nome} - ${g.tot} punti`, tocca: (e) => { e.target.disabled = true; manda('posto', { i, nome: nome.trim() }); } }));
  }
  app.appendChild(box);
}
function paginaFine(v) {
  const box = el('div', { classe: 'box mio' }, [el('div', { classe: 'titolo', testo: 'La corsa è finita' })]);
  const L = v.g.map((g) => g).sort((a, b) => b.tot - a.tot);
  for (const g of L) box.appendChild(el('div', { classe: 'fila' }, [el('b', { testo: g.nome, style: `color:${COLORI[g.col]}` }), num('pv', g.tot, 'Punti')]));
  app.appendChild(box);
}
disegna();
if (codice.length === 4 && nome && q.get('entra')) entra();
