import { CONVERSIONS, convertUnit } from "./lookup.ts";
export type AngleUnit = "D" | "R" | "G";
export type DisplayFormat = "Standard" | "Decimal" | "a/b" | "a b/c" | "SCI" | "ENG";

export function toRad(v: number, u: AngleUnit): number {
  if (u === "D") return (v * Math.PI) / 180;
  if (u === "G") return (v * Math.PI) / 200;
  return v;
}

export function fromRad(r: number, u: AngleUnit): number {
  if (u === "D") return (r * 180) / Math.PI;
  if (u === "G") return (r * 200) / Math.PI;
  return r;
}

export function cleanZero(v: number): number {
  return Math.abs(v) < 1e-13 ? 0 : v;
}

// Rounding noise is judged relative to the operands, so genuinely small values (h, mₑ, ...) survive.
function sumClean(a: number, b: number): number {
  const s = a + b;
  if (Number.isInteger(a) && Number.isInteger(b)) return s;
  return Math.abs(s) < 5e-15 * Math.max(Math.abs(a), Math.abs(b)) ? 0 : s;
}
function sinClean(rad: number): number {
  const v = Math.sin(rad);
  return Math.abs(v) < 1e-15 * Math.abs(rad) ? 0 : v;
}
function cosClean(rad: number): number {
  const v = Math.cos(rad);
  return Math.abs(v) < 1e-15 * Math.abs(rad) ? 0 : v;
}

export class Complex {
  re: number;
  im: number;
  constructor(re: number, im = 0) {
    this.re = re;
    this.im = im;
  }
  static zero = new Complex(0, 0);
  static one = new Complex(1, 0);
  static i = new Complex(0, 1);

  get isReal(): boolean { return Math.abs(this.im) < 1e-12; }
  get mag(): number { return Math.hypot(this.re, this.im); }
  get argRad(): number { return Math.atan2(this.im || 0, this.re); } // -0 would turn Arg(-1) into -180°
  get conj(): Complex { return new Complex(this.re, -this.im); }

  static fromPolar(r: number, ang: number, u: AngleUnit): Complex {
    const rad = toRad(ang, u);
    return new Complex(r * cosClean(rad), r * sinClean(rad));
  }
  add(o: Complex): Complex { return new Complex(sumClean(this.re, o.re), sumClean(this.im, o.im)); }
  sub(o: Complex): Complex { return new Complex(sumClean(this.re, -o.re), sumClean(this.im, -o.im)); }
  neg(): Complex { return new Complex(-this.re, -this.im); }
  mul(o: Complex): Complex {
    return new Complex(sumClean(this.re * o.re, -this.im * o.im), sumClean(this.re * o.im, this.im * o.re));
  }
  div(o: Complex): Complex {
    if (o.re === 0 && o.im === 0) throw new Error("Math ERROR: Division by zero");
    if (o.im === 0) return new Complex(this.re / o.re, this.im / o.re);
    const d = o.re * o.re + o.im * o.im;
    return new Complex(sumClean(this.re * o.re, this.im * o.im) / d, sumClean(this.im * o.re, -this.re * o.im) / d);
  }
  static sqrt(z: Complex): Complex {
    const r = z.mag;
    const re = Math.sqrt((r + z.re) / 2);
    const im = (z.im < 0 ? -1 : 1) * Math.sqrt(Math.max(0, (r - z.re) / 2));
    return new Complex(re, im);
  }
  static exp(z: Complex): Complex {
    const e = Math.exp(z.re);
    return new Complex(e * cosClean(z.im), e * sinClean(z.im));
  }
  static ln(z: Complex): Complex {
    const r = z.mag;
    if (r <= 0) throw new Error("Math ERROR: ln(0)");
    return new Complex(Math.log(r), z.argRad);
  }
  static pow(b: Complex, e: Complex): Complex {
    if (b.mag === 0) {
      if (e.isReal && e.re > 0) return Complex.zero;
      if (e.isReal && e.re === 0) return Complex.one;
      throw new Error("Math ERROR: 0^neg");
    }
    if (e.isReal && Math.abs(e.re - Math.round(e.re)) < 1e-12 && Math.abs(e.re) <= 64) {
      const n = Math.round(e.re);
      if (n === 0) return Complex.one;
      let res = Complex.one;
      let base = n > 0 ? b : Complex.one.div(b);
      let k = Math.abs(n);
      while (k > 0) {
        if (k & 1) res = res.mul(base);
        base = base.mul(base);
        k >>= 1;
      }
      return res;
    }
    return Complex.exp(Complex.ln(b).mul(e));
  }

  format(mode: DisplayFormat = "Standard", polar = false, unit: AngleUnit = "D"): string {
    if (polar) {
      return `${formatNumber(this.mag, mode)}∠${formatNumber(fromRad(this.argRad, unit), mode)}`;
    }
    if (this.isReal) {
      if (this.re !== 0 && Math.abs(this.re) < 1e-12) return mode === "ENG" ? formatEng(this.re) : formatSci(this.re, 10);
      return formatNumber(this.re, mode);
    }
    const imAbs = Math.abs(this.im);
    const imStr = Math.abs(imAbs - 1) < 1e-12 ? "i" : `${formatNumber(imAbs, mode)}i`;
    if (Math.abs(this.re) < 1e-12) return this.im < 0 ? `-${imStr}` : imStr;
    return `${formatNumber(this.re, mode)}${this.im < 0 ? " - " : " + "}${imStr}`;
  }
}

export function gcdInt(a: number, b: number): number {
  let x = Math.abs(Math.trunc(a));
  let y = Math.abs(Math.trunc(b));
  while (y !== 0) { const t = x % y; x = y; y = t; }
  return Math.max(1, x);
}

export function approxRational(value: number, maxDen = 10000, tol = 1e-10): { num: number; den: number } | null {
  if (!Number.isFinite(value) || Math.abs(value) >= 1e12) return null;
  if (Math.abs(value) >= 1e10 && !Number.isInteger(value)) return null;
  const sign = value < 0 ? -1 : 1;
  const x = Math.abs(value);
  let h1 = 1, h2 = 0, k1 = 0, k2 = 1, b = x;
  for (let i = 0; i < 64; i++) {
    const a = Math.floor(b);
    const h = a * h1 + h2;
    const k = a * k1 + k2;
    if (k > maxDen || !Number.isSafeInteger(h) || !Number.isSafeInteger(k)) break;
    h2 = h1; h1 = h; k2 = k1; k1 = k;
    if (Math.abs(x - h1 / k1) <= tol * Math.max(1, x)) {
      const g = gcdInt(h1, k1);
      return { num: sign * (h1 / g), den: k1 / g };
    }
    const rem = b - a;
    if (rem < 1e-12) break;
    b = 1 / rem;
  }
  if (k1 > 0 && k1 <= maxDen && Math.abs(x - h1 / k1) <= tol * Math.max(1, x)) {
    const g = gcdInt(h1, k1);
    return { num: sign * (h1 / g), den: k1 / g };
  }
  return null;
}

function trimZeros(s: string): string {
  if (!s.includes(".")) return s;
  return s.replace(/\.?0+$/, "");
}

export function formatDecimal(raw: number, digits = 10): string {
  const v = cleanZero(raw);
  if (Number.isNaN(v)) return "NaN";
  if (!Number.isFinite(v)) return v > 0 ? "∞" : "-∞";
  if (v === 0) return "0";
  const av = Math.abs(v);
  if (av >= 1e10 || av < 1e-4) return formatSci(v, digits);
  const r = Math.round(v * 1e10) / 1e10;
  if (Math.abs(r - Math.round(r)) < 1e-11 && Math.abs(r) < 1e12) return String(Math.round(r));
  return trimZeros(Number(v.toPrecision(digits)).toString());
}

export function formatSci(raw: number, sig = 9): string {
  if (raw === 0) return "0";
  const [m, exp] = raw.toExponential(sig - 1).split("e");
  return `${trimZeros(m)}×10^${Number(exp)}`;
}

export function formatEng(v: number): string {
  if (v === 0) return "0";
  const exp = Math.floor(Math.log10(Math.abs(v)) / 3) * 3;
  const m = v / Math.pow(10, exp);
  const ms = trimZeros(m.toFixed(6));
  return exp === 0 ? ms : `${ms}×10^${exp}`;
}

function fmtSym(num: number, den: number, sym: string): string {
  const sign = num < 0 ? "-" : "";
  const an = Math.abs(num);
  const top = an === 1 ? sym : `${an}${sym}`;
  return den === 1 ? `${sign}${top}` : `${sign}${top}/${den}`;
}

export function formatStandard(raw: number): string {
  const v = cleanZero(raw);
  if (!Number.isFinite(v)) return formatDecimal(v);
  if (v === 0) return "0";
  // No fraction shown here (denominator ≤ 1000) can be this small.
  if (Math.abs(v) < 1e-3) return formatDecimal(v);
  const rat = approxRational(v, 1000, 1e-11);
  if (rat) {
    if (rat.den === 1) return String(rat.num);
    if (Math.abs(rat.num) < 10000) return `${rat.num}/${rat.den}`;
  }
  const piR = approxRational(v / Math.PI, 120, 1e-10);
  if (piR && piR.num !== 0 && Math.abs(piR.num) <= 10000) return fmtSym(piR.num, piR.den, "π");
  for (const k of [2, 3, 5, 6, 7, 10, 11, 13, 14, 15]) {
    const rr = approxRational(v / Math.sqrt(k), 48, 1e-10);
    if (rr && rr.num !== 0 && Math.abs(rr.num) <= 48) return fmtSym(rr.num, rr.den, `√${k}`);
  }
  return formatDecimal(v);
}

export function formatNumber(raw: number, mode: DisplayFormat): string {
  const v = cleanZero(raw);
  if (mode === "Standard") return formatStandard(v);
  if (mode === "Decimal") return formatDecimal(v);
  if (mode === "SCI") return formatSci(v);
  if (mode === "ENG") return formatEng(v);
  const r = approxRational(v, 10000, 1e-10);
  if (!r || (r.num === 0 && v !== 0)) return formatDecimal(v);
  if (mode === "a/b" || r.den === 1) return r.den === 1 ? `${r.num}` : `${r.num}/${r.den}`;
  const whole = Math.trunc(r.num / r.den);
  const rem = Math.abs(r.num % r.den);
  return whole === 0 ? `${r.num}/${r.den}` : `${whole} ${rem}/${r.den}`;
}

// MARK: - Tokenizer & Recursive Descent Parser

const CONV_RE = new RegExp(CONVERSIONS.map(c => c.name).sort((a, b) => b.length - a.length)
  .map(n => n.replace(/[()]/g, "\\$&")).join("|"), "g");

export interface EvalContext {
  angleUnit: AngleUnit;
  complexMode: boolean;
  variables: Record<string, Complex>;
  // Set when Pol( or Rec( is evaluated: (r, θ) or (x, y).
  pair?: { name: "Pol" | "Rec"; a: number; b: number };
}

type Tok =
  | { t: "num"; v: number }
  | { t: "id"; v: string }
  | { t: "op"; v: string }
  | { t: "conv"; v: number }; // index in CONVERSIONS

const FUNC_NAMES = new Set([
  "sin", "cos", "tan", "asin", "acos", "atan",
  "sinh", "cosh", "tanh", "asinh", "acosh", "atanh",
  "log", "ln", "logbase", "sqrt", "cbrt", "nthroot",
  "abs", "exp", "floor", "ceil", "round", "fact",
  "gcd", "lcm", "intg", "deriv", "sum", "prod",
  "arg", "conjg", "rep", "imp", "ranint", "rnd", "pol", "rec"
]);

// Names the keypad can type back to back ("πx", "2AB", "Asin("), longest first.
const NAMES = [...FUNC_NAMES, "nthRoot", "Rnd", "Pol", "Rec", "PreAns", "Ans", "Ran#", "pi", ..."ABCDEFMxyzeit"]
  .sort((a, b) => b.length - a.length);
const NAMES_RE = new RegExp(NAMES.join("|"), "g");
function splitNames(id: string): string[] {
  const parts = id.match(NAMES_RE);
  return parts && parts.join("") === id ? parts : [id];
}

function gammaLanczos(z: number): number {
  const g = 7;
  const p = [
    0.99999999999980993, 676.5203681218851, -1259.1392167224028,
    771.32342877765313, -176.61502916214059, 12.507343278686905,
    -0.13857109526572012, 9.9843695780195716e-6, 1.5056327351493116e-7
  ];
  if (z < 0.5) return Math.PI / (Math.sin(Math.PI * z) * gammaLanczos(1 - z));
  z -= 1;
  let x = p[0];
  for (let i = 1; i < g + 2; i++) x += p[i] / (z + i);
  const t = z + g + 0.5;
  return Math.sqrt(2 * Math.PI) * Math.pow(t, z + 0.5) * Math.exp(-t) * x;
}

export function factorial(n: number): number {
  if (n < 0 || n > 170) throw new Error("Math ERROR: Factorial domain");
  if (Math.abs(n - Math.round(n)) < 1e-12) {
    let acc = 1;
    for (let i = 2; i <= Math.round(n); i++) acc *= i;
    return acc;
  }
  return gammaLanczos(n + 1);
}

export function nPr(n: number, r: number): number {
  if (n < 0 || r < 0 || r > n || Math.abs(n - Math.round(n)) > 1e-12 || Math.abs(r - Math.round(r)) > 1e-12)
    throw new Error("Math ERROR: nPr domain");
  let acc = 1;
  for (let i = 0; i < Math.round(r); i++) acc *= Math.round(n) - i;
  return acc;
}

export function nCr(n: number, r: number): number {
  if (n < 0 || r < 0 || r > n || Math.abs(n - Math.round(n)) > 1e-12 || Math.abs(r - Math.round(r)) > 1e-12)
    throw new Error("Math ERROR: nCr domain");
  const ni = Math.round(n);
  const ri = Math.min(Math.round(r), ni - Math.round(r));
  let acc = 1;
  for (let i = 1; i <= ri; i++) acc = (acc * (ni - ri + i)) / i;
  return Math.round(acc);
}

export function tokenize(raw: string): Tok[] {
  const s = raw
    .replace(CONV_RE, m => `▸${CONVERSIONS.findIndex(c => c.name === m)};`)
    .replace(/×|·/g, "*")
    .replace(/÷/g, "/")
    .replace(/−|–/g, "-")
    .replace(/π/g, "pi")
    .replace(/√/g, "sqrt")
    .replace(/∛/g, "cbrt")
    .replace(/∫/g, "intg")
    .replace(/Σ/g, "sum")
    .replace(/Π/g, "prod")
    .replace(/d\/dx/g, "deriv")
    .replace(/sin⁻¹/g, "asin")
    .replace(/cos⁻¹/g, "acos")
    .replace(/tan⁻¹/g, "atan")
    .replace(/⁻¹/g, "~");

  const rawToks: Tok[] = [];
  let i = 0;
  const canComb = (prev?: Tok) =>
    prev && (prev.t === "num" || (prev.t === "op" && [")", "!", "²", "³"].includes(prev.v)));

  while (i < s.length) {
    const c = s[i];
    if (/\s/.test(c)) { i++; continue; }

    if (/[0-9.]/.test(c)) {
      let num = "";
      let hasDot = false;
      while (i < s.length && (/[0-9]/.test(s[i]) || (s[i] === "." && !hasDot))) {
        if (s[i] === ".") hasDot = true;
        num += s[i++];
      }
      if (i < s.length && s[i] === "E") {
        const save = i++;
        let exp = "E";
        if (i < s.length && (s[i] === "+" || s[i] === "-")) exp += s[i++];
        let digs = "";
        while (i < s.length && /[0-9]/.test(s[i])) digs += s[i++];
        if (digs) num += exp + digs; else i = save;
      }
      const v = Number(num);
      if (Number.isNaN(v)) throw new Error(`Syntax ERROR: '${num}'`);
      rawToks.push({ t: "num", v });
      continue;
    }

    if (/[a-zA-Z_]/.test(c)) {
      if ((c === "C" || c === "P") && canComb(rawToks[rawToks.length - 1]) && !/[a-zA-Z]/.test(s[i + 1] ?? "")) {
        rawToks.push({ t: "op", v: c === "C" ? "nCr" : "nPr" });
        i++;
        continue;
      }
      let id = "";
      while (i < s.length && /[a-zA-Z0-9_#]/.test(s[i])) id += s[i++];
      if (id === "nCr" || id === "nPr") rawToks.push({ t: "op", v: id });
      else for (const v of splitNames(id)) rawToks.push({ t: "id", v });
      continue;
    }

    if (c === "▸") {
      const end = s.indexOf(";", i);
      if (end < 0) throw new Error("Syntax ERROR");
      rawToks.push({ t: "conv", v: Number(s.slice(i + 1, end)) });
      i = end + 1;
      continue;
    }

    if ("+-*/^∠(),!%²³~".includes(c)) {
      rawToks.push({ t: "op", v: c });
      i++;
      continue;
    }
    throw new Error(`Syntax ERROR: '${c}'`);
  }

  // Insert implicit multiplication ("&"), which binds tighter than × and ÷ as on Casio: 1÷2π = 1÷(2π)
  const out: Tok[] = [];
  for (const tok of rawToks) {
    const prev = out[out.length - 1];
    if (prev) {
      const prevVal =
        prev.t === "num" || prev.t === "conv" ||
        (prev.t === "op" && [")", "!", "%", "²", "³", "~"].includes(prev.v)) ||
        (prev.t === "id" && !FUNC_NAMES.has(prev.v.toLowerCase()));
      const nextVal = tok.t === "num" || tok.t === "id" || (tok.t === "op" && tok.v === "(");
      if (prevVal && nextVal) out.push({ t: "op", v: "&" });
    }
    out.push(tok);
  }
  return out;
}

class Parser {
  pos = 0;
  constructor(private toks: Tok[], private ctx: EvalContext) {}
  get cur(): Tok | undefined { return this.toks[this.pos]; }
  get isEnd(): boolean { return this.pos >= this.toks.length; }
  adv(): Tok { return this.toks[this.pos++]; }
  private isOp(v: string): boolean { const c = this.toks[this.pos]; return c?.t === "op" && c.v === v; }

  parseExpr(): Complex { return this.parseAdd(); }

  private parseAdd(): Complex {
    let lhs = this.parseMul();
    while (this.cur?.t === "op" && (this.cur.v === "+" || this.cur.v === "-")) {
      const op = this.adv().v;
      lhs = op === "+" ? lhs.add(this.parseMul()) : lhs.sub(this.parseMul());
    }
    return lhs;
  }

  private parseMul(): Complex {
    let lhs = this.parseComb();
    while (this.cur?.t === "op" && (this.cur.v === "*" || this.cur.v === "/")) {
      const op = this.adv().v;
      lhs = op === "*" ? lhs.mul(this.parseComb()) : lhs.div(this.parseComb());
    }
    return lhs;
  }

  private parseImplied(): Complex {
    let lhs = this.parseConv();
    while (this.isOp("&")) { this.adv(); lhs = lhs.mul(this.parseConv()); }
    return lhs;
  }

  // Unit commands bind looser than the minus sign, as on Casio: -40°F▸°C = (-40)°F▸°C
  private parseConv(): Complex {
    let v = this.parseUnary();
    while (this.cur?.t === "conv") {
      const { from, to } = CONVERSIONS[(this.adv() as { v: number }).v];
      if (!v.isReal) throw new Error("Math ERROR");
      v = new Complex(convertUnit(v.re, from, to));
    }
    return v;
  }

  private parseComb(): Complex {
    let lhs = this.parseImplied();
    while (this.cur?.t === "op" && ["nCr", "nPr", "∠"].includes(this.cur.v)) {
      const op = this.adv().v;
      const rhs = this.parseImplied();
      if (!lhs.isReal || !rhs.isReal) throw new Error("Math ERROR: requires real args");
      if (op === "nCr") lhs = new Complex(nCr(lhs.re, rhs.re));
      else if (op === "nPr") lhs = new Complex(nPr(lhs.re, rhs.re));
      else lhs = Complex.fromPolar(lhs.re, rhs.re, this.ctx.angleUnit);
    }
    return lhs;
  }

  private parseUnary(): Complex {
    if (this.cur?.t === "op" && this.cur.v === "+") { this.adv(); return this.parseUnary(); }
    if (this.cur?.t === "op" && this.cur.v === "-") { this.adv(); return this.parseUnary().neg(); }
    return this.parsePow();
  }

  private parsePow(): Complex {
    const base = this.parsePost();
    if (this.cur?.t === "op" && this.cur.v === "^") {
      this.adv();
      return Complex.pow(base, this.parseUnary());
    }
    return base;
  }

  private parsePost(): Complex {
    let v = this.parsePrim();
    while (this.cur?.t === "op" && ["!", "%", "²", "³", "~"].includes(this.cur.v)) {
      const op = this.adv().v;
      if (op === "!") {
        if (!v.isReal) throw new Error("Math ERROR");
        v = new Complex(factorial(v.re));
      } else if (op === "%") v = v.div(new Complex(100));
      else if (op === "²") v = v.mul(v);
      else if (op === "³") v = v.mul(v).mul(v);
      else v = Complex.one.div(v);
    }
    return v;
  }

  // As on Casio, closing parentheses may be left out at the very end.
  private closeParen() {
    if (this.isOp(")")) this.adv();
    else if (!this.isEnd) throw new Error("Syntax ERROR: missing ')'");
  }

  private parsePrim(): Complex {
    const tok = this.cur;
    if (!tok) throw new Error("Syntax ERROR");
    if (tok.t === "num") { this.adv(); return new Complex(tok.v); }
    if (tok.t === "op" && tok.v === "(") {
      this.adv();
      const v = this.parseExpr();
      this.closeParen();
      return v;
    }
    if (tok.t === "id") {
      this.adv();
      const lower = tok.v.toLowerCase();
      if (["intg", "deriv", "sum", "prod"].includes(lower)) return this.parseCalcFn(lower);
      if (FUNC_NAMES.has(lower)) return this.parseStdFn(lower);
      if (lower === "pi") return new Complex(Math.PI);
      if (lower === "e") return new Complex(Math.E);
      if (lower === "i") return Complex.i;
      if (lower === "ran#") return new Complex(Math.random());
      const v = this.ctx.variables[tok.v] ?? this.ctx.variables[lower] ?? this.ctx.variables[tok.v.toUpperCase()];
      if (v) return v;
      throw new Error(`Syntax ERROR: '${tok.v}'`);
    }
    throw new Error("Syntax ERROR");
  }

  private parseStdFn(name: string): Complex {
    const args: Complex[] = [];
    if (this.isOp("(")) {
      this.adv();
      if (!this.isOp(")")) {
        while (true) {
          args.push(this.parseExpr());
          if (this.isOp(",")) this.adv();
          else break;
        }
      }
      this.closeParen();
    } else {
      args.push(this.parseUnary());
    }
    const r = (idx: number) => {
      if (!args[idx]?.isReal) throw new Error(`Math ERROR: ${name}`);
      return args[idx].re;
    };
    switch (name) {
      case "sin": return new Complex(sinClean(toRad(r(0), this.ctx.angleUnit)));
      case "cos": return new Complex(cosClean(toRad(r(0), this.ctx.angleUnit)));
      case "tan": {
        const rad = toRad(r(0), this.ctx.angleUnit);
        if (cosClean(rad) === 0) throw new Error("Math ERROR: tan");
        return new Complex(sinClean(rad) === 0 ? 0 : Math.tan(rad));
      }
      case "asin": { const x = r(0); if (x < -1 || x > 1) throw new Error("Math ERROR"); return new Complex(fromRad(Math.asin(x), this.ctx.angleUnit)); }
      case "acos": { const x = r(0); if (x < -1 || x > 1) throw new Error("Math ERROR"); return new Complex(fromRad(Math.acos(x), this.ctx.angleUnit)); }
      case "atan": return new Complex(fromRad(Math.atan(r(0)), this.ctx.angleUnit));
      case "sinh": return new Complex(Math.sinh(r(0)));
      case "cosh": return new Complex(Math.cosh(r(0)));
      case "tanh": return new Complex(Math.tanh(r(0)));
      case "asinh": return new Complex(Math.asinh(r(0)));
      case "acosh": { const x = r(0); if (x < 1) throw new Error("Math ERROR"); return new Complex(Math.acosh(x)); }
      case "atanh": { const x = r(0); if (x <= -1 || x >= 1) throw new Error("Math ERROR"); return new Complex(Math.atanh(x)); }
      case "log":
        if (args.length === 2) {
          const b = r(0), x = r(1);
          if (b <= 0 || b === 1 || x <= 0) throw new Error("Math ERROR");
          return new Complex(Math.log(x) / Math.log(b));
        }
        { const x = r(0); if (x <= 0) throw new Error("Math ERROR"); return new Complex(Math.log10(x)); }
      case "logbase": {
        const b = r(0), x = r(1);
        if (b <= 0 || b === 1 || x <= 0) throw new Error("Math ERROR");
        return new Complex(Math.log(x) / Math.log(b));
      }
      case "ln":
        if (this.ctx.complexMode) return Complex.ln(args[0]);
        { const x = r(0); if (x <= 0) throw new Error("Math ERROR"); return new Complex(Math.log(x)); }
      case "exp": return Complex.exp(args[0]);
      case "sqrt":
        if (this.ctx.complexMode) return Complex.sqrt(args[0]);
        { const x = r(0); if (x < 0) throw new Error("Math ERROR"); return new Complex(Math.sqrt(x)); }
      case "cbrt": return new Complex(Math.cbrt(r(0)));
      case "nthroot": {
        const n = r(0), x = r(1);
        if (n === 0) throw new Error("Math ERROR");
        if (x < 0 && Math.abs(n - Math.round(n)) < 1e-12 && Math.round(n) % 2 !== 0)
          return new Complex(-Math.pow(-x, 1 / n));
        if (x < 0) throw new Error("Math ERROR");
        return new Complex(Math.pow(x, 1 / n));
      }
      case "abs": return new Complex(args[0].mag);
      case "floor": return new Complex(Math.floor(r(0)));
      case "ceil": return new Complex(Math.ceil(r(0)));
      case "round": return new Complex(Math.round(r(0)));
      case "fact": return new Complex(factorial(r(0)));
      case "gcd": return new Complex(gcdInt(Math.round(r(0)), Math.round(r(1))));
      case "lcm": {
        const a = Math.abs(Math.round(r(0))), b = Math.abs(Math.round(r(1)));
        return new Complex(a === 0 || b === 0 ? 0 : (a / gcdInt(a, b)) * b);
      }
      case "arg": return new Complex(fromRad(args[0].argRad, this.ctx.angleUnit));
      case "conjg": return args[0].conj;
      case "rep": return new Complex(args[0].re);
      case "imp": return new Complex(args[0].im);
      case "rnd": return new Complex(Number(r(0).toPrecision(10)));
      case "pol": {
        const x = r(0), y = r(1), a = Math.hypot(x, y);
        this.ctx.pair = { name: "Pol", a, b: fromRad(Math.atan2(y, x), this.ctx.angleUnit) };
        return new Complex(a);
      }
      case "rec": {
        const v = Complex.fromPolar(r(0), r(1), this.ctx.angleUnit);
        this.ctx.pair = { name: "Rec", a: v.re, b: v.im };
        return new Complex(v.re);
      }
      case "ranint": {
        const a = Math.round(r(0)), b = Math.round(r(1));
        if (a > b) throw new Error("Math ERROR");
        return new Complex(Math.floor(Math.random() * (b - a + 1)) + a);
      }
      default: throw new Error(`Syntax ERROR: ${name}`);
    }
  }

  private parseCalcFn(name: string): Complex {
    if (!(this.cur?.t === "op" && this.cur.v === "(")) throw new Error("Syntax ERROR");
    this.adv();
    const slices: Tok[][] = [[]];
    let depth = 0;
    while (this.cur) {
      const tok = this.adv();
      if (tok.t === "op" && tok.v === "(") { depth++; slices[slices.length - 1].push(tok); }
      else if (tok.t === "op" && tok.v === ")") {
        if (depth === 0) break;
        depth--; slices[slices.length - 1].push(tok);
      } else if (tok.t === "op" && tok.v === "," && depth === 0) {
        slices.push([]);
      } else {
        slices[slices.length - 1].push(tok);
      }
    }
    const evalSlice = (sl: Tok[] | undefined, xVal?: number): number => {
      if (!sl) throw new Error("Syntax ERROR");
      const ctx: EvalContext = {
        ...this.ctx,
        variables: xVal !== undefined ? { ...this.ctx.variables, x: new Complex(xVal) } : this.ctx.variables
      };
      const v = new Parser(sl, ctx).parseExpr();
      if (!v.isReal || !Number.isFinite(v.re)) throw new Error("Math ERROR");
      return v.re;
    };

    if (name === "intg") {
      const a = evalSlice(slices[1]), b = evalSlice(slices[2]);
      const f = (x: number) => evalSlice(slices[0], x);
      const simp = (x0: number, x1: number, f0: number, fm: number, f1: number) =>
        ((x1 - x0) * (f0 + 4 * fm + f1)) / 6;
      const adapt = (x0: number, x1: number, f0: number, fm: number, f1: number, whole: number, tol: number, d: number): number => {
        const xm = 0.5 * (x0 + x1), xl = 0.5 * (x0 + xm), xr = 0.5 * (xm + x1);
        const fl = f(xl), fr = f(xr);
        const left = simp(x0, xm, f0, fl, fm), right = simp(xm, x1, fm, fr, f1);
        const delta = left + right - whole;
        if (d <= 0 || Math.abs(delta) <= 15 * tol) return left + right + delta / 15;
        return adapt(x0, xm, f0, fl, fm, left, tol / 2, d - 1) + adapt(xm, x1, fm, fr, f1, right, tol / 2, d - 1);
      };
      const fa = f(a), fb = f(b), fm = f(0.5 * (a + b));
      return new Complex(cleanZero(adapt(a, b, fa, fm, fb, simp(a, b, fa, fm, fb), 1e-9, 14)));
    }
    if (name === "deriv") {
      const x0 = evalSlice(slices[1]);
      const h = Math.max(1e-5, Math.abs(x0) * 1e-5);
      const f = (x: number) => evalSlice(slices[0], x);
      return new Complex(cleanZero((-f(x0 + 2 * h) + 8 * f(x0 + h) - 8 * f(x0 - h) + f(x0 - 2 * h)) / (12 * h)));
    }
    const a = Math.round(evalSlice(slices[1])), b = Math.round(evalSlice(slices[2]));
    if (a > b || b - a > 100000) throw new Error("Math ERROR");
    let acc = name === "sum" ? 0 : 1;
    for (let k = a; k <= b; k++) {
      const term = evalSlice(slices[0], k);
      if (name === "sum") acc += term; else acc *= term;
    }
    return new Complex(cleanZero(acc));
  }
}

export function evaluateExpr(input: string, ctx: EvalContext = { angleUnit: "D", complexMode: false, variables: {} }): Complex {
  const trimmed = input.trim();
  if (!trimmed) throw new Error("Syntax ERROR");
  const toks = tokenize(trimmed);
  const p = new Parser(toks, ctx);
  const res = p.parseExpr();
  if (!p.isEnd) throw new Error("Syntax ERROR");
  if (!Number.isFinite(res.re) || !Number.isFinite(res.im)) throw new Error("Math ERROR");
  if (!ctx.complexMode && !res.isReal) throw new Error("Math ERROR: Non-real");
  return res;
}

export function evaluateReal(input: string, ctx: EvalContext = { angleUnit: "D", complexMode: false, variables: {} }): number {
  const v = evaluateExpr(input, ctx);
  if (!v.isReal) throw new Error("Math ERROR");
  return v.re;
}
