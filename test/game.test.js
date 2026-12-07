import assert from 'node:assert/strict';
import test from 'node:test';
import { applyAction, cardPreview, choices, createGame, enemyIntent, joinGame, RuleError } from '../public/game.js';

const play = (game, actor, id, target) => applyAction(game, actor, { type: 'play', index: game.players[actor].hand.indexOf(id), target });
const end = (game, actor = 0) => applyAction(game, actor, { type: 'end' });

function winBattle(start) {
  let state = start;
  for (let step = 0; state.phase === 'battle' && step < 30; step++) {
    const { active } = state;
    const { hand } = state.players[active];
    const attack = ['flare', 'cut', 'shove', 'echo'].find(card => cardPreview(state, active, hand.indexOf(card), 'enemy'));
    state = attack ? play(state, active, attack, 'enemy') : end(state, active);
  }
  assert.equal(state.phase, 'victory');
  return state;
}

test('cards enforce costs and targets and preview exposure damage', () => {
  const initial = createGame({ seed: 4 });
  assert.throws(() => play(initial, 0, 'guard', 'enemy'), RuleError);
  assert.throws(() => applyAction(initial, 1, { type: 'play', index: 0, target: 'enemy' }), RuleError);
  const exposed = play(initial, 0, 'shove', 'enemy');
  assert.equal(exposed.enemy.exposed, true);
  assert.equal(cardPreview(exposed, 0, exposed.players[0].hand.indexOf('echo'), 'enemy').description, '9 + 5 de daño');
  const hit = play(exposed, 0, 'echo', 'enemy');
  assert.equal(hit.enemy.hp, initial.enemy.hp - 18);
  assert.equal(hit.players[0].energy, 0);
  assert.throws(() => play(hit, 0, 'cut', 'enemy'), RuleError);
  assert.equal(initial.players[0].hand.length, 5);
});

test('LAN rotates turns, shields an ally and refills both hands after the enemy', () => {
  const initial = joinGame(createGame({ waiting: true, seed: 4 }));
  assert.equal(enemyIntent(initial).target.id, 0);
  const shielded = play(initial, 0, 'guard', 0);
  const guestTurn = end(shielded);
  assert.equal(guestTurn.active, 1);
  assert.equal(guestTurn.round, 1);
  assert.throws(() => end(guestTurn), RuleError);
  const secondRound = end(guestTurn, 1);
  assert.equal(secondRound.active, 0);
  assert.equal(secondRound.round, 2);
  assert.equal(secondRound.players[0].hp, initial.players[0].hp);
  assert.equal(secondRound.players[0].block, 0);
  assert.equal(enemyIntent(secondRound).target.id, 1);
  assert.ok(secondRound.players.every(hero => hero.hand.length === 5 && hero.energy === 3));
});

for (const choice of Object.keys(choices)) {
  test(`campaign completes after choice ${choice}`, () => {
    let state = winBattle(createGame({ seed: 42 }));
    state = applyAction(state, 0, { type: 'continue' });
    assert.equal(state.phase, 'crossroads');
    assert.throws(() => applyAction(state, 1, { type: 'choose', choice }), RuleError);
    state = applyAction(state, 0, { type: 'choose', choice });
    assert.ok(state.players[0].hand.includes(choices[choice].card));
    assert.equal(state.enemy.maxHp - state.enemy.hp, choice === 'light' ? 8 : 0);
    assert.equal(state.players[0].block, choice === 'rescue' ? 5 : 0);
    state = applyAction(winBattle(state), 0, { type: 'continue' });
    assert.equal(state.phase, 'voyage');
    assert.equal(state.choice, choice);
    state = applyAction(state, 0, { type: 'restart' });
    assert.equal(state.chapter, 0);
    assert.equal(state.choice, null);
  });
}
