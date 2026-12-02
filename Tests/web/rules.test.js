// Run with: node --test Tests/web/
const test = require('node:test');
const assert = require('node:assert/strict');
const DotsGame = require('../../docs/rules.js');

const allLines = g => {
  const out = [];
  for (let r = 0; r <= g.size; r++) for (let c = 0; c <= g.size; c++) for (const d of 'ad') out.push(`${d},${r},${c}`);
  return out.filter(l => g.contains(l));
};
const shuffled = a => a.map(v => [Math.random(), v]).sort((x, y) => x[0] - y[0]).map(p => p[1]);

test('closing a square scores, keeps the turn, and can be undone', () => {
  const g = new DotsGame(2);
  for (const l of ['a,0,0', 'a,1,0', 'd,0,0']) assert.deepEqual(g.play(l), []);
  assert.equal(g.currentPlayer, 1);
  assert.deepEqual(g.play('d,0,1'), ['0,0']);
  assert.deepEqual([g.currentPlayer, g.scores], [1, [0, 1]]);
  const u = g.undone();
  assert.deepEqual([u.currentPlayer, u.scores, u.moves.length], [1, [0, 0], 3]);
});
test('illegal moves change nothing', () => {
  const g = new DotsGame(2);
  g.play('a,0,0');
  for (const l of ['a,0,0', 'a,0,2', 'd,-1,0', 'd,2,0']) assert.equal(g.play(l), null);
  assert.deepEqual([g.moves.length, g.currentPlayer], [1, 1]);
});
test('random games always fill the board', () => {
  for (const players of [2, 3, 4, 5]) for (const size of [4, 6, 9]) for (let i = 0; i < 20; i++) {
    const g = new DotsGame(size, players), lines = shuffled(allLines(g));
    assert.equal(lines.length, 2 * size * (size + 1));
    for (const l of lines) {
      assert.equal(g.isOver, false);
      const before = g.currentPlayer, closed = g.play(l);
      assert.equal(g.currentPlayer, closed.length ? before : (before + 1) % players);
    }
    assert.ok(g.isOver && g.winners.length);
    assert.equal(g.scores.reduce((a, b) => a + b), size * size);
  }
});
test('clicks and drags', () => {
  const g = new DotsGame(3);
  assert.equal(g.lineAt(1.5, -0.1), 'a,0,1');
  assert.equal(g.lineAt(2.9, 2.5), 'd,2,3');
  for (const p of [[1.5, 1.5], [1.05, 1.05], [3.5, 1]]) assert.equal(g.lineAt(...p), null);
  assert.equal(g.lineFrom(1, 1, 0.1, 1), 'a,1,0');
  assert.equal(g.lineFrom(1, 1, 1, 0), 'd,0,1');
  for (const p of [[1, 1, 2, 2], [0, 0, -1, 0], [0, 0, 3, 0]]) assert.equal(g.lineFrom(...p), null);
});
