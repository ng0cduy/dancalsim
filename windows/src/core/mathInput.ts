// Natural-display expression editor: a tree of rows with template slots,
// serialized to the linear syntax that mathCore's parser already reads.

export type Node =
  | { k: "t"; s: string; v?: string } // v: what the parser reads when it differs from the shown symbol
  | { k: "frac"; num: Row; den: Row }
  | { k: "sqrt"; arg: Row }
  | { k: "pow"; exp: Row };
export type Row = Node[];
type Template = Exclude<Node, { k: "t" }>;
type Slot = "num" | "den" | "arg" | "exp";
type Step = { node: number; slot: Slot };

export type Editor = { root: Row; path: Step[]; i: number };

const SLOTS: Record<Template["k"], Slot[]> = { frac: ["num", "den"], sqrt: ["arg"], pow: ["exp"] };
const slotsOf = (n: Template): Slot[] => SLOTS[n.k];
const slotRow = (n: Template, s: Slot): Row => (n as unknown as Record<Slot, Row>)[s];

export const newEditor = (root: Row = []): Editor => ({ root, path: [], i: root.length });
export const isEmpty = (ed: Editor) => ed.root.length === 0;
export const cloneRow = (r: Row): Row => JSON.parse(JSON.stringify(r));

function rowAt(root: Row, path: Step[]): Row {
  let row = root;
  for (const st of path) row = slotRow(row[st.node] as Template, st.slot);
  return row;
}
const curRow = (ed: Editor) => rowAt(ed.root, ed.path);
const parentOf = (ed: Editor) => {
  const st = ed.path[ed.path.length - 1];
  const parentPath = ed.path.slice(0, -1);
  return { st, parentPath, parent: rowAt(ed.root, parentPath), node: rowAt(ed.root, parentPath)[st.node] as Template };
};

function enter(ed: Editor, at: number, slot: Slot, end: boolean) {
  const node = curRow(ed)[at] as Template;
  ed.path = [...ed.path, { node: at, slot }];
  ed.i = end ? slotRow(node, slot).length : 0;
}

export function insertToken(ed: Editor, s: string, v?: string) {
  curRow(ed).splice(ed.i, 0, { k: "t", s, v });
  ed.i++;
}

const PULLABLE = /^([0-9.]|π|e|x|y|z|Ans|PreAns|[A-FM])$/;
const pullable = (n: Node) => n.k === "t" && (n.v !== undefined || PULLABLE.test(n.s));

// How many nodes right of position i form one value: a number, a parenthesised call, or a single node.
function valueLength(row: Row, i: number): number {
  const tok = (j: number) => { const n = row[j]; return n?.k === "t" ? n.s : ""; };
  let j = i;
  while (/^[0-9.]$/.test(tok(j))) j++;
  if (j > i) return j - i;
  let depth = 0;
  do {
    if (tok(j).endsWith("(")) depth++;
    else if (tok(j) === ")") depth--;
    j++;
  } while (depth > 0 && j < row.length);
  return Math.min(j, row.length) - i;
}

// wrapRight is Casio's INS: the template takes the value to the right of the cursor.
export function insertTemplate(ed: Editor, kind: Template["k"], wrapRight = false) {
  const row = curRow(ed);
  let pulled: Row = [];
  if (wrapRight) pulled = row.splice(ed.i, valueLength(row, ed.i));
  else if (kind === "frac") {
    let j = ed.i;
    while (j > 0 && pullable(row[j - 1])) j--;
    pulled = row.splice(j, ed.i - j);
    ed.i = j;
  }
  const node: Template =
    kind === "frac" ? { k: "frac", num: pulled, den: [] } :
    kind === "sqrt" ? { k: "sqrt", arg: pulled } : { k: "pow", exp: pulled };
  row.splice(ed.i, 0, node);
  enter(ed, ed.i, kind === "frac" && pulled.length ? "den" : slotsOf(node)[0], false);
}

export function moveLeft(ed: Editor) {
  const row = curRow(ed);
  if (ed.i > 0) {
    const prev = row[ed.i - 1];
    if (prev.k === "t") ed.i--;
    else { const s = slotsOf(prev); enter(ed, ed.i - 1, s[s.length - 1], true); }
    return;
  }
  if (!ed.path.length) return;
  const { st, parentPath, node } = parentOf(ed);
  const slots = slotsOf(node), k = slots.indexOf(st.slot);
  if (k > 0) { ed.path = [...parentPath, { node: st.node, slot: slots[k - 1] }]; ed.i = slotRow(node, slots[k - 1]).length; }
  else { ed.path = parentPath; ed.i = st.node; }
}

export function moveRight(ed: Editor) {
  const row = curRow(ed);
  if (ed.i < row.length) {
    const next = row[ed.i];
    if (next.k === "t") ed.i++;
    else enter(ed, ed.i, slotsOf(next)[0], false);
    return;
  }
  if (!ed.path.length) return;
  const { st, parentPath, node } = parentOf(ed);
  const slots = slotsOf(node), k = slots.indexOf(st.slot);
  if (k < slots.length - 1) { ed.path = [...parentPath, { node: st.node, slot: slots[k + 1] }]; ed.i = 0; }
  else { ed.path = parentPath; ed.i = st.node + 1; }
}

// Moves between numerator and denominator of the innermost fraction. Returns false when there is none.
export function moveVertical(ed: Editor, dir: "up" | "down"): boolean {
  const from = dir === "up" ? "den" : "num", to = dir === "up" ? "num" : "den";
  for (let d = ed.path.length - 1; d >= 0; d--) {
    if (ed.path[d].slot !== from) continue;
    const path = [...ed.path.slice(0, d), { node: ed.path[d].node, slot: to as Slot }];
    ed.path = path;
    ed.i = Math.min(ed.i, rowAt(ed.root, path).length);
    return true;
  }
  return false;
}

// DEL removes the token left of the cursor. At the start of a slot it removes the
// enclosing template and keeps its contents in place, as Casio's natural display does.
export function deleteBack(ed: Editor) {
  const row = curRow(ed);
  if (ed.i > 0) {
    if (row[ed.i - 1].k === "t") { row.splice(ed.i - 1, 1); ed.i--; }
    else moveLeft(ed);
    return;
  }
  if (!ed.path.length) return;
  const { st, parentPath, parent, node } = parentOf(ed);
  const slots = slotsOf(node);
  const before = slots.slice(0, slots.indexOf(st.slot)).reduce((n, s) => n + slotRow(node, s).length, 0);
  parent.splice(st.node, 1, ...slots.flatMap(s => slotRow(node, s)));
  ed.path = parentPath;
  ed.i = st.node + before;
}

export function serialize(row: Row): string {
  // A parenthesis left open inside a slot closes at the end of that slot.
  const slot = (r: Row) => {
    const s = serialize(r);
    return s + ")".repeat(Math.max(0, s.split("(").length - s.split(")").length));
  };
  return row.map(n =>
    n.k === "t" ? n.v ?? n.s :
    n.k === "frac" ? `((${slot(n.num)})/(${slot(n.den)}))` :
    n.k === "sqrt" ? `√(${slot(n.arg)})` : `^(${slot(n.exp)})`
  ).join("");
}

const esc = (s: string) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
const CURSOR = `<span class="cursor-bar"></span>`;

export function renderRow(row: Row, ed?: Editor, path: Step[] = []): string {
  const here = ed && ed.path.length === path.length && ed.path.every((s, d) => s.node === path[d].node && s.slot === path[d].slot);
  const parts = row.map((n, idx) => {
    const sub = (s: Slot) => renderRow(slotRow(n as Template, s), ed, [...path, { node: idx, slot: s }]);
    if (n.k === "t") return n.v ? `<span class="const-sym">${esc(n.s)}</span>` : esc(n.s);
    if (n.k === "frac") return `<span class="nf"><span class="nf-num">${sub("num")}</span><span class="nf-den">${sub("den")}</span></span>`;
    if (n.k === "sqrt") return `<span class="nsqrt"><span class="nsqrt-sign">√</span><span class="nsqrt-arg">${sub("arg")}</span></span>`;
    return `<span class="npow">${sub("exp")}</span>`;
  });
  if (!row.length && path.length) return `<span class="nslot">${here ? CURSOR : ""}</span>`;
  if (here) parts.splice(ed!.i, 0, CURSOR);
  return parts.join("");
}

// Formatted results ("3/4", "-√2/2", "1 1/2", "2π/3 + 1/2i") rendered with stacked fractions.
export function renderResult(text: string): string {
  return esc(text).replace(/([0-9.√π]+)\/(\d+)/g,
    (_, n, d) => `<span class="nf"><span class="nf-num">${n}</span><span class="nf-den">${d}</span></span>`);
}
