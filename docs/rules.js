// The rules of Dots for any board made of shapes that share sides. Knows nothing about the screen.
// Same play as Sources/DotsCore, which only does squares.

// Each shape lists the polygons that tile its board. Neighbouring dots are always 1 apart.
const H = Math.sqrt(3) / 2;
const SHAPES = {
  square: {
    plural: 'squares', sizes: [4, 6, 9],
    cell: (r, c) => [[[c, r], [c + 1, r], [c + 1, r + 1], [c, r + 1]]],
  },
  triangle: {
    // Every other row of dots is nudged half a step, so each row of cells is a strip of triangles.
    plural: 'triangles', sizes: [3, 5, 7],
    cell: (r, c) => {
      const top = c + (r % 2) / 2, low = c + ((r + 1) % 2) / 2, y = r * H, y2 = (r + 1) * H;
      return r % 2
        ? [[[top, y], [low + 1, y2], [low, y2]], [[top, y], [top + 1, y], [low + 1, y2]]]
        : [[[top, y], [top + 1, y], [low, y2]], [[top + 1, y], [low + 1, y2], [low, y2]]];
    },
  },
  hexagon: {
    plural: 'hexagons', sizes: [3, 5, 7],
    cell: (r, c) => {
      const x = (2 * c + 1 + (r % 2)) * H, y = 1 + r * 1.5;
      return [[[x, y - 1], [x + H, y - .5], [x + H, y + .5], [x, y + 1], [x - H, y + .5], [x - H, y - .5]]];
    },
  },
};

/** dots: [x, y]. lines: { a, b, cells }, a and b being dots. cells: { corners, center, lines }. */
function makeBoard(shape, size) {
  const dots = [], lines = [], cells = [], dotIds = new Map(), lineIds = new Map();
  const idFor = (map, key, list, make) => {
    if (!map.has(key)) { map.set(key, list.length); list.push(make()); }
    return map.get(key);
  };
  for (let r = 0; r < size; r++) for (let c = 0; c < size; c++) for (const corners of SHAPES[shape].cell(r, c)) {
    const ids = corners.map(p => idFor(dotIds, p.map(v => Math.round(v * 1000)).join(), dots, () => p));
    const sides = ids.map((id, i) => {
      const next = ids[(i + 1) % ids.length], a = Math.min(id, next), b = Math.max(id, next);
      return idFor(lineIds, `${a}-${b}`, lines, () => ({ a, b, cells: [] }));
    });
    for (const side of sides) lines[side].cells.push(cells.length);
    const center = [0, 1].map(k => corners.reduce((sum, p) => sum + p[k], 0) / corners.length);
    cells.push({ corners, center, lines: sides });
  }
  return { dots, lines, cells };
}

/** Lines and cells are numbers: their positions in board.lines and board.cells. */
class DotsGame {
  constructor(shape, size, playerCount = 2, startingPlayer = 0) {
    Object.assign(this, { shape, size, playerCount, startingPlayer, currentPlayer: startingPlayer });
    this.board = makeBoard(shape, size);
    this.moves = [];
    this.lines = new Map();
    this.owners = new Map();
  }

  get isOver() { return this.owners.size === this.board.cells.length; }

  get scores() {
    const scores = Array(this.playerCount).fill(0);
    for (const owner of this.owners.values()) scores[owner]++;
    return scores;
  }

  /** Everyone sharing the top score; empty until the game ends. */
  get winners() {
    if (!this.isOver) return [];
    const scores = this.scores, best = Math.max(...scores);
    return scores.flatMap((s, i) => (s === best ? [i] : []));
  }

  canPlay(line) { return line in this.board.lines && !this.lines.has(line); }

  /** Draws a line. Returns the cells it closed, or null if the move isn't allowed. */
  play(line) {
    if (!this.canPlay(line)) return null;
    this.lines.set(line, this.currentPlayer);
    this.moves.push(line);
    const closed = this.board.lines[line].cells
      .filter(cell => this.board.cells[cell].lines.every(l => this.lines.has(l)));
    for (const cell of closed) this.owners.set(cell, this.currentPlayer);
    if (!closed.length) this.currentPlayer = (this.currentPlayer + 1) % this.playerCount;
    return closed;
  }

  static replay({ shape, size, playerCount, startingPlayer, moves }) {
    const game = new DotsGame(shape, size, playerCount, startingPlayer);
    for (const move of moves) game.play(move);
    return game;
  }

  undone() { return DotsGame.replay({ ...this, moves: this.moves.slice(0, -1) }); }

  /** The line a click lands on, or null if it's too far from any, or a toss-up between two. */
  lineAt(x, y) {
    const { dots, lines } = this.board;
    let best = null, nearest = Infinity, second = Infinity;
    lines.forEach(({ a, b }, i) => {
      const [ax, ay] = dots[a], dx = dots[b][0] - ax, dy = dots[b][1] - ay;
      const t = Math.max(0, Math.min(1, (x - ax) * dx + (y - ay) * dy)); // lines are 1 long
      const d = Math.hypot(x - ax - t * dx, y - ay - t * dy);
      if (d < nearest) { second = nearest; nearest = d; best = i; } else if (d < second) second = d;
    });
    return nearest < 0.35 && second - nearest > 0.06 ? best : null;
  }

  /** Pulling from a dot toward its neighbour joins them; anything else is a click. */
  lineFrom(x0, y0, x1, y1) {
    const { dots, lines } = this.board, dx = x1 - x0, dy = y1 - y0, length = Math.hypot(dx, dy);
    const from = dots.findIndex(([x, y]) => Math.hypot(x - x0, y - y0) < 0.35);
    if (from < 0 || length <= 0.35) return this.lineAt(x1, y1);
    if (length >= 1.6) return null; // too long to be sure which neighbour was meant
    const found = lines.findIndex(({ a, b }) => {
      if (a !== from && b !== from) return false;
      const to = dots[a === from ? b : a];
      return (to[0] - dots[from][0]) * dx + (to[1] - dots[from][1]) * dy > 0.87 * length; // within 30 degrees
    });
    return found < 0 ? null : found;
  }
}
if (typeof module !== 'undefined') module.exports = { DotsGame, SHAPES };
