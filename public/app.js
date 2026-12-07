import { applyAction, cardPreview, cards, choices, createGame, encounters, enemyIntent } from './game.js';

const game = document.querySelector('#game');
const soloTab = document.querySelector('#solo-mode');
const lanTab = document.querySelector('#lan-mode');
const announcer = document.querySelector('#announcer');
const invite = (new URLSearchParams(location.search).get('sala') ?? '').toUpperCase().replace(/[^A-Z2-9]/g, '').slice(0, 5);
const soloKey = 'a-la-deriva:solo:v1';
const roomKey = 'a-la-deriva:lan:v1';
let solo = readStorage(soloKey) ?? createGame();
let room = readStorage(roomKey);
if (invite && room?.code !== invite) room = null;
let mode = invite ? 'lan' : 'solo';
let roomState = null;
let selected = null;
let target = null;
let busy = false;
let notice = '';
let enteredCode = invite;
let polling = false;

function readStorage(key) {
  try { return JSON.parse(localStorage.getItem(key)); } catch { return null; }
}

function writeStorage(key, value) {
  try {
    if (value === null) localStorage.removeItem(key);
    else localStorage.setItem(key, JSON.stringify(value));
  } catch { /* The current game can continue with storage disabled. */ }
}

function safe(value) {
  return String(value).replace(/[&<>"']/g, char => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[char]);
}

function stateNow() {
  return mode === 'solo' ? solo : roomState;
}

function myActor() {
  return mode === 'solo' ? 0 : room?.actor;
}

function clearSelection() {
  selected = null;
  target = null;
}

function switchMode(next) {
  if (mode === next || busy) return;
  mode = next;
  notice = '';
  clearSelection();
  render();
  void pollRoom();
}

function meter(hp, maxHp) {
  return `<span class="meter" aria-hidden="true"><span style="width:${100 * hp / maxHp}%"></span></span>`;
}

function statuses(hero) {
  const active = [];
  if (hero.block) active.push(`<span class="status">⬡ ${hero.block} escudo</span>`);
  if (hero.dodge) active.push('<span class="status">◌ Evasión</span>');
  return active.join('');
}

function heroFigure(hero, allowed, isActive) {
  const image = hero.id === 0 ? 'mara' : 'ruy';
  return `<button type="button" id="target-${hero.id}" class="unit hero hero-${hero.id}${hero.hp === 0 ? ' down' : ''}${isActive ? ' active' : ''}${allowed ? ' available' : ''}" data-target="${hero.id}" aria-pressed="${target === hero.id}" ${allowed ? '' : 'disabled'}>
    <span class="unit-info"><span class="unit-line"><strong>${hero.name}</strong><span>${hero.hp}/${hero.maxHp} PV</span></span>${meter(hero.hp, hero.maxHp)}<span class="statuses">${statuses(hero)}</span></span>
    <img class="sprite" src="/assets/${image}.webp" alt="" draggable="false"><span class="effect" aria-hidden="true"></span>
  </button>`;
}

function enemyFigure(state, allowed) {
  const { enemy } = state;
  const { name, damage, target: victim } = state.phase === 'battle' ? enemyIntent(state) : {};
  return `<button type="button" id="target-enemy" class="unit enemy${enemy.hp === 0 ? ' down' : ''}${allowed ? ' available' : ''}" data-target="enemy" aria-pressed="${target === 'enemy'}" ${allowed ? '' : 'disabled'}>
    <span class="unit-info"><span class="unit-line"><strong>${encounters[state.chapter].enemy}</strong><span>${enemy.hp}/${enemy.maxHp} PV</span></span>${meter(enemy.hp, enemy.maxHp)}
      <span class="statuses">${name ? `<span class="intent">⚔ ${name} · ${damage} → ${victim.name}</span>` : ''}${enemy.exposed ? '<span class="status">Expuesto</span>' : ''}</span>
    </span><img class="sprite" src="/assets/watch.webp" alt="" draggable="false"><span class="effect" aria-hidden="true"></span>
  </button>`;
}

function cardButton(id, index, canPlay, energy) {
  const card = cards[id];
  return `<button type="button" id="card-${index}" class="card card-${id}" data-card="${index}" aria-pressed="${selected === index}" ${canPlay && energy >= card.cost ? '' : 'disabled'} aria-label="${card.name}. ${card.cost} de energía. ${card.text}">
    <span class="card-head"><span class="cost">${card.cost}</span><strong>${card.name}</strong></span>
    <span class="card-art" aria-hidden="true"><span>${card.icon}</span></span>
    <span class="card-copy">${card.text}</span>
    <span class="card-type">${card.type}</span>
  </button>`;
}

function heading(eyebrow, title, intro) {
  return `<section class="heading"><p class="eyebrow">${eyebrow}</p><h1>${title}</h1><p class="lede">${intro}</p></section>`;
}

function renderBattle(state, actor) {
  const hero = state.players[actor];
  const myTurn = state.phase === 'battle' && state.active === actor;
  const playable = myTurn && !busy;
  const chosen = hero.hand[selected];
  const preview = selected !== null && target !== null ? cardPreview(state, actor, selected, target) : null;
  const allyTarget = chosen && cards[chosen].target === 'ally' && playable;
  const enemyTarget = chosen && cards[chosen].target === 'enemy' && playable;
  const chapterIntro = state.chapter === 0 ? 'Una luz persiste sobre el Bajo del Silencio. Para alcanzarla, tenés que cruzar el puente.' : 'La marea bajó. La vieja baliza guarda el paso de regreso al puerto.';
  const turnLabel = myTurn ? 'Tu turno' : `Turno de ${state.players[state.active].name}`;
  const pile = hero.pileCount ?? hero.pile.length;
  const discard = hero.discardCount ?? hero.discard.length;
  let instruction = chosen ? `Elegí ${allyTarget ? 'a un tripulante' : 'al enemigo'}.` : 'Elegí una carta para preparar tu jugada.';
  if (preview) instruction = preview.description;
  if (!myTurn) instruction = 'Podés consultar la intención del enemigo mientras esperás.';
  return `${heading(`Bajo del Silencio <span aria-hidden="true">/</span> Tramo ${state.chapter + 1} de 2`, encounters[state.chapter].name, chapterIntro)}
    <div class="combat-frame">
      <div class="combat-top"><span>Ronda ${state.round}</span><span class="turn-banner"><span aria-hidden="true">◇</span> ${state.phase === 'battle' ? turnLabel : 'Combate terminado'} <span aria-hidden="true">◇</span></span><span>${mode === 'solo' ? 'En solitario' : `Sala ${room.code}`}</span></div>
      <section class="arena chapter-${state.chapter} ${state.players.length > 1 ? 'with-crew' : ''}" aria-label="Escenario del combate">
        ${state.players.map(member => heroFigure(member, allyTarget && member.hp > 0, state.active === member.id)).join('')}
        ${enemyFigure(state, enemyTarget)}
        ${state.phase === 'victory' || state.phase === 'lost' ? battleResult(state, actor) : ''}
      </section>
      <div class="battle-log"><span aria-hidden="true">◈</span> ${safe(state.event?.text ?? 'El Vigía bloquea la entrada al faro.')}</div>
    </div>
    ${state.phase === 'battle' ? `<section class="hand-zone" aria-label="Mano de cartas">
      <div class="hand-top"><div class="energy"><span class="energy-value">${hero.energy}<span>/3</span></span><div><strong>Energía</strong><span>${hero.name} · ${pile} mazo · ${discard} descarte</span></div></div><button id="end" class="secondary" data-action="end" type="button" ${playable ? '' : 'disabled'}>Terminar turno <span aria-hidden="true">→</span></button></div>
      <div class="hand" tabindex="0" aria-label="Cartas disponibles">${hero.hand.map((id, index) => cardButton(id, index, playable, hero.energy)).join('') || '<p>Ya jugaste todas tus cartas.</p>'}</div>
      <div class="play-bar"><p>${safe(instruction)}</p><button id="confirm" class="primary" type="button" data-action="play" ${preview && playable ? '' : 'disabled'}>Jugar carta</button></div>
    </section>` : ''}`;
}

function battleResult(state, actor) {
  const win = state.phase === 'victory';
  const button = win ? state.chapter === 0 ? 'Subir al faro' : 'Volver al puerto' : 'Reintentar la expedición';
  return `<div class="result"><h2>${win ? 'Victoria' : 'La marea te arrastró'}</h2>
    ${actor === 0 ? `<button class="primary" type="button" data-action="${win ? 'continue' : 'restart'}">${button} →</button>` : '<p>Esperando a quien creó la partida.</p>'}</div>`;
}

function renderStory(state, actor) {
  const choice = state.phase === 'crossroads';
  const ending = state.choice === 'light' ? 'Con la baliza encendida, los barcos vuelven a encontrar el puerto. Una campana suena a lo lejos.' : 'Los náufragos llegan vivos a puerto. Reman junto a tu tripulación mientras el faro se pierde en la niebla.';
  return `${heading('Bajo del Silencio', choice ? 'La última luz' : 'Rumbo a casa', choice ? 'El combustible alcanza para encender la baliza o accionar el torno que sostiene las embarcaciones. La marea está subiendo.' : ending)}
    <section class="story-panel">
      ${choice ? `<div class="choices">${Object.entries(choices).map(([key, option]) => `<button type="button" class="choice" data-choice="${key}" ${actor === 0 && !busy ? '' : 'disabled'}>
        <span class="choice-symbol" aria-hidden="true">${cards[option.card].icon}</span><strong>${option.name}</strong><span>${option.text}</span><span class="choice-card">+ ${cards[option.card].name}</span></button>`).join('')}</div>` : `<p>Expedición completada</p>${actor === 0 ? '<button class="primary" type="button" data-action="restart">Volver a zarpar</button>' : ''}`}
      ${actor === 1 ? '<p>Esperando a quien creó la partida.</p>' : ''}
    </section>`;
}

function renderLobby(state) {
  if (room) {
    return `${heading('Cooperativo en red local', 'Sala de tripulación', 'Abrí el juego en otro dispositivo conectado a la misma red e ingresá el código de la sala.')}
      <section class="lobby"><div class="lobby-card"><p class="eyebrow">Código de sala</p><p class="room-code">${safe(room.code)}</p>
      <p>${state?.phase === 'waiting' ? 'Esperando a un segundo tripulante…' : 'Buscando la partida…'}</p>
      <div class="lobby-actions"><button id="copy" class="primary" type="button">Copiar código</button><button id="leave" class="secondary" type="button">Salir de la sala</button></div></div></section>`;
  }
  return `${heading('Cooperativo en red local', 'Sala de tripulación', 'Jugá la expedición de a dos desde PC, celular o tablet, en la misma red.')}
    <section class="lobby">
      <div class="lobby-card"><h2>Crear sala</h2><p>Creá una partida y compartí el código con tu compañero.</p><button id="create" class="primary" type="button" ${busy ? 'disabled' : ''}>Crear sala</button></div>
      <form id="join" class="lobby-card"><h2>Unirse a una sala</h2><label for="code">Código de sala</label><input id="code" name="code" required minlength="5" maxlength="5" pattern="[A-Za-z2-9]{5}" placeholder="ABCDE" autocomplete="off" autocapitalize="characters" spellcheck="false" value="${safe(enteredCode)}"><button class="secondary" ${busy ? 'disabled' : ''}>Unirme</button></form>
    </section>`;
}

function render() {
  const focus = document.activeElement;
  const focusId = game.contains(focus) ? focus.id : '';
  const handScroll = game.querySelector('.hand')?.scrollLeft ?? 0;
  const state = stateNow();
  const actor = myActor();
  soloTab.setAttribute('aria-pressed', String(mode === 'solo'));
  lanTab.setAttribute('aria-pressed', String(mode === 'lan'));
  let content;
  if (!state || state.phase === 'waiting') content = renderLobby(state);
  else if (['crossroads', 'voyage'].includes(state.phase)) content = renderStory(state, actor);
  else content = renderBattle(state, actor);
  const roomTools = mode === 'lan' && state && state.phase !== 'waiting' ? '<div class="session-tools"><button id="leave" class="link-button" type="button">Salir de la sala</button></div>' : '';
  game.innerHTML = `${content}${notice ? `<p class="notice" role="status">${safe(notice)}</p>` : ''}${roomTools}`;
  const hand = game.querySelector('.hand');
  if (hand) hand.scrollLeft = handScroll;
  const previous = focusId ? document.getElementById(focusId) : null;
  if (previous && !previous.disabled) previous.focus({ preventScroll: true });
}

function animate(event) {
  if (!event) return;
  announcer.textContent = event.text;
  if (event.kind === 'enemy') {
    game.querySelector('#target-enemy')?.classList.add('lunge');
    game.querySelector(`#target-${event.target}`)?.classList.add('struck');
  }
  if (event.kind !== 'card') return;
  const unit = game.querySelector(`#target-${event.target}`);
  if (event.target === 'enemy') {
    game.querySelector(`#target-${event.actor}`)?.classList.add('lunge');
    unit?.classList.add('struck', `fx-${event.card}`);
  } else {
    unit?.classList.add('protected', `fx-${event.card}`);
  }
}

async function api(path, { method = 'GET', token, body } = {}) {
  const headers = {};
  if (token) headers['x-room-token'] = token;
  if (body) headers['content-type'] = 'application/json';
  const response = await fetch(path, { method, headers, body: JSON.stringify(body), signal: AbortSignal.timeout(8000) });
  const data = await response.json();
  if (!response.ok) throw Object.assign(new Error(data.error), { status: response.status });
  return data;
}

function showError(error) {
  notice = error.status ? error.message : 'No se pudo conectar. Revisá la red y volvé a intentar.';
}

async function pollRoom() {
  if (mode !== 'lan' || !room || busy || polling) return;
  const session = room;
  polling = true;
  try {
    const { state } = await api(`/api/rooms/${session.code}`, { token: session.token });
    if (mode !== 'lan' || session !== room || busy) return;
    const changed = !roomState || state.version > roomState.version;
    if (changed) {
      roomState = state;
      clearSelection();
    }
    if (changed || notice === 'Conexión interrumpida. Reintentando…') {
      notice = '';
      render();
      if (changed) animate(state.event);
    }
  } catch (error) {
    if (mode !== 'lan' || session !== room) return;
    if ([403, 404].includes(error.status)) {
      forgetRoom();
      showError(error);
    } else {
      notice = 'Conexión interrumpida. Reintentando…';
    }
    render();
  } finally {
    polling = false;
  }
}

function forgetRoom() {
  room = null;
  roomState = null;
  writeStorage(roomKey, null);
  clearSelection();
}

async function leaveRoom() {
  busy = true;
  notice = '';
  try {
    await api(`/api/rooms/${room.code}`, { method: 'DELETE', token: room.token });
    forgetRoom();
  } catch (error) {
    if ([403, 404].includes(error.status)) forgetRoom();
    else showError(error);
  } finally {
    busy = false;
    render();
  }
}

async function connect(code) {
  if (busy) return;
  busy = true;
  notice = '';
  render();
  try {
    const data = await api(code ? `/api/rooms/${code}/join` : '/api/rooms', { method: 'POST' });
    room = { code: data.code, actor: data.actor, token: data.token };
    roomState = data.state;
    writeStorage(roomKey, room);
  } catch (error) {
    showError(error);
  } finally {
    busy = false;
    render();
  }
}

async function act(action) {
  if (busy) return;
  const state = stateNow();
  const actor = myActor();
  busy = true;
  notice = '';
  let received = null;
  if (mode === 'lan') render();
  try {
    if (mode === 'solo') {
      received = applyAction(state, actor, action);
      solo = received;
      writeStorage(soloKey, solo);
    } else {
      const result = await api(`/api/rooms/${room.code}/action`, { method: 'POST', token: room.token, body: { version: state.version, action } });
      received = result.state;
      roomState = received;
    }
    clearSelection();
  } catch (error) {
    if (mode === 'lan') showError(error);
    else notice = error.message;
  } finally {
    busy = false;
    render();
    if (received) animate(received.event);
    else void pollRoom();
  }
}

async function copyCode() {
  const code = room.code;
  try {
    await navigator.clipboard.writeText(code);
    notice = 'Código copiado.';
  } catch {
    notice = `Código de sala · ${code}`;
  }
  if (room?.code === code) render();
}

soloTab.addEventListener('click', () => switchMode('solo'));
lanTab.addEventListener('click', () => switchMode('lan'));
document.querySelector('#help-button').addEventListener('click', () => document.querySelector('#help').showModal());
game.addEventListener('input', event => {
  if (event.target.id === 'code') enteredCode = event.target.value;
});
game.addEventListener('submit', event => {
  if (event.target.id !== 'join') return;
  event.preventDefault();
  void connect(enteredCode.trim().toUpperCase());
});
game.addEventListener('click', event => {
  const button = event.target.closest('button');
  if (!button || button.disabled || busy) return;
  const { card, target: picked, action, choice } = button.dataset;
  if (button.id === 'create') void connect();
  else if (button.id === 'copy') void copyCode();
  else if (button.id === 'leave') void leaveRoom();
  else if (card !== undefined) {
    selected = Number(card) === selected ? null : Number(card);
    target = null;
    render();
  } else if (picked !== undefined) {
    target = picked === 'enemy' ? picked : Number(picked);
    render();
  } else if (choice) void act({ type: 'choose', choice });
  else if (action === 'play') void act({ type: action, index: selected, target });
  else if (action) void act({ type: action });
});

render();
void pollRoom();
setInterval(pollRoom, 850);
