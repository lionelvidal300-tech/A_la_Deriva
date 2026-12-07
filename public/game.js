export const cards = {
  cut: { name: 'Corte de marea', icon: '✦', type: 'Ataque', cost: 1, target: 'enemy', text: 'Infligí 7 de daño.' },
  guard: { name: 'Cubierta firme', icon: '⬡', type: 'Defensa', cost: 1, target: 'ally', text: 'Dale 8 de escudo a un aliado.' },
  shove: { name: 'Golpe de cabo', icon: '➵', type: 'Técnica', cost: 1, target: 'enemy', text: 'Infligí 4 de daño. El siguiente ataque contra el enemigo suma 4.' },
  mist: { name: 'Velo de niebla', icon: '◌', type: 'Defensa', cost: 1, target: 'ally', text: 'Dale a un aliado una evasión contra el siguiente golpe.' },
  echo: { name: 'Doble corriente', icon: '≋', type: 'Ataque', cost: 2, target: 'enemy', text: 'Infligí 5 de daño dos veces.' },
  flare: { name: 'Luz del faro', icon: '☼', type: 'Ataque', cost: 1, target: 'enemy', text: 'Infligí 10 de daño.' },
  rescue: { name: 'Cabo de rescate', icon: '❖', type: 'Defensa', cost: 1, target: 'ally', text: 'Curá 6 de vida y dale 4 de escudo a un aliado.' },
};

export const encounters = [
  { name: 'El puente de sal', enemy: 'Vigía de Sal', health: 36, groupHealth: 61, damage: [8, 11, 6], intents: ['Ancla en alto', 'Embestida', 'Barrido'] },
  { name: 'La baliza hundida', enemy: 'Custodio del Bajo', health: 45, groupHealth: 75, damage: [9, 13, 7], intents: ['Golpe de quilla', 'Marea negra', 'Barrido'] },
];

export const choices = {
  light: { name: 'Encender la baliza', card: 'flare', text: 'Reactivás la señal para guiar los barcos. La descarga reduce en 8 la vida del Custodio.' },
  rescue: { name: 'Soltar los amarres', card: 'rescue', text: 'Liberás a los náufragos que quedaron atrapados. Cada tripulante empieza con 5 de escudo.' },
};

export class RuleError extends Error {}

const opening = ['cut', 'guard', 'shove', 'mist', 'echo'];
const reserves = ['cut', 'cut', 'guard', 'shove', 'echo'];

function requireRule(condition, message) {
  if (!condition) throw new RuleError(message);
}

function shuffle(state, deck) {
  for (let i = deck.length - 1; i > 0; i--) {
    state.seed = (Math.imul(1664525, state.seed) + 1013904223) >>> 0;
    const j = state.seed % (i + 1);
    [deck[i], deck[j]] = [deck[j], deck[i]];
  }
  return deck;
}

function player(id) {
  const name = id === 0 ? 'Mara' : 'Ruy';
  return { id, name, maxHp: 38, hp: 38, block: 0, dodge: false, energy: 3, hand: [], pile: [], discard: [] };
}

function startBattle(state) {
  const encounter = encounters[state.chapter];
  const maxHp = state.players.length === 1 ? encounter.health : encounter.groupHealth;
  const hp = maxHp - (state.choice === 'light' ? 8 : 0);
  state.enemy = { maxHp, hp, exposed: false };
  state.round = 1;
  state.active = 0;
  state.phase = 'battle';
  for (const hero of state.players) {
    hero.hp = hero.maxHp;
    hero.block = state.choice === 'rescue' ? 5 : 0;
    hero.dodge = false;
    hero.energy = 3;
    hero.hand = [...opening];
    hero.pile = shuffle(state, [...reserves]);
    hero.discard = [];
    if (state.choice) {
      hero.pile.push(hero.hand.pop());
      hero.hand.push(choices[state.choice].card);
    }
  }
}

export function createGame({ waiting = false, seed = Date.now() } = {}) {
  const state = { seed, phase: 'waiting', version: 0, chapter: 0, choice: null, round: 1, active: 0, players: [player(0)], enemy: null, event: null };
  if (!waiting) startBattle(state);
  return state;
}

export function joinGame(previous) {
  requireRule(previous.phase === 'waiting', 'La sala ya está completa.');
  const state = structuredClone(previous);
  state.players.push(player(1));
  startBattle(state);
  state.version++;
  return state;
}

export function enemyIntent(state) {
  const encounter = encounters[state.chapter];
  const pattern = (state.round - 1) % encounter.damage.length;
  const living = state.players.filter(hero => hero.hp > 0);
  return { name: encounter.intents[pattern], damage: encounter.damage[pattern], target: living[(state.round - 1) % living.length] };
}

export function cardPreview(state, actor, index, target) {
  const hero = state.players[actor];
  const id = hero?.hand[index];
  const card = cards[id];
  if (state.phase !== 'battle' || actor !== state.active || !card || hero.energy < card.cost) return null;
  if (card.target === 'enemy' ? target !== 'enemy' : !Number.isInteger(target) || !state.players[target]?.hp) return null;
  const bonus = state.enemy.exposed ? 4 : 0;
  const recipient = state.players[target];
  const effects = {
    cut: () => `${7 + bonus} de daño`,
    guard: () => `${recipient.name} gana 8 de escudo`,
    shove: () => `${4 + bonus} de daño y deja expuesto al enemigo`,
    mist: () => `${recipient.name} esquiva el próximo ataque`,
    echo: () => `${5 + bonus} + 5 de daño`,
    flare: () => `${10 + bonus} de daño`,
    rescue: () => `${recipient.name} recupera ${Math.min(6, recipient.maxHp - recipient.hp)} de vida y gana 4 de escudo`,
  };
  return { id, card, description: effects[id]() };
}

function strike(enemy, damage) {
  enemy.hp = Math.max(0, enemy.hp - damage - (enemy.exposed ? 4 : 0));
  enemy.exposed = false;
}

const effects = {
  cut: state => strike(state.enemy, 7),
  guard: (state, target) => { state.players[target].block += 8; },
  shove: state => { strike(state.enemy, 4); state.enemy.exposed = true; },
  mist: (state, target) => { state.players[target].dodge = true; },
  echo: state => { strike(state.enemy, 5); strike(state.enemy, 5); },
  flare: state => strike(state.enemy, 10),
  rescue: (state, target) => {
    const hero = state.players[target];
    hero.hp = Math.min(hero.maxHp, hero.hp + 6);
    hero.block += 4;
  },
};

function drawHand(state, hero) {
  hero.discard.push(...hero.hand);
  hero.hand = [];
  while (hero.hand.length < 5) {
    if (!hero.pile.length) hero.pile = shuffle(state, hero.discard.splice(0));
    if (!hero.pile.length) break;
    hero.hand.push(hero.pile.shift());
  }
}

function endTurn(state) {
  const next = state.players.find(hero => hero.id > state.active && hero.hp > 0);
  if (next) {
    state.active = next.id;
    state.event = { kind: 'pass', text: `Turno de ${next.name}.` };
    return;
  }
  const { name, damage, target } = enemyIntent(state);
  const hit = target.dodge ? 0 : Math.max(0, damage - target.block);
  const result = target.dodge ? 'esquiva el golpe' : hit ? `recibe ${hit} de daño` : 'bloquea el golpe';
  target.hp = Math.max(0, target.hp - hit);
  target.dodge = false;
  state.event = { kind: 'enemy', target: target.id, text: `${name}. ${target.name} ${result}.` };
  const first = state.players.find(hero => hero.hp > 0);
  if (!first) {
    state.phase = 'lost';
    return;
  }
  state.round++;
  state.active = first.id;
  for (const hero of state.players) {
    hero.block = 0;
    hero.energy = 3;
    if (hero.hp > 0) drawHand(state, hero);
  }
}

export function applyAction(previous, actor, action) {
  requireRule(action && typeof action === 'object', 'La jugada no es válida.');
  const state = structuredClone(previous);
  switch (action.type) {
    case 'play': {
      requireRule(Number.isInteger(action.index), 'Elegí una carta de tu mano.');
      const preview = cardPreview(state, actor, action.index, action.target);
      requireRule(preview, 'Esa carta o ese objetivo ya no está disponible.');
      const hero = state.players[actor];
      hero.energy -= preview.card.cost;
      hero.discard.push(...hero.hand.splice(action.index, 1));
      effects[preview.id](state, action.target);
      state.event = { kind: 'card', actor, target: action.target, card: preview.id, text: `${hero.name} jugó ${preview.card.name}. ${preview.description}.` };
      if (state.enemy.hp === 0) state.phase = 'victory';
      break;
    }
    case 'end':
      requireRule(state.phase === 'battle' && state.active === actor, 'Esperá tu turno.');
      endTurn(state);
      break;
    case 'continue':
      requireRule(actor === 0 && state.phase === 'victory', 'Quien creó la partida continúa la expedición.');
      state.phase = state.chapter === 0 ? 'crossroads' : 'voyage';
      state.event = null;
      break;
    case 'choose':
      requireRule(actor === 0 && state.phase === 'crossroads' && Object.hasOwn(choices, action.choice), 'Esa decisión no está disponible.');
      state.chapter = 1;
      state.choice = action.choice;
      startBattle(state);
      state.event = { kind: 'story', text: `${choices[action.choice].name}. La tripulación suma ${cards[choices[action.choice].card].name} al mazo.` };
      break;
    case 'restart':
      requireRule(actor === 0 && ['lost', 'voyage'].includes(state.phase), 'La expedición todavía está en curso.');
      state.chapter = 0;
      state.choice = null;
      startBattle(state);
      state.event = null;
      break;
    default:
      throw new RuleError('Acción desconocida.');
  }
  state.version++;
  return state;
}

export function roomView(state) {
  const { seed, players, ...visible } = state;
  return { ...visible, players: players.map(({ pile, discard, ...hero }) => ({ ...hero, pileCount: pile.length, discardCount: discard.length })) };
}
