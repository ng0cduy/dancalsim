import "./styles.css";
import {
  AngleUnit, Complex, DisplayFormat, EvalContext, evaluateExpr, evaluateReal, formatDecimal, formatNumber
} from "./core/mathCore.ts";
import {
  DistributionCalc, MatrixCalc, VectorCalc,
  evaluateLimit, evaluateSpreadsheet, linearReg, numericalSolve, oneVarStats,
  primeFactorize, recurringDecimal, solveInequality, solveLinearSystem, solvePolynomial, solveTVM
} from "./core/solvers.ts";
import { CONSTANT_GROUPS, CONVERSIONS, UNIT_GROUPS, convertUnit, searchElements } from "./core/lookup.ts";
import {
  evalAtX, findIntersections, findZeros, sampleFunction, sampleParametric, samplePolar, tangentAt
} from "./core/graphEngine.ts";
import {
  Editor, Row, cloneRow, deleteBack, insertTemplate, insertToken, isEmpty, moveLeft, moveRight,
  moveVertical, newEditor, renderResult, renderRow, serialize
} from "./core/mathInput.ts";
import { Lang, translate } from "./core/i18n.ts";
import { KEY_CAPTIONS, TOPICS } from "./core/help.ts";

// Safe Tauri invoke (works inside Tauri Windows app & degrades gracefully in browser preview)
async function setNativeAlwaysOnTop(enabled: boolean) {
  try {
    const mod = await import("@tauri-apps/api/core");
    await mod.invoke("set_always_on_top", { enabled });
  } catch { /* browser preview */ }
}

type Mode =
  | "HOME" | "COMP" | "GRAPH" | "EQN" | "INEQ" | "VECTOR" | "MATRIX"
  | "STAT" | "DIST" | "CMPLX" | "TABLE" | "BASE-N" | "LIMIT" | "VERIF"
  | "RATIO" | "MATHBOX" | "SHEET" | "TVM" | "CONST" | "CONV" | "ELEM" | "VARS" | "CATALOG";

const HOME_MODES: { id: Mode; label: string }[] = [
  { id: "COMP", label: "COMP" }, { id: "GRAPH", label: "GRAPH" },
  { id: "EQN", label: "EQN" }, { id: "INEQ", label: "INEQ" },
  { id: "VECTOR", label: "VECTOR" }, { id: "MATRIX", label: "MATRIX" },
  { id: "STAT", label: "STAT" }, { id: "DIST", label: "DIST" },
  { id: "CMPLX", label: "CMPLX" }, { id: "TABLE", label: "TABLE" },
  { id: "BASE-N", label: "BASE-N" }, { id: "LIMIT", label: "LIM" },
  { id: "VERIF", label: "VERIF" }, { id: "RATIO", label: "RATIO" },
  { id: "MATHBOX", label: "M.BOX" }, { id: "SHEET", label: "SHEET" },
  { id: "TVM", label: "TVM" }, { id: "ELEM", label: "ELEMENTS" },
  { id: "CONST", label: "CONST" }, { id: "CONV", label: "CONVERT" }
];
// Screens opened on top of the calculator; AC returns from them to COMP or CMPLX.
const OVERLAYS: Mode[] = ["HOME", "CONST", "CONV", "ELEM", "VARS", "CATALOG"];

type ThemeId = "flexio" | "white-red" | "white-blue" | "dark" | "custom";

const state = {
  mode: "COMP" as Mode,
  prevMode: "COMP" as Mode,
  lang: ((localStorage.getItem("CasioSim.lang") as Lang) || (navigator.language.startsWith("vi") ? "vi" : "en")) as Lang,
  theme: ((localStorage.getItem("CasioSim.theme.v2") as ThemeId) || "flexio") as ThemeId,
  customBody: localStorage.getItem("CasioSim.cBody") || "#f7f0f2",
  customKey: localStorage.getItem("CasioSim.cKey") || "#c72938",
  customAccent: localStorage.getItem("CasioSim.cAcc") || "#e65245",
  alwaysOnTop: false,
  isShift: false,
  isAlpha: false,
  isSto: false,
  isHyp: false,
  isIns: false,
  angleUnit: "D" as AngleUnit,
  format: "Standard" as DisplayFormat,
  complexPolar: false,

  ed: newEditor() as Editor,
  // True right after "=": the next key starts a new expression, as on a real calculator.
  fresh: false,
  // Value of the expression on screen; null as soon as the expression is edited.
  lastVal: null as Complex | null,
  pair: undefined as EvalContext["pair"],
  formatted: "0",
  error: null as string | null,
  history: [] as { row: Row; val: Complex; pair: EvalContext["pair"]; formatted: string; cleared?: boolean }[],
  vars: { Ans: Complex.zero, PreAns: Complex.zero, M: Complex.zero, A: Complex.zero, B: Complex.zero, C: Complex.zero, D: Complex.zero, E: Complex.zero, F: Complex.zero, x: Complex.zero, y: Complex.zero, z: Complex.zero } as Record<string, Complex>,

  // SHIFT+SOLVE & CALC
  solvePrompt: null as null | "SOLVE" | "CALC",
  solveEq: "2^x + x = 10",
  solveInit: "2",
  // False until the user types a value, so the first key replaces the suggested one.
  solveTyped: false,
  solveOut: "",
  solveRes: "",

  // Graph
  graphEditor: false,
  graphMode: "Func" as "Func" | "Param" | "Polar",
  graphFuncs: [
    { name: "Y₁", expr: "sin(x)", on: true, color: "#1a62c6" },
    { name: "Y₂", expr: "0.25x^2 - 1", on: true, color: "#d13636" },
    { name: "Y₃", expr: "", on: false, color: "#1e8e4b" },
    { name: "Y₄", expr: "", on: false, color: "#8a3ab9" }
  ],
  paramX: "3cos(t)", paramY: "3sin(t)", paramTMin: "0", paramTMax: "2pi",
  polarR: "3cos(3t)", polarTMax: "2pi",
  xMin: -8, xMax: 8, yMin: -5, yMax: 5,
  traceOn: false, traceX: 0, traceIdx: 0,
  showTangent: false, showShade: false, shadeA: "0", shadeB: "3.14159",
  splitTable: false,

  // Equation
  eqSub: "poly2" as "simul2" | "simul3" | "simul4" | "poly2" | "poly3" | "poly4",
  polyC: ["1", "-5", "6", "0", "0"],
  simC: [["2", "1", "0", "0", "5"], ["1", "-1", "0", "0", "1"], ["0", "0", "1", "0", "3"], ["0", "0", "0", "1", "4"]],
  eqOut: [] as string[],
  eqRoots: [] as Complex[],

  // Ineq
  ineqDeg: 2, ineqSign: ">" as ">" | "<" | "≥" | "≤", ineqC: ["1", "-5", "6", "0"], ineqOut: "",

  // Vector
  vec3D: true, vecA: ["1", "2", "3"], vecB: ["4", "5", "6"], vecOp: "cross", vecOut: "",

  // Matrix
  matN: 2,
  matA: [["1", "2", "0", "0"], ["3", "4", "0", "0"], ["0", "0", "1", "0"], ["0", "0", "0", "1"]],
  matB: [["2", "0", "0", "0"], ["1", "2", "0", "0"], ["0", "0", "1", "0"], ["0", "0", "0", "1"]],
  matOp: "mul", matOut: [] as string[],

  // Stat & Dist
  stat2Var: false, statX: "2, 4, 6, 8, 10", statY: "3, 7, 11, 15, 19", statOut: [] as string[],
  distType: "normalCD", distP1: "-1", distP2: "1", distP3: "0", distP4: "1", distOut: "",

  // Table, Base-N, Lim, Verify, Ratio, MathBox, Sheet, TVM, Conv
  tblFx: "x^2 - 2x", tblStart: "0", tblEnd: "5", tblStep: "1", tblRows: [] as { x: number; y: string }[],
  baseCur: 10 as 10 | 16 | 2 | 8, baseVal: 255, baseStr: "255",
  limExpr: "sin(x)/x", limTarget: "0", limDir: "both" as "both" | "right" | "left" | "+inf" | "-inf", limOut: "",
  verLhs: "sin(30)", verOp: "=", verRhs: "1/2", verOut: "",
  ratRight: true, ratA: "3", ratB: "4", ratCD: "9", ratOut: "",
  mbDice: true, mbQty: 2, mbN: "100", mbOut: [] as string[],
  sheet: [["10", "20", "=A1+B1"], ["15", "25", "=A2+B2"], ["30", "40", "=A3+B3"], ["=SUM(A1:A3)", "=SUM(B1:B3)", "=MEAN(C1:C3)"], ["", "", ""]],
  sheetVal: [] as (number | null)[][],
  tvmTarget: "PMT" as "N" | "I%" | "PV" | "PMT" | "FV", tvmN: "60", tvmI: "6", tvmPV: "20000", tvmPMT: "0", tvmFV: "0", tvmPY: "12", tvmOut: "",
  elemQuery: "",
  helpOpen: false,
  constGroup: -1, // -1 shows the category menu
  convIn: "100", convGroup: -1, convFrom: 0, convTo: 0
};

const t = (s: string) => translate(state.lang, s);
const nameOf = (o: { en: string; vi: string }) => o[state.lang];
const exprText = () => serialize(state.ed.root);
const clearExpr = () => { state.ed = newEditor(); };
const calcMode = (): Mode =>
  state.mode === "CMPLX" || (OVERLAYS.includes(state.mode) && state.prevMode === "CMPLX") ? "CMPLX" : "COMP";
const fmt = (v: Complex) => v.format(state.format, calcMode() === "CMPLX" && state.complexPolar, state.angleUnit);

function showVal() {
  const p = state.pair;
  if (p) {
    const [a, b] = p.name === "Pol" ? ["r", "θ"] : ["x", "y"];
    state.formatted = `${a}=${fmt(new Complex(p.a))}, ${b}=${fmt(new Complex(p.b))}`;
  } else if (state.lastVal) state.formatted = fmt(state.lastVal);
}

function clearFlags() {
  state.isShift = false; state.isAlpha = false; state.isSto = false; state.isHyp = false; state.isIns = false;
}

// The expression changed, so the previous result no longer belongs to it.
function clearResult() {
  state.lastVal = null; state.pair = undefined; state.formatted = "0"; state.error = null; state.fresh = false;
}

// AC / ON / Esc. Variables, Ans, settings and data typed into the other modes are kept.
function resetCalc() {
  state.mode = calcMode();
  clearExpr(); clearResult(); clearFlags();
  state.solvePrompt = null; state.solveOut = ""; state.solveRes = "";
  state.history.forEach(h => { h.cleared = true; });
  render();
}

function recall(h: (typeof state.history)[number]) {
  state.ed = newEditor(cloneRow(h.row));
  clearResult();
  state.lastVal = h.val; state.pair = h.pair; state.formatted = h.formatted;
}

// What STO, M+ and FACT act on: the expression on screen, or Ans when it is empty. Null on error.
function currentValue(): Complex | null {
  if (!state.lastVal && !isEmpty(state.ed)) evalCurrent();
  return state.error ? null : state.lastVal ?? state.vars.Ans;
}

function pressDel() {
  if (state.solvePrompt) { state.solveTyped = true; state.solveInit = state.solveInit.replace(/([a-zA-Z⁻¹]+\(|PreAns|Ans|.)$/u, ""); }
  else { deleteBack(state.ed); clearResult(); }
  clearFlags();
  render();
}

function pressVertical(dir: "up" | "down") {
  const moved = !state.fresh && moveVertical(state.ed, dir);
  state.fresh = false;
  if (!moved && dir === "up" && state.history.length) recall(state.history[state.history.length - 1]);
  if (!moved && dir === "down") { clearExpr(); clearResult(); }
  render();
}

function openSolve(kind: "SOLVE" | "CALC") {
  state.solveEq = exprText() || (kind === "SOLVE" ? "2^x + x = 10" : "x^2 + 3x - 1");
  state.solvePrompt = kind; state.solveTyped = false; state.solveOut = ""; state.solveRes = "";
  state.mode = "COMP"; clearFlags();
  render();
}

// CONST and CONV menus: a category, then an item, each picked by its key.
const MENU_KEYS = [..."123456789ABCDEFMx"];
const inMenu = () => state.mode === "CONST" || state.mode === "CONV";

function pick(key: string) {
  const i = MENU_KEYS.indexOf(key);
  if (state.mode === "CONST") {
    const item = CONSTANT_GROUPS[state.constGroup]?.items[i];
    if (item) { state.mode = calcMode(); insert(item.sym, `(${item.val})`); return; }
    if (state.constGroup < 0 && CONSTANT_GROUPS[i]) state.constGroup = i;
  } else {
    const cmd = UNIT_GROUPS[state.convGroup]?.cmds[i];
    if (cmd) { state.mode = calcMode(); insert(cmd); return; }
    if (state.convGroup < 0 && UNIT_GROUPS[i]) {
      const { units, cmds } = UNIT_GROUPS[i];
      state.convGroup = i;
      [state.convFrom, state.convTo] = cmds[0].split("▸").map(sym => units.findIndex(u => u.sym === sym));
    }
  }
  clearFlags();
  render();
}

function pressLeft() {
  if (inMenu()) state.constGroup = state.convGroup = -1;
  else { state.fresh = false; moveLeft(state.ed); }
  render();
}

// Each call types one key: a token string, or a natural-display template.
function insert(txt: string | { tpl: "frac" | "sqrt" | "pow"; before?: string }, value?: string) {
  if (state.mode !== "COMP" && state.mode !== "CMPLX") {
    if (state.mode === "HOME") state.mode = calcMode();
    else { if (inMenu() && typeof txt === "string") pick(txt); return; }
  }
  if (state.solvePrompt) {
    const s = typeof txt === "string" ? txt : (txt.before ?? "") + { frac: "/", sqrt: "√(", pow: "^" }[txt.tpl];
    state.solveInit = (state.solveTyped ? state.solveInit : "") + s;
    state.solveTyped = true;
    clearFlags();
    render();
    return;
  }
  if (state.fresh) clearExpr();
  const lead = typeof txt === "string" ? txt : txt.tpl === "pow" && !txt.before ? "^" : "";
  if (isEmpty(state.ed) && state.lastVal && ["+", "−", "-", "×", "÷", "^", "²", "³", "⁻¹", "!", "%", "C", "P", ...CONVERSIONS.map(c => c.name)].includes(lead)) {
    insertToken(state.ed, "Ans");
  }
  if (typeof txt === "string") insertToken(state.ed, txt, value);
  else {
    if (txt.before) insertToken(state.ed, txt.before);
    insertTemplate(state.ed, txt.tpl, state.isIns);
  }
  clearResult();
  clearFlags();
  render();
}

function storeToVar(name: string) {
  const val = currentValue();
  if (val) {
    state.vars[name] = val;
    state.formatted = `${fmt(val)} → ${name}`;
  }
  clearFlags();
  render();
}

function evalCurrent() {
  const s = exprText().trim();
  if (!s) return;
  state.error = null;
  try {
    const ctx: EvalContext = { angleUnit: state.angleUnit, complexMode: calcMode() === "CMPLX", variables: state.vars };
    const val = evaluateExpr(s, ctx);
    if (ctx.pair) { state.vars.x = new Complex(ctx.pair.a); state.vars.y = new Complex(ctx.pair.b); }
    state.pair = ctx.pair && /^(Pol|Rec)\(/.test(s) && ctx.pair.a === val.re ? ctx.pair : undefined;
    state.vars.PreAns = state.vars.Ans;
    state.vars.Ans = val;
    state.lastVal = val;
    showVal();
    // 5cm▸in reads 1.968503937, not 250/127; S⇔D still gives the fraction
    if (s.includes("▸") && state.format === "Standard") state.formatted = val.format("Decimal");
    state.history.push({ row: cloneRow(state.ed.root), val, pair: state.pair, formatted: state.formatted });
    state.fresh = true;
    if (state.history.length > 30) state.history.shift();
  } catch (e: any) {
    clearResult();
    state.error = String(e?.message ?? "Math ERROR").split(":")[0];
    state.formatted = "";
  }
  render();
}

function runSolve() {
  try {
    const g = evaluateReal(state.solveInit || "0", { angleUnit: state.angleUnit, complexMode: false, variables: state.vars });
    state.pair = undefined;
    if (state.solvePrompt === "SOLVE") {
      const r = numericalSolve(state.solveEq, g, state.angleUnit, state.vars);
      state.vars.x = new Complex(r.x);
      state.vars.Ans = new Complex(r.x);
      state.lastVal = new Complex(r.x);
      state.solveOut = `X = ${formatNumber(r.x, state.format)}`;
      state.solveRes = `L − R = ${formatDecimal(r.residual, 6)}`;
    } else {
      const v = evaluateExpr(state.solveEq, { angleUnit: state.angleUnit, complexMode: false, variables: { ...state.vars, x: new Complex(g) } });
      state.vars.x = new Complex(g);
      state.vars.Ans = v;
      state.lastVal = v;
      state.solveOut = `Result = ${v.format(state.format)}`;
      state.solveRes = "";
    }
    showVal();
  } catch (e: any) {
    clearResult();
    state.solveOut = String(e?.message ?? "Can't Solve");
    state.solveRes = "";
  }
  render();
}

function solveEqMode() {
  state.eqOut = []; state.eqRoots = [];
  try {
    if (state.eqSub.startsWith("poly")) {
      const deg = Number(state.eqSub.slice(4));
      const coeffs = state.polyC.slice(0, deg + 1).map(s => evaluateReal(s || "0"));
      const res = solvePolynomial(coeffs);
      state.eqRoots = res.roots;
      const shown = res.roots.map(r => r.format(state.format));
      shown.forEach((s, i) => {
        if (s === shown[i - 1]) return;
        const names = shown.slice(i).findIndex(t => t !== s);
        const n = names < 0 ? shown.length - i : names;
        state.eqOut.push(`${Array.from({ length: n }, (_, k) => `x${i + k + 1}`).join(" = ")} = ${s}`);
      });
      if (res.vertex) state.eqOut.push(`${res.vertex.isMin ? "Min" : "Max"} (${formatNumber(res.vertex.x, state.format)}, ${formatNumber(res.vertex.y, state.format)})`);
    } else {
      const n = Number(state.eqSub.slice(5));
      const a = Array.from({ length: n }, (_, r) => Array.from({ length: n }, (_, c) => evaluateReal(state.simC[r][c] || "0")));
      const b = Array.from({ length: n }, (_, r) => evaluateReal(state.simC[r][4] || "0"));
      const res = solveLinearSystem(a, b);
      const names = ["x", "y", "z", "t"];
      if (res.kind === "unique") {
        state.eqRoots = res.values.map(v => new Complex(v));
        res.values.forEach((v, i) => state.eqOut.push(`${names[i]} = ${formatNumber(v, state.format)}`));
      } else state.eqOut = [res.kind === "none" ? "No Solution" : "Infinite Solutions"];
    }
  } catch (e: any) { state.eqOut = [e?.message ?? "Math ERROR"]; }
  render();
}

function runMatrix() {
  try {
    const n = state.matN;
    const A = Array.from({ length: n }, (_, r) => Array.from({ length: n }, (_, c) => evaluateReal(state.matA[r][c] || "0")));
    const B = Array.from({ length: n }, (_, r) => Array.from({ length: n }, (_, c) => evaluateReal(state.matB[r][c] || "0")));
    const fmtM = (m: number[][]) => m.map(row => `[ ${row.map(v => formatNumber(v, state.format)).join("  ")} ]`);
    if (state.matOp === "add") state.matOut = fmtM(MatrixCalc.add(A, B));
    else if (state.matOp === "sub") state.matOut = fmtM(MatrixCalc.sub(A, B));
    else if (state.matOp === "mul") state.matOut = fmtM(MatrixCalc.mul(A, B));
    else if (state.matOp === "det") state.matOut = [`det(A) = ${formatNumber(MatrixCalc.det(A), state.format)}`];
    else if (state.matOp === "inv") state.matOut = fmtM(MatrixCalc.inv(A));
    else if (state.matOp === "trans") state.matOut = fmtM(MatrixCalc.trans(A));
    else if (state.matOp === "rref") { const r = MatrixCalc.rref(A); state.matOut = [...fmtM(r.matrix), `rank(A) = ${r.rank}`]; }
    else if (state.matOp === "rank") state.matOut = [`rank(A) = ${MatrixCalc.rref(A).rank}`];
  } catch (e: any) { state.matOut = [e?.message ?? "Math ERROR"]; }
  render();
}

function openMode(m: Mode) {
  if (!OVERLAYS.includes(state.mode)) state.prevMode = state.mode;
  state.mode = m; clearFlags(); state.solvePrompt = null;
  state.constGroup = state.convGroup = -1;
  if (m === "EQN" && !state.eqOut.length) solveEqMode();
  else if (m === "MATRIX" && !state.matOut.length) runMatrix();
  else if (m === "SHEET" && !state.sheetVal.length) state.sheetVal = evaluateSpreadsheet(state.sheet);
  render();
}

function drawGraphCanvas(canvas: HTMLCanvasElement) {
  const rect = canvas.getBoundingClientRect();
  if (rect.width < 10 || rect.height < 10) return;
  const dpr = window.devicePixelRatio || 1;
  canvas.width = Math.floor(rect.width * dpr);
  canvas.height = Math.floor(rect.height * dpr);
  const ctx = canvas.getContext("2d")!;
  ctx.scale(dpr, dpr);
  const W = rect.width, H = rect.height;
  ctx.fillStyle = "#f2f7f2";
  ctx.fillRect(0, 0, W, H);

  const toX = (x: number) => ((x - state.xMin) / (state.xMax - state.xMin)) * W;
  const toY = (y: number) => (1 - (y - state.yMin) / (state.yMax - state.yMin)) * H;
  const nice = (span: number) => {
    const raw = span / 8, exp = 10 ** Math.floor(Math.log10(Math.max(1e-9, raw))), f = raw / exp;
    return (f < 1.5 ? 1 : f < 3.5 ? 2 : f < 7.5 ? 5 : 10) * exp;
  };

  // Grid
  ctx.strokeStyle = "rgba(0,0,0,0.09)"; ctx.lineWidth = 0.8; ctx.beginPath();
  const xs = nice(state.xMax - state.xMin), ys = nice(state.yMax - state.yMin);
  for (let x = Math.ceil(state.xMin / xs) * xs; x <= state.xMax; x += xs) { ctx.moveTo(toX(x), 0); ctx.lineTo(toX(x), H); }
  for (let y = Math.ceil(state.yMin / ys) * ys; y <= state.yMax; y += ys) { ctx.moveTo(0, toY(y)); ctx.lineTo(W, toY(y)); }
  ctx.stroke();

  // Axes
  ctx.strokeStyle = "rgba(0,0,0,0.55)"; ctx.lineWidth = 1.2; ctx.beginPath();
  const ox = toX(0), oy = toY(0);
  if (oy >= 0 && oy <= H) { ctx.moveTo(0, oy); ctx.lineTo(W, oy); }
  if (ox >= 0 && ox <= W) { ctx.moveTo(ox, 0); ctx.lineTo(ox, H); }
  ctx.stroke();

  const active = state.graphFuncs.filter(f => f.on && f.expr.trim());
  if (state.graphMode === "Func") {
    if (state.showShade && active[0]) {
      const a = Number(evaluateReal(state.shadeA || "0")), b = Number(evaluateReal(state.shadeB || "0"));
      const segs = sampleFunction(active[0].expr, Math.min(a, b), Math.max(a, b), state.yMin, state.yMax, 120, "R");
      ctx.fillStyle = "rgba(26, 98, 198, 0.22)";
      for (const seg of segs) {
        ctx.beginPath(); ctx.moveTo(toX(seg[0].x), toY(0));
        seg.forEach(p => ctx.lineTo(toX(p.x), toY(p.y)));
        ctx.lineTo(toX(seg[seg.length - 1].x), toY(0)); ctx.closePath(); ctx.fill();
      }
    }
    for (const fn of active) {
      const segs = sampleFunction(fn.expr, state.xMin, state.xMax, state.yMin, state.yMax, Math.max(240, Math.floor(W * 1.4)), "R");
      ctx.strokeStyle = fn.color; ctx.lineWidth = 2;
      for (const seg of segs) {
        ctx.beginPath();
        seg.forEach((p, i) => (i === 0 ? ctx.moveTo(toX(p.x), toY(p.y)) : ctx.lineTo(toX(p.x), toY(p.y))));
        ctx.stroke();
      }
    }
    if (state.showTangent && active[0]) {
      const t = tangentAt(active[0].expr, state.traceX, "R");
      if (t) {
        ctx.strokeStyle = "#e67e22"; ctx.lineWidth = 1.5; ctx.setLineDash([5, 3]); ctx.beginPath();
        ctx.moveTo(toX(state.xMin), toY(t.y0 + t.slope * (state.xMin - state.traceX)));
        ctx.lineTo(toX(state.xMax), toY(t.y0 + t.slope * (state.xMax - state.traceX)));
        ctx.stroke(); ctx.setLineDash([]);
      }
    }
    const feats = [
      ...(active[0] ? findZeros(active[0].expr, state.xMin, state.xMax, "R") : []),
      ...(active.length >= 2 ? findIntersections(active[0].expr, active[1].expr, state.xMin, state.xMax, "R") : [])
    ];
    for (const fp of feats) {
      ctx.fillStyle = fp.kind === "Intersect" ? "#e67e22" : "#1c242b";
      ctx.beginPath(); ctx.arc(toX(fp.x), toY(fp.y), 3.8, 0, Math.PI * 2); ctx.fill();
    }
    if (state.traceOn && active.length) {
      const fn = active[state.traceIdx % active.length];
      const ty = evalAtX(fn.expr, state.traceX, "R");
      if (ty !== null) {
        const px = toX(state.traceX), py = toY(ty);
        ctx.strokeStyle = fn.color; ctx.lineWidth = 1; ctx.setLineDash([3, 3]); ctx.beginPath();
        ctx.moveTo(px, 0); ctx.lineTo(px, H); ctx.moveTo(0, py); ctx.lineTo(W, py); ctx.stroke(); ctx.setLineDash([]);
        ctx.fillStyle = fn.color; ctx.beginPath(); ctx.arc(px, py, 4.5, 0, Math.PI * 2); ctx.fill();
      }
    }
  } else if (state.graphMode === "Param") {
    const segs = sampleParametric(state.paramX, state.paramY, evaluateReal(state.paramTMin || "0"), evaluateReal(state.paramTMax || "2pi"), 300, "R");
    ctx.strokeStyle = "#1a62c6"; ctx.lineWidth = 2.2;
    for (const seg of segs) { ctx.beginPath(); seg.forEach((p, i) => i ? ctx.lineTo(toX(p.x), toY(p.y)) : ctx.moveTo(toX(p.x), toY(p.y))); ctx.stroke(); }
  } else {
    const segs = samplePolar(state.polarR, 0, evaluateReal(state.polarTMax || "2pi"), 360, "R");
    ctx.strokeStyle = "#8a3ab9"; ctx.lineWidth = 2.2;
    for (const seg of segs) { ctx.beginPath(); seg.forEach((p, i) => i ? ctx.lineTo(toX(p.x), toY(p.y)) : ctx.moveTo(toX(p.x), toY(p.y))); ctx.stroke(); }
  }
}

// The guide opens at the topic of the screen it was called from.
function renderHelp(): string {
  const here = state.solvePrompt ? "SOLVE" : state.mode === "COMP" && isEmpty(state.ed) ? "HOME" : state.mode;
  return `
    <div class="help" role="dialog" aria-label="${t("Guide")}">
      <div class="help-head"><b>${t("Guide")}</b><button class="lcd-btn" id="helpClose">${t("Close")}</button></div>
      ${TOPICS.map(topic => `
        <details ${topic.id === here ? "open" : ""} data-topic="${topic.id}">
          <summary>${nameOf(topic)}</summary>
          ${(topic.examples ?? []).map(ex => `
            <div class="help-ex">
              <span>${nameOf(ex)}</span>
              <div>${ex.keys.split(" ").map(k => `<kbd>${KEY_CAPTIONS[k] ?? k}</kbd>`).join("")}<b>→ ${t(ex.out)}</b></div>
            </div>`).join("")}
          ${(topic.notes ?? []).map(n => `<p>${nameOf(n)}</p>`).join("")}
        </details>`).join("")}
    </div>`;
}

const renderElements = () => searchElements(state.elemQuery).map(e =>
  `<button class="look-row" data-ins="(${e.mass})"><b>${e.z} ${e.symbol}</b><span>${nameOf(e)}</span><span class="look-val">${e.unstable ? `[${e.mass}]` : e.mass}</span></button>`
).join("") || t("Not found");

const renderCategories = (groups: { en: string; vi: string }[]) =>
  `<div class="mode-grid menu-grid">${groups.map((g, i) => `<button class="mode-tile" data-pick="${i + 1}"><small>${i + 1}</small> ${nameOf(g)}</button>`).join("")}</div>`;
const backButton = (title: string) =>
  `<div class="lcd-row"><button class="lcd-btn sec" id="menuBack" title="${t("Back")}">◀</button><b>${title}</b></div>`;

const unitSelect = (id: "convFrom" | "convTo") =>
  `<select class="lcd-select" id="${id}">${UNIT_GROUPS[state.convGroup].units.map((u, i) => `<option value="${i}" ${i === state[id] ? "selected" : ""}>${u.sym}</option>`).join("")}</select>`;

function convValue(): number | null {
  const { units } = UNIT_GROUPS[state.convGroup];
  try { return convertUnit(evaluateReal(state.convIn), units[state.convFrom], units[state.convTo]); } catch { return null; }
}
function convText(): string {
  const v = convValue();
  return v === null ? "—" : `= ${new Complex(v).format("Decimal")} ${UNIT_GROUPS[state.convGroup].units[state.convTo].sym}`;
}

function renderLCDContent(): string {
  if (state.mode === "HOME") {
    return `
      <div class="lcd-row" style="margin-bottom:6px">
        <b>${t("Theme:")}</b>
        <select class="lcd-select" id="themeSel">
          <option value="flexio" ${state.theme === "flexio" ? "selected" : ""}>${t("Flexio White")}</option>
          <option value="white-red" ${state.theme === "white-red" ? "selected" : ""}>${t("T1 Red & White")}</option>
          <option value="white-blue" ${state.theme === "white-blue" ? "selected" : ""}>${t("White & Blue")}</option>
          <option value="dark" ${state.theme === "dark" ? "selected" : ""}>${t("Dark Charcoal")}</option>
          <option value="custom" ${state.theme === "custom" ? "selected" : ""}>${t("Custom...")}</option>
        </select>
        ${state.theme === "custom" ? `
          <input type="color" id="cBody" value="${state.customBody}" title="${t("Body")}" style="width:22px;height:18px;border:none;padding:0"/>
          <input type="color" id="cKey" value="${state.customKey}" title="${t("Keys")}" style="width:22px;height:18px;border:none;padding:0"/>
          <input type="color" id="cAcc" value="${state.customAccent}" title="DEL/AC" style="width:22px;height:18px;border:none;padding:0"/>` : ""}
      </div>
      <div class="mode-grid">${HOME_MODES.map(m => `<button class="mode-tile" data-open="${m.id}">${t(m.label)}</button>`).join("")}</div>`;
  }
  if (state.mode === "COMP" || state.mode === "CMPLX") {
    if (state.solvePrompt) {
      const isS = state.solvePrompt === "SOLVE";
      return `
        <div class="lcd-row"><b>${t(isS ? "SHIFT SOLVE" : "CALC X")}</b><button class="lcd-btn sec" style="margin-left:auto" id="closeSolve">${t("Close")}</button></div>
        <div class="lcd-row"><span>${t(isS ? "Eq:" : "Expr:")}</span><input class="lcd-input" id="solveEqIn" value="${state.solveEq}"/></div>
        <div class="lcd-row"><span>${t(isS ? "Init X:" : "X =")}</span><input class="lcd-input" style="max-width:75px" id="solveInitIn" value="${state.solveInit}"/><button class="lcd-btn" id="doSolve">${t(isS ? "SOLVE (=)" : "CALC (=)")}</button></div>
        <div class="solve-out" style="margin-top:6px;font-size:15px;font-weight:800">${t(state.solveOut)}</div>
        <div style="font-size:10.5px;color:var(--lcd-muted)">${state.solveRes}</div>`;
    }
    const hist = state.history.map((h, i) => ({ h, i })).filter(({ h }) => !h.cleared).slice(-2).map(({ h, i }) => `<div class="hist-row" data-hist="${i}"><span>${renderRow(h.row)}</span><span>= ${renderResult(h.formatted)}</span></div>`).join("");
    return `
      ${hist ? `<div class="calc-history">${hist}</div>` : ""}
      <div class="calc-expr">${renderRow(state.ed.root, state.ed)}</div>
      <div class="calc-out-row">
        <div class="mini-chips">
          <button class="mini-chip" id="btnFact">FACT</button>
          <button class="mini-chip" id="btnDivR">÷R</button>
          <button class="mini-chip" id="btnRec">0.(x)</button>
        </div>
        <div class="calc-ans">${state.error ? t(state.error) : renderResult(t(state.formatted || "0"))}</div>
      </div>`;
  }
  if (state.mode === "GRAPH") {
    if (state.graphEditor) {
      return `
        <div class="lcd-row">
          <select class="lcd-select" id="gModeSel">
            <option value="Func" ${state.graphMode === "Func" ? "selected" : ""}>${t("Func (Y=)")}</option>
            <option value="Param" ${state.graphMode === "Param" ? "selected" : ""}>${t("Param (X(t),Y(t))")}</option>
            <option value="Polar" ${state.graphMode === "Polar" ? "selected" : ""}>${t("Polar (r(θ))")}</option>
          </select>
          <button class="lcd-btn" style="margin-left:auto" id="gPlotBtn">${t("Plot")}</button>
        </div>
        ${state.graphMode === "Func" ? state.graphFuncs.map((f, i) => `
          <div class="lcd-row">
            <input type="checkbox" data-gf-on="${i}" ${f.on ? "checked" : ""}/>
            <b style="color:${f.color};width:24px">${f.name}=</b>
            <input class="lcd-input" data-gf-expr="${i}" value="${f.expr}"/>
          </div>`).join("") + `
          <div class="lcd-row" style="font-size:10px">
            <label><input type="checkbox" id="gTan" ${state.showTangent ? "checked" : ""}/> ${t("Tangent")}</label>
            <label><input type="checkbox" id="gShade" ${state.showShade ? "checked" : ""}/> ${t("Shade ∫")}</label>
            <label><input type="checkbox" id="gSplit" ${state.splitTable ? "checked" : ""}/> ${t("G-T Split")}</label>
          </div>` :
          state.graphMode === "Param" ? `
          <div class="lcd-row"><b>X(t)=</b><input class="lcd-input" id="gPX" value="${state.paramX}"/></div>
          <div class="lcd-row"><b>Y(t)=</b><input class="lcd-input" id="gPY" value="${state.paramY}"/></div>
          <div class="lcd-row"><span>t:</span><input class="lcd-input" id="gPT1" value="${state.paramTMin}"/><input class="lcd-input" id="gPT2" value="${state.paramTMax}"/></div>` : `
          <div class="lcd-row"><b>r(t)=</b><input class="lcd-input" id="gPR" value="${state.polarR}"/></div>
          <div class="lcd-row"><span>θ max:</span><input class="lcd-input" id="gPTM" value="${state.polarTMax}"/></div>`}
      `;
    }
    const active = state.graphFuncs.filter(f => f.on && f.expr.trim());
    let botInfo = t("Drag: Pan · Wheel: Zoom");
    if (state.traceOn && state.graphMode === "Func" && active.length) {
      const fn = active[state.traceIdx % active.length];
      const ty = evalAtX(fn.expr, state.traceX, "R");
      botInfo = `${t("TRACE")} ${fn.name}: X=${formatDecimal(state.traceX, 5)}, Y=${ty !== null ? formatDecimal(ty, 5) : t("undef")}`;
    }
    const gtRows = state.splitTable && state.graphMode === "Func" && active[0]
      ? Array.from({ length: 11 }, (_, i) => {
          const x = Math.ceil(state.xMin) + i;
          const y = evalAtX(active[0].expr, x, "R");
          return `<div style="display:flex;justify-content:space-between"><span>${x}</span><span>${y !== null ? formatDecimal(y, 4) : "—"}</span></div>`;
        }).join("") : "";
    return `
      <div class="graph-wrap">
        <canvas class="graph-canvas" id="gCanvas"></canvas>
        <div class="graph-overlay-top">
          <span style="background:rgba(20,90,180,0.85);color:#fff;padding:1px 5px;border-radius:3px;font-size:9px;font-weight:700">${t(state.graphMode)}</span>
          <div style="display:flex;gap:3px">
            <button class="lcd-btn sec" id="gZIn">+</button>
            <button class="lcd-btn sec" id="gZOut">−</button>
            <button class="lcd-btn sec" id="gEd">Y=</button>
          </div>
        </div>
        <div class="graph-overlay-bot"><span>${botInfo}</span></div>
        ${gtRows ? `<div class="gt-panel"><b>X | Y₁</b><hr/>${gtRows}</div>` : ""}
      </div>`;
  }
  if (state.mode === "EQN") {
    const isPoly = state.eqSub.startsWith("poly");
    const n = Number(state.eqSub.slice(isPoly ? 4 : 5));
    const fields = isPoly
      ? `<div class="lcd-row">${Array.from({ length: n + 1 }, (_, i) => `<input class="lcd-input" data-poly="${i}" value="${state.polyC[i]}" placeholder="c${i}"/>`).join("")}</div>`
      : Array.from({ length: n }, (_, r) => `<div class="lcd-row">${Array.from({ length: n }, (_, c) => `<input class="lcd-input" data-sim="${r}_${c}" value="${state.simC[r][c]}"/>`).join("")}<span>=</span><input class="lcd-input" data-sim="${r}_4" value="${state.simC[r][4]}"/></div>`).join("");
    return `
      <div class="lcd-row">
        <select class="lcd-select" id="eqSubSel">
          ${["simul2", "simul3", "simul4", "poly2", "poly3", "poly4"].map(v => `<option value="${v}" ${state.eqSub === v ? "selected" : ""}>${t(v.toUpperCase())}</option>`).join("")}
        </select>
        <button class="lcd-btn" id="eqSolveBtn">${t("Solve")}</button>
        <button class="lcd-btn sec" id="eqStoBtn">${t("STO A..D")}</button>
      </div>
      ${fields}
      <div style="margin-top:4px;font-size:11.5px;font-weight:700">${state.eqOut.map(t).join("<br/>")}</div>`;
  }
  if (state.mode === "INEQ") {
    return `
      <div class="lcd-row">
        <select class="lcd-select" id="ineqDegSel"><option value="2" ${state.ineqDeg === 2 ? "selected" : ""}>${t("Deg 2")}</option><option value="3" ${state.ineqDeg === 3 ? "selected" : ""}>${t("Deg 3")}</option></select>
        <select class="lcd-select" id="ineqSignSel">${[">", "<", "≥", "≤"].map(s => `<option value="${s}" ${state.ineqSign === s ? "selected" : ""}>${s} 0</option>`).join("")}</select>
        <button class="lcd-btn" id="ineqRun">${t("Solve")}</button>
      </div>
      <div class="lcd-row">${Array.from({ length: state.ineqDeg + 1 }, (_, i) => `<input class="lcd-input" data-ineq="${i}" value="${state.ineqC[i]}"/>`).join("")}</div>
      <div style="margin-top:6px;font-size:12.5px;font-weight:800">${t(state.ineqOut)}</div>`;
  }
  if (state.mode === "VECTOR") {
    const d = state.vec3D ? 3 : 2;
    return `
      <div class="lcd-row">
        <select class="lcd-select" id="vecDim"><option value="3" ${state.vec3D ? "selected" : ""}>3D</option><option value="2" ${!state.vec3D ? "selected" : ""}>2D</option></select>
        <select class="lcd-select" id="vecOpSel">
          ${[["add", "A+B"], ["sub", "A−B"], ["dot", "A·B"], ["cross", "A×B"], ["mag", "|A|"], ["ang", "∠(A,B)"]].map(([v, l]) => `<option value="${v}" ${state.vecOp === v ? "selected" : ""}>${l}</option>`).join("")}
        </select>
        <button class="lcd-btn" id="vecRun">${t("Calc")}</button>
      </div>
      <div class="lcd-row"><b>A:</b>${Array.from({ length: d }, (_, i) => `<input class="lcd-input" data-va="${i}" value="${state.vecA[i]}"/>`).join("")}</div>
      <div class="lcd-row"><b>B:</b>${Array.from({ length: d }, (_, i) => `<input class="lcd-input" data-vb="${i}" value="${state.vecB[i]}"/>`).join("")}</div>
      <div style="margin-top:4px;font-size:13px;font-weight:800">${t(state.vecOut)}</div>`;
  }
  if (state.mode === "MATRIX") {
    const n = state.matN;
    const gridHtml = (prefix: string, arr: string[][]) =>
      Array.from({ length: n }, (_, r) => `<div class="lcd-row" style="margin-bottom:2px">${Array.from({ length: n }, (_, c) => `<input class="lcd-input" data-${prefix}="${r}_${c}" value="${arr[r][c]}"/>`).join("")}</div>`).join("");
    return `
      <div class="lcd-row">
        <select class="lcd-select" id="matNSel">${[2, 3, 4].map(k => `<option value="${k}" ${n === k ? "selected" : ""}>${k}×${k}</option>`).join("")}</select>
        <select class="lcd-select" id="matOpSel">
          ${[["add", "A+B"], ["sub", "A−B"], ["mul", "A×B"], ["det", "det(A)"], ["inv", "A⁻¹"], ["trans", "Aᵀ"], ["rref", "rref(A)"], ["rank", "rank(A)"]].map(([v, l]) => `<option value="${v}" ${state.matOp === v ? "selected" : ""}>${l}</option>`).join("")}
        </select>
        <button class="lcd-btn" id="matRun">${t("Calc")}</button>
      </div>
      <div style="display:flex;gap:6px"><div style="flex:1"><b>A</b>${gridHtml("ma", state.matA)}</div>${["add", "sub", "mul"].includes(state.matOp) ? `<div style="flex:1"><b>B</b>${gridHtml("mb", state.matB)}</div>` : ""}</div>
      <div style="margin-top:4px;font-size:10.5px;font-weight:700">${state.matOut.map(t).join("<br/>")}</div>`;
  }
  if (state.mode === "STAT") {
    return `
      <div class="lcd-row">
        <select class="lcd-select" id="statType"><option value="1" ${!state.stat2Var ? "selected" : ""}>${t("1-Var")}</option><option value="2" ${state.stat2Var ? "selected" : ""}>${t("A+BX Reg")}</option></select>
        <button class="lcd-btn" id="statRun">${t("Calc")}</button>
      </div>
      <div class="lcd-row"><b>X:</b><input class="lcd-input" id="statXIn" value="${state.statX}"/></div>
      ${state.stat2Var ? `<div class="lcd-row"><b>Y:</b><input class="lcd-input" id="statYIn" value="${state.statY}"/></div>` : ""}
      <div style="font-size:10.5px;font-weight:700">${state.statOut.map(t).join("<br/>")}</div>`;
  }
  if (state.mode === "DIST") {
    return `
      <div class="lcd-row">
        <select class="lcd-select" id="distSel">
          ${[["normalPD", "Normal PD"], ["normalCD", "Normal CD"], ["invNorm", "InvNorm"], ["binomPD", "Binom PD"], ["binomCD", "Binom CD"], ["poisPD", "Poisson PD"], ["poisCD", "Poisson CD"]].map(([v, l]) => `<option value="${v}" ${state.distType === v ? "selected" : ""}>${t(l)}</option>`).join("")}
        </select>
        <button class="lcd-btn" id="distRun">${t("Calc")}</button>
      </div>
      <div class="lcd-row">
        <input class="lcd-input" id="dp1" value="${state.distP1}" title="${t("x/Lo/k/Area")}"/>
        <input class="lcd-input" id="dp2" value="${state.distP2}" title="${t("Hi/n/λ")}"/>
        <input class="lcd-input" id="dp3" value="${state.distP3}" title="μ/p"/>
        <input class="lcd-input" id="dp4" value="${state.distP4}" title="σ"/>
      </div>
      <div style="margin-top:6px;font-size:16px;font-weight:800">${t(state.distOut)}</div>`;
  }
  if (state.mode === "TABLE") {
    return `
      <div class="lcd-row"><b>f(x)=</b><input class="lcd-input" id="tFx" value="${state.tblFx}"/><button class="lcd-btn" id="tRun">${t("Run")}</button></div>
      <div class="lcd-row"><span>${t("Start")}</span><input class="lcd-input" id="tS" value="${state.tblStart}"/><span>${t("End")}</span><input class="lcd-input" id="tE" value="${state.tblEnd}"/><span>${t("Step")}</span><input class="lcd-input" id="tSt" value="${state.tblStep}"/></div>
      <div style="font-size:10.5px">${state.tblRows.map(r => `<div style="display:flex;justify-content:space-between"><span>${r.x}</span><b>${r.y}</b></div>`).join("")}</div>`;
  }
  if (state.mode === "BASE-N") {
    const u = state.baseVal >>> 0;
    return `
      <div class="lcd-row">
        <select class="lcd-select" id="bSel">${[[10, "DEC"], [16, "HEX"], [2, "BIN"], [8, "OCT"]].map(([v, l]) => `<option value="${v}" ${state.baseCur === v ? "selected" : ""}>${l}</option>`).join("")}</select>
        <input class="lcd-input" id="bIn" value="${state.baseStr}"/>
        <button class="lcd-btn" id="bNot">NOT</button>
      </div>
      <div style="font-size:11px;font-weight:700">
        DEC: ${state.baseVal}<br/>HEX: ${u.toString(16).toUpperCase()}<br/>BIN: ${u.toString(2)}<br/>OCT: ${u.toString(8)}
      </div>`;
  }
  if (state.mode === "LIMIT") {
    return `
      <div class="lcd-row"><b>lim</b>
        <select class="lcd-select" id="lDir">${[["both", "x→a"], ["right", "x→a⁺"], ["left", "x→a⁻"], ["+inf", "x→+∞"], ["-inf", "x→−∞"]].map(([v, l]) => `<option value="${v}" ${state.limDir === v ? "selected" : ""}>${l}</option>`).join("")}</select>
        <input class="lcd-input" style="max-width:55px" id="lTgt" value="${state.limTarget}"/>
        <button class="lcd-btn" id="lRun">${t("Calc")}</button>
      </div>
      <div class="lcd-row"><b>f(x)=</b><input class="lcd-input" id="lExpr" value="${state.limExpr}"/></div>
      <div style="margin-top:6px;font-size:17px;font-weight:800">${t(state.limOut)}</div>`;
  }
  if (state.mode === "VERIF") {
    return `
      <div class="lcd-row">
        <input class="lcd-input" id="vL" value="${state.verLhs}"/>
        <select class="lcd-select" id="vOp">${["=", "≠", ">", "<", "≥", "≤"].map(o => `<option value="${o}" ${state.verOp === o ? "selected" : ""}>${o}</option>`).join("")}</select>
        <input class="lcd-input" id="vR" value="${state.verRhs}"/>
        <button class="lcd-btn" id="vRun">=</button>
      </div>
      <div style="margin-top:8px;font-size:18px;font-weight:900">${t(state.verOut)}</div>`;
  }
  if (state.mode === "RATIO") {
    return `
      <div class="lcd-row">
        <select class="lcd-select" id="rType"><option value="1" ${state.ratRight ? "selected" : ""}>A:B = C:X</option><option value="0" ${!state.ratRight ? "selected" : ""}>A:B = X:D</option></select>
        <button class="lcd-btn" id="rRun">${t("Solve")}</button>
      </div>
      <div class="lcd-row">
        <input class="lcd-input" id="rA" value="${state.ratA}"/><span>:</span><input class="lcd-input" id="rB" value="${state.ratB}"/><span>=</span><input class="lcd-input" id="rCD" value="${state.ratCD}"/>
      </div>
      <div style="margin-top:6px;font-size:16px;font-weight:800">${t(state.ratOut)}</div>`;
  }
  if (state.mode === "MATHBOX") {
    return `
      <div class="lcd-row">
        <select class="lcd-select" id="mbType"><option value="1" ${state.mbDice ? "selected" : ""}>${t("Dice")}</option><option value="0" ${!state.mbDice ? "selected" : ""}>${t("Coin")}</option></select>
        <select class="lcd-select" id="mbQty">${[1, 2, 3].map(k => `<option value="${k}" ${state.mbQty === k ? "selected" : ""}>${k}</option>`).join("")}</select>
        <input class="lcd-input" style="max-width:55px" id="mbN" value="${state.mbN}"/>
        <button class="lcd-btn" id="mbRun">${t("Roll")}</button>
      </div>
      <div style="font-size:10px;font-weight:700">${state.mbOut.map(t).join("<br/>")}</div>`;
  }
  if (state.mode === "SHEET") {
    return `
      <div class="lcd-row"><b>${t("SHEET (=A1+B1, =SUM, =MEAN)")}</b><button class="lcd-btn" style="margin-left:auto" id="shRun">${t("Eval")}</button></div>
      ${state.sheet.map((row, r) => `<div class="lcd-row" style="margin-bottom:2px"><b style="width:14px">${r + 1}</b>${row.map((cell, c) => {
        const v = state.sheetVal[r]?.[c];
        return `<div style="flex:1"><input class="lcd-input" style="width:100%" data-sh="${r}_${c}" value="${cell}"/>${cell.startsWith("=") && v !== null && v !== undefined ? `<div style="font-size:8.5px;text-align:right">→ ${formatDecimal(v, 5)}</div>` : ""}</div>`;
      }).join("")}</div>`).join("")}`;
  }
  if (state.mode === "TVM") {
    return `
      <div class="lcd-row"><b>${t("Solve:")}</b>
        <select class="lcd-select" id="tvmT">${["N", "I%", "PV", "PMT", "FV"].map(t => `<option value="${t}" ${state.tvmTarget === t ? "selected" : ""}>${t}</option>`).join("")}</select>
        <button class="lcd-btn" style="margin-left:auto" id="tvmRun">${t("Solve")}</button>
      </div>
      <div class="lcd-row"><span>N</span><input class="lcd-input" id="tvmN" value="${state.tvmN}"/><span>I%</span><input class="lcd-input" id="tvmI" value="${state.tvmI}"/><span>P/Y</span><input class="lcd-input" id="tvmPY" value="${state.tvmPY}"/></div>
      <div class="lcd-row"><span>PV</span><input class="lcd-input" id="tvmPV" value="${state.tvmPV}"/><span>PMT</span><input class="lcd-input" id="tvmPMT" value="${state.tvmPMT}"/><span>FV</span><input class="lcd-input" id="tvmFV" value="${state.tvmFV}"/></div>
      <div style="margin-top:4px;font-size:13px;font-weight:800">${t(state.tvmOut)}</div>`;
  }
  if (state.mode === "CONST") {
    if (state.constGroup < 0) return renderCategories(CONSTANT_GROUPS);
    const g = CONSTANT_GROUPS[state.constGroup];
    return `${backButton(nameOf(g))}
      ${g.items.map((c, i) => `<button class="look-row" data-pick="${MENU_KEYS[i]}"><small>${MENU_KEYS[i]}</small><b>${c.sym}</b><span>${nameOf(c)}</span><span class="look-val">${c.val.replace(/E(-?\d+)/, "×10<sup>$1</sup>")} ${c.unit}</span></button>`).join("")}`;
  }
  if (state.mode === "ELEM") {
    return `
      <div class="lcd-row"><input class="lcd-input" id="elemQ" placeholder="${t("Z, symbol or name (79, Au, gold)")}" value="${state.elemQuery}"/></div>
      <div id="elemList">${renderElements()}</div>`;
  }
  if (state.mode === "CONV") {
    if (state.convGroup < 0) return renderCategories(UNIT_GROUPS);
    const g = UNIT_GROUPS[state.convGroup];
    return `${backButton(nameOf(g))}
      <div class="mode-grid menu-grid">${g.cmds.map((c, i) => `<button class="mode-tile" data-pick="${MENU_KEYS[i]}"><small>${MENU_KEYS[i]}</small> ${c}</button>`).join("")}</div>
      <div class="lcd-row"><input class="lcd-input" id="convIn" value="${state.convIn}"/>${unitSelect("convFrom")}<button class="lcd-btn sec" id="convSwap" title="${t("Swap direction")}">⇄</button>${unitSelect("convTo")}</div>
      <div class="lcd-row"><b id="convOut" style="font-size:17px">${convText()}</b><button class="lcd-btn" style="margin-left:auto" id="convIns">${t("Insert")}</button></div>`;
  }
  if (state.mode === "VARS") {
    return `<div class="mode-grid" style="grid-template-columns:1fr 1fr">${["A", "B", "C", "D", "E", "F", "M", "x", "y", "z"].map(k => `
      <div class="lcd-row" style="background:rgba(0,0,0,0.06);padding:3px;border-radius:4px;margin:0">
        <b>${k}=${state.vars[k].format("Decimal")}</b>
        <button class="mini-chip" data-sto="${k}">${t("STO")}</button>
        <button class="mini-chip" data-ins="${k}">${t("RCL")}</button>
      </div>`).join("")}</div>`;
  }
  return "";
}

function applyTheme() {
  document.body.classList.remove("flexio", "white-red", "dark");
  const rootStyle = document.documentElement.style;
  ["--body-top", "--body-bot", "--key-blue", "--key-deep", "--key-clear", "--brand-red", "--ti-bg", "--ti-ink"].forEach(k => rootStyle.removeProperty(k));
  if (state.theme === "flexio") document.body.classList.add("flexio");
  else if (state.theme === "white-red") document.body.classList.add("white-red");
  else if (state.theme === "dark") document.body.classList.add("dark");
  else if (state.theme === "custom") {
    rootStyle.setProperty("--body-top", state.customBody);
    rootStyle.setProperty("--body-bot", state.customBody);
    rootStyle.setProperty("--key-blue", state.customKey);
    rootStyle.setProperty("--key-deep", state.customKey);
    rootStyle.setProperty("--key-clear", state.customAccent);
    rootStyle.setProperty("--brand-red", state.customKey);
    rootStyle.setProperty("--ti-bg", `${state.customKey}26`);
    rootStyle.setProperty("--ti-ink", state.customKey);
  }
  localStorage.setItem("CasioSim.theme.v2", state.theme);
  document.documentElement.lang = state.lang;
}

function render() {
  applyTheme();
  const root = document.getElementById("app")!;
  root.innerHTML = `
    <div class="shell">
      <div class="portrait-wrap">
        <div class="left-col">
          <div class="header">
            <div>
              <div class="brand-title"><span class="brand-main">DAN CAL SIM</span><span class="brand-model">dan-001</span></div>
              <div class="brand-sub">${t("WINDOWS NATIVE · TI-84 GRAPH")}</div>
            </div>
            <div class="header-actions">
              <button class="lang-btn" id="btnLang" title="English / Tiếng Việt"><span class="${state.lang === "en" ? "on" : ""}">EN</span><span class="${state.lang === "vi" ? "on" : ""}">VI</span></button>
              <button class="icon-btn" id="btnHelp" title="${t("Guide")}"><b>?</b></button>
              <button class="icon-btn" id="btnTheme" title="${t("Cycle Theme")} (${state.theme})">🎨</button>
              <button class="icon-btn ${state.alwaysOnTop ? "active" : ""}" id="btnPin" title="${t("Always on Top")}">📌</button>
              <button class="icon-btn" id="btnCopy" title="${t("Copy Result")}">📋</button>
            </div>
          </div>

          <div class="keypad" id="keypadArea">
            <div class="ti-strip">
              <button class="ti-btn ${state.mode === "GRAPH" && state.graphEditor ? "active" : ""}" data-act="tiY">Y=</button>
              <button class="ti-btn ${state.mode === "GRAPH" && !state.graphEditor ? "active" : ""}" data-act="tiG">GRAPH</button>
              <button class="ti-btn ${state.mode === "GRAPH" && state.traceOn ? "active" : ""}" data-act="tiT">TRACE</button>
              <button class="ti-btn" data-act="tiZ">ZOOM</button>
              <button class="ti-btn ${state.mode === "HOME" ? "active" : ""}" data-act="mode">MODE</button>
            </div>

            <div class="top-cluster">
              <div class="cluster-col">
                <div class="pair">
                  <div class="key-wrap"><span class="key-lbl">SHIFT</span><button class="kbtn top ${state.isShift ? "on" : ""}" data-act="shift">SHIFT</button></div>
                  <div class="key-wrap"><span class="key-lbl"><span class="alpha">ALPHA</span></span><button class="kbtn top ${state.isAlpha ? "on" : ""}" data-act="alpha">ALPHA</button></div>
                </div>
                <div class="pair">
                  <div class="key-wrap"><span class="key-lbl">SOLVE<span class="alpha">=</span></span><button class="kbtn sci" data-act="calc">CALC</button></div>
                  <div class="key-wrap"><span class="key-lbl">d/dx</span><button class="kbtn sci" data-act="intg">∫□</button></div>
                </div>
              </div>

              <div class="dpad">
                <div class="dpad-h"></div><div class="dpad-v"></div>
                <button class="up" data-act="up">▲</button>
                <button class="down" data-act="down">▼</button>
                <button class="left" data-act="left">◄</button>
                <button class="right" data-act="right">►</button>
                <button class="ok" data-act="eq">OK</button>
              </div>

              <div class="cluster-col">
                <div class="pair">
                  <div class="key-wrap"><span class="key-lbl">SETUP</span><button class="kbtn top" data-act="mode">MODE</button></div>
                  <div class="key-wrap"><span class="key-lbl"><span class="on-lbl">ON</span></span><button class="kbtn top" data-act="on">ON</button></div>
                </div>
                <div class="pair">
                  <div class="key-wrap"><span class="key-lbl dual"><span>x⁻¹</span><span class="alpha">x!</span></span><button class="kbtn sci" data-act="varx">x</button></div>
                  <div class="key-wrap"><span class="key-lbl">Σ</span><button class="kbtn sci" data-act="logb">log□</button></div>
                </div>
              </div>
            </div>

            <div class="sci-grid">
              <div class="key-wrap"><span class="key-lbl">a b/c</span><button class="kbtn sci" data-act="frac">□/□</button></div>
              <div class="key-wrap"><span class="key-lbl">∛□</span><button class="kbtn sci" data-act="sqrt">√□</button></div>
              <div class="key-wrap"><span class="key-lbl">x³</span><button class="kbtn sci" data-act="sq">x²</button></div>
              <div class="key-wrap"><span class="key-lbl">ⁿ√</span><button class="kbtn sci" data-act="pow">x□</button></div>
              <div class="key-wrap"><span class="key-lbl">10ˣ</span><button class="kbtn sci" data-act="log">log</button></div>
              <div class="key-wrap"><span class="key-lbl">eˣ</span><button class="kbtn sci" data-act="ln">ln</button></div>

              <div class="key-wrap"><span class="key-lbl dual"><span>abs</span><span class="var-tag">A</span></span><button class="kbtn sci" data-act="neg" data-var="A">(−)</button></div>
              <div class="key-wrap"><span class="key-lbl dual"><span>∠</span><span class="var-tag">B</span></span><button class="kbtn sci" data-act="drg" data-var="B">D/R/G</button></div>
              <div class="key-wrap"><span class="key-lbl dual"><span>i</span><span class="var-tag">C</span></span><button class="kbtn sci ${state.isHyp ? "on" : ""}" data-act="hyp" data-var="C">hyp</button></div>
              <div class="key-wrap"><span class="key-lbl dual"><span>sin⁻¹</span><span class="var-tag">D</span></span><button class="kbtn sci" data-act="sin" data-var="D">sin</button></div>
              <div class="key-wrap"><span class="key-lbl dual"><span>cos⁻¹</span><span class="var-tag">E</span></span><button class="kbtn sci" data-act="cos" data-var="E">cos</button></div>
              <div class="key-wrap"><span class="key-lbl dual"><span>tan⁻¹</span><span class="var-tag">F</span></span><button class="kbtn sci" data-act="tan" data-var="F">tan</button></div>

              <div class="key-wrap"><span class="key-lbl">RECALL</span><button class="kbtn sci ${state.isSto ? "on" : ""}" data-act="sto">STO</button></div>
              <div class="key-wrap"><span class="key-lbl dual"><span>e</span><span class="alpha">i</span></span><button class="kbtn sci" data-act="eng">ENG</button></div>
              <div class="key-wrap"><span class="key-lbl dual"><span>%</span><span class="alpha">x</span></span><button class="kbtn sci" data-act="lp" data-var="x">(</button></div>
              <div class="key-wrap"><span class="key-lbl dual"><span>,</span><span class="alpha">y</span></span><button class="kbtn sci" data-act="rp" data-var="y">)</button></div>
              <div class="key-wrap"><span class="key-lbl dual"><span>FMT</span><span class="alpha">z</span></span><button class="kbtn sci" data-act="sd" data-var="z">S⇔D</button></div>
              <div class="key-wrap"><span class="key-lbl dual"><span>M−</span><span class="alpha">M</span></span><button class="kbtn sci" data-act="mplus" data-var="M">M+</button></div>
            </div>

            <div class="num-grid">
              <div class="key-wrap"><span class="key-lbl">CONST</span><button class="kbtn num" data-num="7">7</button></div>
              <div class="key-wrap"><span class="key-lbl">CONV</span><button class="kbtn num" data-num="8">8</button></div>
              <div class="key-wrap"><span class="key-lbl">STO</span><button class="kbtn num" data-num="9">9</button></div>
              <div class="key-wrap"><span class="key-lbl">INS</span><button class="kbtn clear" data-act="del">DEL</button></div>
              <div class="key-wrap"><span class="key-lbl">OFF</span><button class="kbtn clear" data-act="ac">AC</button></div>

              <div class="key-wrap"><span class="key-lbl">MATRIX</span><button class="kbtn num" data-num="4">4</button></div>
              <div class="key-wrap"><span class="key-lbl">VECTOR</span><button class="kbtn num" data-num="5">5</button></div>
              <div class="key-wrap"><span class="key-lbl">EQN</span><button class="kbtn num" data-num="6">6</button></div>
              <div class="key-wrap"><span class="key-lbl">nPr</span><button class="kbtn op" data-act="mul">×</button></div>
              <div class="key-wrap"><span class="key-lbl">nCr</span><button class="kbtn op" data-act="div">÷</button></div>

              <div class="key-wrap"><span class="key-lbl">STAT</span><button class="kbtn num" data-num="1">1</button></div>
              <div class="key-wrap"><span class="key-lbl">CMPLX</span><button class="kbtn num" data-num="2">2</button></div>
              <div class="key-wrap"><span class="key-lbl">BASE</span><button class="kbtn num" data-num="3">3</button></div>
              <div class="key-wrap"><span class="key-lbl">Pol</span><button class="kbtn op" data-act="add">+</button></div>
              <div class="key-wrap"><span class="key-lbl">Rec</span><button class="kbtn op" data-act="sub">−</button></div>

              <div class="key-wrap"><span class="key-lbl">Rnd</span><button class="kbtn num" data-num="0">0</button></div>
              <div class="key-wrap"><span class="key-lbl">Ran#</span><button class="kbtn num" data-act="dot">.</button></div>
              <div class="key-wrap"><span class="key-lbl">π</span><button class="kbtn num" style="font-size:12px" data-act="exp10">×10ˣ</button></div>
              <div class="key-wrap"><span class="key-lbl">PreAns</span><button class="kbtn op" style="font-size:13px" data-act="ans">Ans</button></div>
              <div class="key-wrap"><span class="key-lbl"></span><button class="kbtn eq" data-act="eq">=</button></div>
            </div>
          </div>
        </div>

        <div class="right-col">
          <div class="lcd ${state.mode === "GRAPH" ? "graph-tall" : ""}">
            <div class="lcd-bar">
              <span class="badge ${state.isShift ? "inv" : "dim"}">S</span>
              <span class="badge ${state.isAlpha ? "inv" : "dim"}">A</span>
              ${state.isSto ? `<span class="badge inv">STO</span>` : ""}
              ${state.isIns ? `<span class="badge inv">INS</span>` : ""}
              <span class="badge inv" id="bAngle">${state.angleUnit}</span>
              <span class="badge" id="bFmt">${state.format === "Standard" ? "MATH" : t(state.format)}</span>
              <span class="lcd-mode">${t(state.mode)}</span>
            </div>
            <div class="lcd-body ${state.mode === "GRAPH" && !state.graphEditor ? "no-pad" : ""}">
              ${renderLCDContent()}
            </div>
          </div>
        </div>
      </div>
    </div>
    ${state.helpOpen ? renderHelp() : ""}
  `;

  bindEvents();
  if (state.mode === "GRAPH" && !state.graphEditor) {
    const canvas = document.getElementById("gCanvas") as HTMLCanvasElement | null;
    if (canvas) {
      drawGraphCanvas(canvas);
      bindGraphInteractions(canvas);
    }
  }
}

function bindGraphInteractions(canvas: HTMLCanvasElement) {
  let dragging = false, startX = 0, startY = 0, bx0 = 0, bx1 = 0, by0 = 0, by1 = 0;
  canvas.onmousedown = (e) => {
    dragging = true; startX = e.clientX; startY = e.clientY;
    bx0 = state.xMin; bx1 = state.xMax; by0 = state.yMin; by1 = state.yMax;
    if (state.traceOn && state.graphMode === "Func") {
      const r = canvas.getBoundingClientRect();
      state.traceX = state.xMin + ((e.clientX - r.left) / r.width) * (state.xMax - state.xMin);
      render();
    }
  };
  window.onmousemove = (e) => {
    if (!dragging) return;
    const r = canvas.getBoundingClientRect();
    if (state.traceOn && state.graphMode === "Func") {
      state.traceX = state.xMin + ((e.clientX - r.left) / r.width) * (state.xMax - state.xMin);
      render();
    } else {
      const dx = -((e.clientX - startX) / r.width) * (bx1 - bx0);
      const dy = ((e.clientY - startY) / r.height) * (by1 - by0);
      state.xMin = bx0 + dx; state.xMax = bx1 + dx; state.yMin = by0 + dy; state.yMax = by1 + dy;
      drawGraphCanvas(canvas);
    }
  };
  window.onmouseup = () => { dragging = false; };
  canvas.onwheel = (e) => {
    e.preventDefault();
    const f = e.deltaY > 0 ? 1.18 : 0.84;
    const cx = 0.5 * (state.xMin + state.xMax), cy = 0.5 * (state.yMin + state.yMax);
    const hx = 0.5 * (state.xMax - state.xMin) * f, hy = 0.5 * (state.yMax - state.yMin) * f;
    state.xMin = cx - hx; state.xMax = cx + hx; state.yMin = cy - hy; state.yMax = cy + hy;
    render();
  };

  // Touch support for iPhone (1-finger Pan/Trace + 2-finger Pinch Zoom)
  let pinchDist = 0;
  canvas.addEventListener("touchstart", (e) => {
    e.preventDefault();
    if (e.touches.length === 1) {
      dragging = true;
      startX = e.touches[0].clientX; startY = e.touches[0].clientY;
      bx0 = state.xMin; bx1 = state.xMax; by0 = state.yMin; by1 = state.yMax;
      if (state.traceOn && state.graphMode === "Func") {
        const r = canvas.getBoundingClientRect();
        state.traceX = state.xMin + ((startX - r.left) / r.width) * (state.xMax - state.xMin);
        render();
      }
    } else if (e.touches.length === 2) {
      dragging = false;
      pinchDist = Math.hypot(e.touches[0].clientX - e.touches[1].clientX, e.touches[0].clientY - e.touches[1].clientY);
      bx0 = state.xMin; bx1 = state.xMax; by0 = state.yMin; by1 = state.yMax;
    }
  }, { passive: false });

  canvas.addEventListener("touchmove", (e) => {
    e.preventDefault();
    const r = canvas.getBoundingClientRect();
    if (e.touches.length === 1 && dragging) {
      const tx = e.touches[0].clientX, ty = e.touches[0].clientY;
      if (state.traceOn && state.graphMode === "Func") {
        state.traceX = state.xMin + ((tx - r.left) / r.width) * (state.xMax - state.xMin);
        render();
      } else {
        const dx = -((tx - startX) / r.width) * (bx1 - bx0);
        const dy = ((ty - startY) / r.height) * (by1 - by0);
        state.xMin = bx0 + dx; state.xMax = bx1 + dx; state.yMin = by0 + dy; state.yMax = by1 + dy;
        drawGraphCanvas(canvas);
      }
    } else if (e.touches.length === 2 && pinchDist > 10) {
      const d = Math.hypot(e.touches[0].clientX - e.touches[1].clientX, e.touches[0].clientY - e.touches[1].clientY);
      const f = Math.max(0.25, Math.min(4, pinchDist / d));
      const cx = 0.5 * (bx0 + bx1), cy = 0.5 * (by0 + by1);
      const hx = 0.5 * (bx1 - bx0) * f, hy = 0.5 * (by1 - by0) * f;
      state.xMin = cx - hx; state.xMax = cx + hx; state.yMin = cy - hy; state.yMax = cy + hy;
      drawGraphCanvas(canvas);
    }
  }, { passive: false });

  canvas.addEventListener("touchend", () => { dragging = false; pinchDist = 0; });
}

function bindInsert() {
  document.querySelectorAll<HTMLElement>("[data-ins]").forEach(el => el.onclick = () => { state.mode = calcMode(); insert(el.dataset.ins!); });
}

function bindEvents() {
  document.getElementById("btnLang")?.addEventListener("click", () => {
    state.lang = state.lang === "vi" ? "en" : "vi";
    localStorage.setItem("CasioSim.lang", state.lang);
    render();
  });
  document.getElementById("btnHelp")?.addEventListener("click", () => {
    state.helpOpen = true;
    render();
    document.querySelector(".help details[open]")?.scrollIntoView?.();
  });
  document.getElementById("helpClose")?.addEventListener("click", () => { state.helpOpen = false; render(); });
  document.getElementById("btnTheme")?.addEventListener("click", () => {
    const order: ThemeId[] = ["flexio", "white-red", "white-blue", "dark", "custom"];
    state.theme = order[(order.indexOf(state.theme) + 1) % order.length];
    render();
  });
  document.getElementById("themeSel")?.addEventListener("change", e => {
    state.theme = (e.target as HTMLSelectElement).value as ThemeId;
    render();
  });
  document.getElementById("cBody")?.addEventListener("input", e => { state.customBody = (e.target as HTMLInputElement).value; localStorage.setItem("CasioSim.cBody", state.customBody); applyTheme(); });
  document.getElementById("cKey")?.addEventListener("input", e => { state.customKey = (e.target as HTMLInputElement).value; localStorage.setItem("CasioSim.cKey", state.customKey); applyTheme(); });
  document.getElementById("cAcc")?.addEventListener("input", e => { state.customAccent = (e.target as HTMLInputElement).value; localStorage.setItem("CasioSim.cAcc", state.customAccent); applyTheme(); });
  document.getElementById("btnPin")?.addEventListener("click", () => { state.alwaysOnTop = !state.alwaysOnTop; setNativeAlwaysOnTop(state.alwaysOnTop); render(); });
  document.getElementById("btnCopy")?.addEventListener("click", () => navigator.clipboard?.writeText(state.formatted || exprText()));
  document.getElementById("bAngle")?.addEventListener("click", () => {
    state.angleUnit = state.angleUnit === "D" ? "R" : state.angleUnit === "R" ? "G" : "D"; render();
  });
  document.getElementById("bFmt")?.addEventListener("click", () => {
    const fmts: DisplayFormat[] = ["Standard", "Decimal", "a/b", "a b/c", "SCI", "ENG"];
    state.format = fmts[(fmts.indexOf(state.format) + 1) % fmts.length];
    showVal();
    render();
  });

  // Mode grid & insert/sto
  document.querySelectorAll<HTMLElement>("[data-open]").forEach(el => el.onclick = () => openMode(el.dataset.open as Mode));
  bindInsert();
  document.querySelectorAll<HTMLElement>("[data-sto]").forEach(el => el.onclick = () => {
    const v = currentValue();
    if (v) state.vars[el.dataset.sto!] = v;
    render();
  });
  document.querySelectorAll<HTMLElement>("[data-hist]").forEach(el => el.onclick = () => {
    recall(state.history[Number(el.dataset.hist)]); render();
  });

  // Number Theory chips
  document.getElementById("btnFact")?.addEventListener("click", () => {
    const v = isEmpty(state.ed) ? null : currentValue();
    if (!v?.isReal) return;
    const n = Math.round(v.re);
    state.formatted = Number.isSafeInteger(n) && Math.abs(v.re - n) < 1e-9 ? primeFactorize(n) : "Math ERROR";
    render();
  });
  document.getElementById("btnDivR")?.addEventListener("click", () => {
    const r = state.ed.root;
    const p = r.length === 1 && r[0].k === "frac" ? [serialize(r[0].num), serialize(r[0].den)] : exprText().split("÷");
    if (p.length === 2) {
      const a = Math.round(evaluateReal(p[0])), b = Math.round(evaluateReal(p[1]));
      if (b !== 0) { state.formatted = `Q=${Math.trunc(a / b)}, R=${a % b}`; render(); }
    }
  });
  document.getElementById("btnRec")?.addEventListener("click", () => {
    const v = isEmpty(state.ed) ? null : currentValue();
    if (v?.isReal) { const r = recurringDecimal(v.re); if (r) { state.formatted = r; render(); } }
  });

  // Solve / Calc prompt
  document.getElementById("closeSolve")?.addEventListener("click", () => { state.solvePrompt = null; render(); });
  document.getElementById("solveEqIn")?.addEventListener("input", e => { state.solveEq = (e.target as HTMLInputElement).value; });
  document.getElementById("solveInitIn")?.addEventListener("input", e => { state.solveInit = (e.target as HTMLInputElement).value; state.solveTyped = true; });
  document.getElementById("doSolve")?.addEventListener("click", runSolve);

  // Graph buttons
  document.getElementById("gZIn")?.addEventListener("click", () => { const cx = 0.5 * (state.xMin + state.xMax), cy = 0.5 * (state.yMin + state.yMax); const hx = 0.36 * (state.xMax - state.xMin), hy = 0.36 * (state.yMax - state.yMin); state.xMin = cx - hx; state.xMax = cx + hx; state.yMin = cy - hy; state.yMax = cy + hy; render(); });
  document.getElementById("gZOut")?.addEventListener("click", () => { const cx = 0.5 * (state.xMin + state.xMax), cy = 0.5 * (state.yMin + state.yMax); const hx = 0.7 * (state.xMax - state.xMin), hy = 0.7 * (state.yMax - state.yMin); state.xMin = cx - hx; state.xMax = cx + hx; state.yMin = cy - hy; state.yMax = cy + hy; render(); });
  document.getElementById("gEd")?.addEventListener("click", () => { state.graphEditor = true; render(); });
  document.getElementById("gPlotBtn")?.addEventListener("click", () => { state.graphEditor = false; render(); });
  document.getElementById("gModeSel")?.addEventListener("change", (e) => { state.graphMode = (e.target as HTMLSelectElement).value as any; render(); });
  document.querySelectorAll<HTMLInputElement>("[data-gf-on]").forEach(el => el.onchange = () => { state.graphFuncs[Number(el.dataset.gfOn)].on = el.checked; });
  document.querySelectorAll<HTMLInputElement>("[data-gf-expr]").forEach(el => el.oninput = () => { const i = Number(el.dataset.gfExpr); state.graphFuncs[i].expr = el.value; if (el.value) state.graphFuncs[i].on = true; });
  document.getElementById("gTan")?.addEventListener("change", (e) => { state.showTangent = (e.target as HTMLInputElement).checked; });
  document.getElementById("gShade")?.addEventListener("change", (e) => { state.showShade = (e.target as HTMLInputElement).checked; });
  document.getElementById("gSplit")?.addEventListener("change", (e) => { state.splitTable = (e.target as HTMLInputElement).checked; });
  document.getElementById("gPX")?.addEventListener("input", e => state.paramX = (e.target as HTMLInputElement).value);
  document.getElementById("gPY")?.addEventListener("input", e => state.paramY = (e.target as HTMLInputElement).value);
  document.getElementById("gPT1")?.addEventListener("input", e => state.paramTMin = (e.target as HTMLInputElement).value);
  document.getElementById("gPT2")?.addEventListener("input", e => state.paramTMax = (e.target as HTMLInputElement).value);
  document.getElementById("gPR")?.addEventListener("input", e => state.polarR = (e.target as HTMLInputElement).value);
  document.getElementById("gPTM")?.addEventListener("input", e => state.polarTMax = (e.target as HTMLInputElement).value);

  // Mode-specific handlers (EQN, INEQ, VECTOR, MATRIX, STAT, DIST, TABLE, BASE-N, LIM, VERIF, RATIO, MBOX, SHEET, TVM, CONV)
  document.getElementById("eqSubSel")?.addEventListener("change", e => { state.eqSub = (e.target as HTMLSelectElement).value as any; solveEqMode(); });
  document.querySelectorAll<HTMLInputElement>("[data-poly]").forEach(el => el.oninput = () => { state.polyC[Number(el.dataset.poly)] = el.value; });
  document.querySelectorAll<HTMLInputElement>("[data-sim]").forEach(el => el.oninput = () => { const [r, c] = el.dataset.sim!.split("_").map(Number); state.simC[r][c] = el.value; });
  document.getElementById("eqSolveBtn")?.addEventListener("click", solveEqMode);
  document.getElementById("eqStoBtn")?.addEventListener("click", () => { ["A", "B", "C", "D"].forEach((k, i) => { if (state.eqRoots[i]) state.vars[k] = state.eqRoots[i]; }); });

  document.getElementById("ineqDegSel")?.addEventListener("change", e => { state.ineqDeg = Number((e.target as HTMLSelectElement).value); render(); });
  document.getElementById("ineqSignSel")?.addEventListener("change", e => { state.ineqSign = (e.target as HTMLSelectElement).value as any; });
  document.querySelectorAll<HTMLInputElement>("[data-ineq]").forEach(el => el.oninput = () => { state.ineqC[Number(el.dataset.ineq)] = el.value; });
  document.getElementById("ineqRun")?.addEventListener("click", () => {
    try { state.ineqOut = solveInequality(state.ineqC.slice(0, state.ineqDeg + 1).map(s => evaluateReal(s || "0")), state.ineqSign, state.format); }
    catch (e: any) { state.ineqOut = e?.message ?? "Math ERROR"; }
    render();
  });

  document.getElementById("vecDim")?.addEventListener("change", e => { state.vec3D = (e.target as HTMLSelectElement).value === "3"; render(); });
  document.getElementById("vecOpSel")?.addEventListener("change", e => { state.vecOp = (e.target as HTMLSelectElement).value; });
  document.querySelectorAll<HTMLInputElement>("[data-va]").forEach(el => el.oninput = () => { state.vecA[Number(el.dataset.va)] = el.value; });
  document.querySelectorAll<HTMLInputElement>("[data-vb]").forEach(el => el.oninput = () => { state.vecB[Number(el.dataset.vb)] = el.value; });
  document.getElementById("vecRun")?.addEventListener("click", () => {
    try {
      const d = state.vec3D ? 3 : 2;
      const a = state.vecA.slice(0, d).map(s => evaluateReal(s || "0")), b = state.vecB.slice(0, d).map(s => evaluateReal(s || "0"));
      if (state.vecOp === "add") state.vecOut = `[ ${VectorCalc.add(a, b).map(v => formatNumber(v, state.format)).join(", ")} ]`;
      else if (state.vecOp === "sub") state.vecOut = `[ ${VectorCalc.sub(a, b).map(v => formatNumber(v, state.format)).join(", ")} ]`;
      else if (state.vecOp === "dot") state.vecOut = `A·B = ${formatNumber(VectorCalc.dot(a, b), state.format)}`;
      else if (state.vecOp === "cross") state.vecOut = `[ ${VectorCalc.cross(a, b).map(v => formatNumber(v, state.format)).join(", ")} ]`;
      else if (state.vecOp === "mag") state.vecOut = `|A| = ${formatNumber(VectorCalc.mag(a), state.format)}`;
      else state.vecOut = `θ = ${formatNumber(VectorCalc.angle(a, b, state.angleUnit), state.format)} ${state.angleUnit}`;
    } catch (e: any) { state.vecOut = e?.message ?? "Math ERROR"; }
    render();
  });

  document.getElementById("matNSel")?.addEventListener("change", e => { state.matN = Number((e.target as HTMLSelectElement).value); render(); });
  document.getElementById("matOpSel")?.addEventListener("change", e => { state.matOp = (e.target as HTMLSelectElement).value; render(); });
  document.querySelectorAll<HTMLInputElement>("[data-ma]").forEach(el => el.oninput = () => { const [r, c] = el.dataset.ma!.split("_").map(Number); state.matA[r][c] = el.value; });
  document.querySelectorAll<HTMLInputElement>("[data-mb]").forEach(el => el.oninput = () => { const [r, c] = el.dataset.mb!.split("_").map(Number); state.matB[r][c] = el.value; });
  document.getElementById("matRun")?.addEventListener("click", runMatrix);

  document.getElementById("statType")?.addEventListener("change", e => { state.stat2Var = (e.target as HTMLSelectElement).value === "2"; render(); });
  document.getElementById("statXIn")?.addEventListener("input", e => state.statX = (e.target as HTMLInputElement).value);
  document.getElementById("statYIn")?.addEventListener("input", e => state.statY = (e.target as HTMLInputElement).value);
  document.getElementById("statRun")?.addEventListener("click", () => {
    try {
      const xs = state.statX.split(/[\s,;]+/).filter(Boolean).map(s => evaluateReal(s));
      const o = oneVarStats(xs);
      state.statOut = [`n=${o.n}  x̄=${formatDecimal(o.mean, 6)}  Σx=${formatDecimal(o.sumX, 6)}`, `σx=${formatDecimal(o.popStd, 6)}  sx=${formatDecimal(o.sampStd, 6)}`];
      if (state.stat2Var) {
        const ys = state.statY.split(/[\s,;]+/).filter(Boolean).map(s => evaluateReal(s));
        const r = linearReg(xs, ys);
        state.statOut.push(`y=${formatDecimal(r.a, 5)}+${formatDecimal(r.b, 5)}x  r=${formatDecimal(r.r, 5)}`);
      }
    } catch (e: any) { state.statOut = [e?.message ?? "Math ERROR"]; }
    render();
  });

  document.getElementById("distSel")?.addEventListener("change", e => { state.distType = (e.target as HTMLSelectElement).value; render(); });
  document.getElementById("distRun")?.addEventListener("click", () => {
    state.distP1 = (document.getElementById("dp1") as HTMLInputElement).value;
    state.distP2 = (document.getElementById("dp2") as HTMLInputElement).value;
    state.distP3 = (document.getElementById("dp3") as HTMLInputElement).value;
    state.distP4 = (document.getElementById("dp4") as HTMLInputElement).value;
    try {
      const p1 = evaluateReal(state.distP1), p2 = evaluateReal(state.distP2), p3 = evaluateReal(state.distP3), p4 = evaluateReal(state.distP4);
      const v = state.distType === "normalPD" ? DistributionCalc.normalPD(p1, p3, p4)
        : state.distType === "normalCD" ? DistributionCalc.normalCD(p1, p2, p3, p4)
        : state.distType === "invNorm" ? DistributionCalc.invNorm(p1, p3, p4)
        : state.distType === "binomPD" ? DistributionCalc.binomPD(Math.round(p1), Math.round(p2), p3)
        : state.distType === "binomCD" ? DistributionCalc.binomCD(Math.round(p1), Math.round(p2), p3)
        : state.distType === "poisPD" ? DistributionCalc.poissonPD(Math.round(p1), p2)
        : DistributionCalc.poissonCD(Math.round(p1), p2);
      state.distOut = `= ${formatDecimal(v, 8)}`;
    } catch (e: any) { state.distOut = e?.message ?? "Math ERROR"; }
    render();
  });

  document.getElementById("tRun")?.addEventListener("click", () => {
    state.tblFx = (document.getElementById("tFx") as HTMLInputElement).value;
    state.tblStart = (document.getElementById("tS") as HTMLInputElement).value;
    state.tblEnd = (document.getElementById("tE") as HTMLInputElement).value;
    state.tblStep = (document.getElementById("tSt") as HTMLInputElement).value;
    const s = evaluateReal(state.tblStart), e = evaluateReal(state.tblEnd), st = Math.max(1e-6, evaluateReal(state.tblStep));
    state.tblRows = [];
    for (let x = s, k = 0; x <= e + 1e-9 && k < 100; x += st, k++) {
      const y = evalAtX(state.tblFx, x, state.angleUnit);
      state.tblRows.push({ x: Number(formatDecimal(x, 5)), y: y !== null ? formatNumber(y, state.format) : "ERR" });
    }
    render();
  });

  document.getElementById("bSel")?.addEventListener("change", e => { state.baseCur = Number((e.target as HTMLSelectElement).value) as any; state.baseStr = state.baseCur === 10 ? String(state.baseVal) : (state.baseVal >>> 0).toString(state.baseCur).toUpperCase(); render(); });
  document.getElementById("bIn")?.addEventListener("input", e => { state.baseStr = (e.target as HTMLInputElement).value; const p = parseInt(state.baseStr, state.baseCur); if (!Number.isNaN(p)) state.baseVal = p | 0; render(); });
  document.getElementById("bNot")?.addEventListener("click", () => { state.baseVal = ~state.baseVal; state.baseStr = state.baseCur === 10 ? String(state.baseVal) : (state.baseVal >>> 0).toString(state.baseCur).toUpperCase(); render(); });

  document.getElementById("lRun")?.addEventListener("click", () => {
    state.limDir = (document.getElementById("lDir") as HTMLSelectElement).value as any;
    state.limTarget = (document.getElementById("lTgt") as HTMLInputElement).value;
    state.limExpr = (document.getElementById("lExpr") as HTMLInputElement).value;
    try { state.limOut = evaluateLimit(state.limExpr, evaluateReal(state.limTarget || "0"), state.limDir, state.format); }
    catch (e: any) { state.limOut = e?.message ?? "Math ERROR"; }
    render();
  });

  document.getElementById("vRun")?.addEventListener("click", () => {
    state.verLhs = (document.getElementById("vL") as HTMLInputElement).value;
    state.verOp = (document.getElementById("vOp") as HTMLSelectElement).value;
    state.verRhs = (document.getElementById("vR") as HTMLInputElement).value;
    try {
      const a = evaluateReal(state.verLhs, { angleUnit: state.angleUnit, complexMode: false, variables: state.vars });
      const b = evaluateReal(state.verRhs, { angleUnit: state.angleUnit, complexMode: false, variables: state.vars });
      const eps = 1e-10 * Math.max(1, Math.abs(a), Math.abs(b));
      const ok = state.verOp === "=" ? Math.abs(a - b) <= eps : state.verOp === "≠" ? Math.abs(a - b) > eps : state.verOp === ">" ? a > b + eps : state.verOp === "<" ? a < b - eps : state.verOp === "≥" ? a >= b - eps : a <= b + eps;
      state.verOut = ok ? "TRUE" : "FALSE";
    } catch { state.verOut = "Syntax ERROR"; }
    render();
  });

  document.getElementById("rRun")?.addEventListener("click", () => {
    state.ratRight = (document.getElementById("rType") as HTMLSelectElement).value === "1";
    state.ratA = (document.getElementById("rA") as HTMLInputElement).value;
    state.ratB = (document.getElementById("rB") as HTMLInputElement).value;
    state.ratCD = (document.getElementById("rCD") as HTMLInputElement).value;
    try {
      const a = evaluateReal(state.ratA), b = evaluateReal(state.ratB), cd = evaluateReal(state.ratCD);
      const x = state.ratRight ? (b * cd) / a : (a * cd) / b;
      state.ratOut = `X = ${formatNumber(x, state.format)}`;
    } catch { state.ratOut = "Math ERROR"; }
    render();
  });

  document.getElementById("mbRun")?.addEventListener("click", () => {
    state.mbDice = (document.getElementById("mbType") as HTMLSelectElement).value === "1";
    state.mbQty = Number((document.getElementById("mbQty") as HTMLSelectElement).value);
    state.mbN = (document.getElementById("mbN") as HTMLInputElement).value;
    const n = Math.max(1, Math.min(10000, Math.round(evaluateReal(state.mbN || "100"))));
    const freq = new Map<number, number>();
    for (let i = 0; i < n; i++) {
      let s = 0;
      for (let j = 0; j < state.mbQty; j++) s += state.mbDice ? (Math.floor(Math.random() * 6) + 1) : (Math.random() < 0.5 ? 1 : 0);
      freq.set(s, (freq.get(s) ?? 0) + 1);
    }
    state.mbOut = Array.from(freq.entries()).sort((a, b) => a[0] - b[0]).map(([k, c]) => `${state.mbDice ? "Sum" : "Heads"} ${k}: ${c} (${((c * 100) / n).toFixed(1)}%)`);
    render();
  });

  document.querySelectorAll<HTMLInputElement>("[data-sh]").forEach(el => el.oninput = () => { const [r, c] = el.dataset.sh!.split("_").map(Number); state.sheet[r][c] = el.value; });
  document.getElementById("shRun")?.addEventListener("click", () => { state.sheetVal = evaluateSpreadsheet(state.sheet); render(); });

  document.getElementById("tvmRun")?.addEventListener("click", () => {
    state.tvmTarget = (document.getElementById("tvmT") as HTMLSelectElement).value as any;
    state.tvmN = (document.getElementById("tvmN") as HTMLInputElement).value;
    state.tvmI = (document.getElementById("tvmI") as HTMLInputElement).value;
    state.tvmPV = (document.getElementById("tvmPV") as HTMLInputElement).value;
    state.tvmPMT = (document.getElementById("tvmPMT") as HTMLInputElement).value;
    state.tvmFV = (document.getElementById("tvmFV") as HTMLInputElement).value;
    state.tvmPY = (document.getElementById("tvmPY") as HTMLInputElement).value;
    try {
      const v = solveTVM(state.tvmTarget, evaluateReal(state.tvmN), evaluateReal(state.tvmI), evaluateReal(state.tvmPV), evaluateReal(state.tvmPMT), evaluateReal(state.tvmFV), evaluateReal(state.tvmPY));
      state.tvmOut = `${state.tvmTarget} = ${formatDecimal(v, 8)}`;
    } catch { state.tvmOut = "Math ERROR"; }
    render();
  });

  document.getElementById("elemQ")?.addEventListener("input", e => {
    state.elemQuery = (e.target as HTMLInputElement).value;
    document.getElementById("elemList")!.innerHTML = renderElements();
    bindInsert();
  });
  document.querySelectorAll<HTMLElement>("[data-pick]").forEach(el => el.onclick = () => pick(el.dataset.pick!));
  document.getElementById("menuBack")?.addEventListener("click", pressLeft);
  document.getElementById("convIn")?.addEventListener("input", e => {
    state.convIn = (e.target as HTMLInputElement).value;
    document.getElementById("convOut")!.textContent = convText();
  });
  for (const id of ["convFrom", "convTo"] as const)
    document.getElementById(id)?.addEventListener("change", e => { state[id] = Number((e.target as HTMLSelectElement).value); render(); });
  document.getElementById("convSwap")?.addEventListener("click", () => { [state.convFrom, state.convTo] = [state.convTo, state.convFrom]; render(); });
  document.getElementById("convIns")?.addEventListener("click", () => {
    const v = convValue();
    if (v !== null) { state.mode = calcMode(); insert(`(${String(v).replace("e", "E")})`); }
  });

  // Keypad clicks
  document.querySelectorAll<HTMLButtonElement>("[data-num]").forEach(btn => btn.onclick = () => {
    const n = btn.dataset.num!;
    if (state.isShift) {
      const map: Record<string, Mode> = { "7": "CONST", "8": "CONV", "9": "VARS", "4": "MATRIX", "5": "VECTOR", "6": "EQN", "1": "STAT", "2": "CMPLX", "3": "BASE-N" };
      if (map[n]) { openMode(map[n]); return; }
      if (n === "0") { insert("Rnd("); return; }
    }
    insert(n);
  });

  document.querySelectorAll<HTMLButtonElement>("[data-act]").forEach(btn => btn.onclick = () => {
    const a = btn.dataset.act!;
    const v = btn.dataset.var;
    if (v && state.isSto) { storeToVar(v); return; }
    if (v && (state.isAlpha || inMenu())) { insert(v); return; }
    if (a === "shift") { state.isShift = !state.isShift; if (state.isShift) { state.isAlpha = false; state.isSto = false; } render(); return; }
    if (a === "alpha") { state.isAlpha = !state.isAlpha; if (state.isAlpha) { state.isShift = false; state.isSto = false; } render(); return; }
    if (a === "sto") {
      if (state.isShift) { state.isShift = false; state.isSto = false; openMode("VARS"); return; }
      if (state.isSto) { state.isSto = false; openMode("VARS"); return; }
      state.isSto = true; state.isShift = false; state.isAlpha = false; render(); return;
    }
    if (a === "hyp") { if (state.isShift) insert("i"); else { state.isHyp = !state.isHyp; render(); } return; }
    if (a === "mode") { openMode(state.mode === "HOME" ? "COMP" : "HOME"); return; }
    if (a === "on" || a === "ac") { resetCalc(); return; }
    if (a === "varx") {
      if (state.isShift) insert("⁻¹");
      else if (state.isAlpha) insert("!");
      else insert("x");
      return;
    }
    if (a === "eng") {
      if (state.isAlpha) insert("i");
      else insert("e");
      return;
    }
    if (a === "del") {
      if (state.isShift) { clearFlags(); state.isIns = true; state.fresh = false; render(); } else pressDel();
      return;
    }
    if (a === "eq") { if (state.solvePrompt) runSolve(); else evalCurrent(); return; }
    if (a === "calc") {
      if (state.isShift) openSolve("SOLVE");
      else if (state.isAlpha) insert("=");
      else openSolve("CALC");
      return;
    }
    if (a === "tiY") { openMode("GRAPH"); state.graphEditor = !state.graphEditor; render(); return; }
    if (a === "tiG") { openMode(state.mode === "GRAPH" && !state.graphEditor ? "COMP" : "GRAPH"); state.graphEditor = false; render(); return; }
    if (a === "tiT") { openMode("GRAPH"); state.graphEditor = false; state.traceOn = !state.traceOn; render(); return; }
    if (a === "tiZ") { openMode("GRAPH"); state.graphEditor = false; state.xMin = -10; state.xMax = 10; state.yMin = -6.5; state.yMax = 6.5; render(); return; }
    if (a === "left") { if (state.mode === "GRAPH" && state.traceOn) state.traceX -= (state.xMax - state.xMin) / 40; else { pressLeft(); return; } render(); return; }
    if (a === "right") { if (state.mode === "GRAPH" && state.traceOn) state.traceX += (state.xMax - state.xMin) / 40; else { state.fresh = false; moveRight(state.ed); } render(); return; }
    if (a === "up" || a === "down") { pressVertical(a); return; }
    if (a === "drg") { if (state.isShift) insert("∠"); else { state.angleUnit = state.angleUnit === "D" ? "R" : state.angleUnit === "R" ? "G" : "D"; render(); } return; }
    if (a === "sd") { state.format = state.format === "Standard" ? "Decimal" : "Standard"; showVal(); render(); return; }
    if (a === "mplus") { const v = currentValue(); if (v) state.vars.M = state.isShift ? state.vars.M.sub(v) : state.vars.M.add(v); state.isShift = false; render(); return; }

    type Key = Parameters<typeof insert>[0];
    const insMap: Record<string, [Key, Key]> = {
      intg: ["∫(", "d/dx("], inv: ["⁻¹", "!"], logb: ["log(", "Σ("],
      frac: [{ tpl: "frac" }, { tpl: "frac" }], sqrt: [{ tpl: "sqrt" }, "∛("], sq: ["²", "³"], pow: [{ tpl: "pow" }, "nthRoot("],
      log: ["log(", { tpl: "pow", before: "10" }], ln: ["ln(", { tpl: "pow", before: "e" }], neg: ["-", "abs("],
      varx: ["x", "π"], eng: ["e", "e"], lp: ["(", "%"], rp: [")", ","],
      mul: ["×", "P"], div: ["÷", "C"], add: ["+", "Pol("], sub: ["−", "Rec("],
      dot: [".", "Ran#"], exp10: [{ tpl: "pow", before: "×10" }, "π"], ans: ["Ans", "PreAns"]
    };
    if (["sin", "cos", "tan"].includes(a)) {
      const fn = state.isHyp ? `${state.isShift ? "a" : ""}${a}h(` : `${a}${state.isShift ? "⁻¹" : ""}(`;
      insert(fn); return;
    }
    if (insMap[a]) insert(state.isShift ? insMap[a][1] : insMap[a][0]);
  });
}

// Hardware Keyboard Listener (Windows / Cross-platform)
window.addEventListener("keydown", (e) => {
  if (e.target instanceof HTMLInputElement || e.target instanceof HTMLSelectElement) {
    if (e.key === "Escape") (e.target as HTMLElement).blur();
    return;
  }
  if (e.ctrlKey || e.metaKey) return;
  if (state.helpOpen) { if (e.key === "Escape") { state.helpOpen = false; render(); } return; }
  if (e.key === "Enter" || e.key === "=") { e.preventDefault(); if (state.solvePrompt) runSolve(); else evalCurrent(); return; }
  if (e.key === "Backspace") { e.preventDefault(); pressDel(); return; }
  if (e.key === "Escape") { resetCalc(); return; }
  if (e.key === "ArrowLeft") { pressLeft(); return; }
  if (e.key === "ArrowRight") { state.fresh = false; moveRight(state.ed); render(); return; }
  if (e.key === "ArrowUp" || e.key === "ArrowDown") { e.preventDefault(); pressVertical(e.key === "ArrowUp" ? "up" : "down"); return; }
  if (inMenu() && /^[a-fmx]$/i.test(e.key)) { pick(/x/i.test(e.key) ? "x" : e.key.toUpperCase()); return; }
  if (e.key === "^") { insert({ tpl: "pow" }); return; }
  if (/^[0-9.(),!%xi]$/.test(e.key)) { insert(e.key); return; }
  if (e.key === "+") insert("+");
  else if (e.key === "-") insert("−");
  else if (e.key === "*") insert("×");
  else if (e.key === "/") { e.preventDefault(); insert({ tpl: "frac" }); }
  else if (e.key === "p") insert("π");
  else if (e.key === "s") insert("sin(");
  else if (e.key === "c") insert("cos(");
  else if (e.key === "t") insert("tan(");
  else if (e.key === "r") insert({ tpl: "sqrt" });
  else if (e.key === "l") insert("ln(");
});

window.addEventListener("resize", () => {
  if (state.mode === "GRAPH" && !state.graphEditor) {
    const c = document.getElementById("gCanvas") as HTMLCanvasElement | null;
    if (c) drawGraphCanvas(c);
  }
});

const isTauri = "__TAURI_INTERNALS__" in window || location.hostname.endsWith("tauri.localhost");
if ("serviceWorker" in navigator) {
  if (isTauri) {
    navigator.serviceWorker.getRegistrations().then((regs) => {
      regs.forEach((r) => r.unregister());
    }).catch(() => {});
    if ("caches" in window) {
      caches.keys().then((keys) => keys.forEach((k) => caches.delete(k))).catch(() => {});
    }
  } else if (location.protocol.startsWith("http")) {
    navigator.serviceWorker.register("./sw.js").catch(() => {});
  }
}

try {
  render();
} catch (err) {
  const root = document.getElementById("app");
  if (root) root.innerHTML = `<pre style="padding:16px;color:#b00;white-space:pre-wrap">Render error: ${String(err)}</pre>`;
}
