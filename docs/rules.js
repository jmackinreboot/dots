// The rules of Dots, matching Sources/DotsCore. Knows nothing about the screen.
// A line is "a,row,col" (across) or "d,row,col" (down), named by its top/left dot.
// A square is "row,col", named by its top-left dot.
class DotsGame {
  constructor(size, playerCount = 2, startingPlayer = 0) {
    Object.assign(this, { size, playerCount, startingPlayer, currentPlayer: startingPlayer });
    this.moves = [];
    this.lines = new Map();
    this.owners = new Map();
  }

  get isOver() { return this.owners.size === this.size ** 2; }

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

  static line(dir, row, col) { return `${dir},${row},${col}`; }

  static parse(line) {
    const [dir, row, col] = line.split(',');
    return { dir, row: +row, col: +col };
  }

  contains(line) {
    const { dir, row, col } = DotsGame.parse(line), n = this.size;
    return row >= 0 && col >= 0 && row <= (dir === 'a' ? n : n - 1) && col <= (dir === 'a' ? n - 1 : n);
  }

  canPlay(line) { return this.contains(line) && !this.lines.has(line); }

  /** Draws a line. Returns the squares it closed, or null if the move isn't allowed. */
  play(line) {
    if (!this.canPlay(line)) return null;
    this.lines.set(line, this.currentPlayer);
    this.moves.push(line);
    const { dir, row, col } = DotsGame.parse(line), n = this.size;
    const closed = [[row, col], dir === 'a' ? [row - 1, col] : [row, col - 1]]
      .filter(([r, c]) => r >= 0 && c >= 0 && r < n && c < n)
      .filter(([r, c]) => [`a,${r},${c}`, `a,${r + 1},${c}`, `d,${r},${c}`, `d,${r},${c + 1}`]
        .every(l => this.lines.has(l)))
      .map(box => box.join(','));
    for (const box of closed) this.owners.set(box, this.currentPlayer);
    if (!closed.length) this.currentPlayer = (this.currentPlayer + 1) % this.playerCount;
    return closed;
  }

  static replay({ size, playerCount, startingPlayer, moves }) {
    const game = new DotsGame(size, playerCount, startingPlayer);
    for (const move of moves) game.play(move);
    return game;
  }

  undone() { return DotsGame.replay({ ...this, moves: this.moves.slice(0, -1) }); }

  /** The line a click lands on, in units of squares with the first dot at (0, 0). */
  lineAt(x, y) {
    const offX = Math.abs(x - Math.round(x)), offY = Math.abs(y - Math.round(y));
    if (Math.min(offX, offY) >= 0.35 || Math.max(offX, offY) <= 0.12) return null;
    const line = offY < offX
      ? DotsGame.line('a', Math.round(y), Math.floor(x))
      : DotsGame.line('d', Math.floor(y), Math.round(x));
    return this.contains(line) ? line : null;
  }

  /** Pulling from a dot toward its neighbour joins them; anything else is a click. */
  lineFrom(x0, y0, x1, y1) {
    const dx = x1 - x0, dy = y1 - y0, length = Math.max(Math.abs(dx), Math.abs(dy));
    const col = Math.round(x0), row = Math.round(y0);
    const onDot = Math.abs(x0 - col) < 0.3 && Math.abs(y0 - row) < 0.3;
    if (!onDot || length <= 0.35) return this.lineAt(x1, y1);
    // Too diagonal or too long to be sure which neighbour was meant.
    if (length >= 1.6 || Math.min(Math.abs(dx), Math.abs(dy)) >= length * 0.6) return null;
    const line = Math.abs(dx) > Math.abs(dy)
      ? DotsGame.line('a', row, dx > 0 ? col : col - 1)
      : DotsGame.line('d', dy > 0 ? row : row - 1, col);
    return this.contains(line) ? line : null;
  }
}
if (typeof module !== 'undefined') module.exports = DotsGame;
