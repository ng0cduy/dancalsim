import {
  AngleUnit, Complex, DisplayFormat, EvalContext,
  approxRational, cleanZero, evaluateReal, formatNumber, fromRad
} from "./mathCore.ts";

// 1. SHIFT + SOLVE (Newton-Raphson + Bisection fallback)
export function numericalSolve(
  equation: string,
  initialGuess = 0,
  angleUnit: AngleUnit = "D",
  variables: Record<string, Complex> = {}
): { x: number; residual: number } {
  const trimmed = equation.trim();
  if (!trimmed) throw new Error("Syntax ERROR");
  const eqIdx = trimmed.indexOf("=");
  const exprStr = eqIdx >= 0
    ? `(${trimmed.slice(0, eqIdx)}) - (${trimmed.slice(eqIdx + 1)})`
    : trimmed;

  const evalAt = (x: number): number | null => {
    try {
      const v = evaluateReal(exprStr, { angleUnit, complexMode: false, variables: { ...variables, x: new Complex(x) } });
      return Number.isFinite(v) ? v : null;
    } catch { return null; }
  };
  const derivAt = (x: number): number | null => {
    const h = Math.max(1e-6, Math.abs(x) * 1e-6);
    const fp = evalAt(x + h), fm = evalAt(x - h);
    return fp !== null && fm !== null ? (fp - fm) / (2 * h) : null;
  };

  const newton = (start: number) => {
    let x = start;
    for (let i = 0; i < 80; i++) {
      const fx = evalAt(x);
      if (fx === null) return null;
      if (Math.abs(fx) < 1e-11) return { x: cleanZero(x), residual: cleanZero(fx) };
      const dfx = derivAt(x);
      if (dfx === null || Math.abs(dfx) < 1e-14) return null;
      let step = fx / dfx;
      const maxStep = Math.max(10, Math.abs(x) * 2);
      if (Math.abs(step) > maxStep) step = Math.sign(step) * maxStep;
      let nextX = x - step, scale = 1;
      while (scale > 1e-4) {
        const nf = evalAt(nextX);
        if (nf !== null && (Math.abs(nf) < Math.abs(fx) || Math.abs(step * scale) < 1e-12)) break;
        scale *= 0.5;
        nextX = x - step * scale;
      }
      if (Math.abs(nextX - x) < 1e-12) {
        const ff = evalAt(nextX);
        return ff !== null && Math.abs(ff) < 1e-7 ? { x: cleanZero(nextX), residual: cleanZero(ff) } : null;
      }
      x = nextX;
    }
    const ff = evalAt(x);
    return ff !== null && Math.abs(ff) < 1e-7 ? { x: cleanZero(x), residual: cleanZero(ff) } : null;
  };

  for (const seed of [initialGuess, initialGuess + 0.13, initialGuess - 0.17, initialGuess + 1.1, initialGuess - 1.3, 0.5, -0.5]) {
    const sol = newton(seed);
    if (sol) return sol;
  }

  for (const rad of [1, 5, 25, 100, 500]) {
    const lo = initialGuess - rad, hi = initialGuess + rad, steps = 120, dx = (hi - lo) / steps;
    let px = lo, py = evalAt(px);
    for (let i = 1; i <= steps; i++) {
      const x = lo + i * dx, y = evalAt(x);
      if (py !== null && y !== null && py * y <= 0) {
        let a = px, b = x, fa = py;
        for (let k = 0; k < 60; k++) {
          const m = 0.5 * (a + b), fm = evalAt(m);
          if (fm === null) break;
          if (Math.abs(fm) < 1e-11 || Math.abs(b - a) < 1e-11) return { x: cleanZero(m), residual: cleanZero(fm) };
          if (fa * fm <= 0) b = m; else { a = m; fa = fm; }
        }
      }
      px = x; py = y;
    }
  }
  throw new Error("Can't Solve");
}

// 2. Linear Systems (2..4) & Polynomials (2..4)
export function solveLinearSystem(a: number[][], b: number[]): { kind: "unique"; values: number[] } | { kind: "none" } | { kind: "infinite" } {
  const n = a.length;
  const aug = a.map((row, i) => [...row, b[i]]);
  const eps = 1e-12;
  let pr = 0;
  for (let col = 0; col < n; col++) {
    let mr = pr, mv = Math.abs(aug[pr][col]);
    for (let r = pr + 1; r < n; r++) if (Math.abs(aug[r][col]) > mv) { mv = Math.abs(aug[r][col]); mr = r; }
    if (mv < eps) continue;
    [aug[pr], aug[mr]] = [aug[mr], aug[pr]];
    const piv = aug[pr][col];
    for (let c = col; c <= n; c++) aug[pr][c] /= piv;
    for (let r = 0; r < n; r++) if (r !== pr && Math.abs(aug[r][col]) > eps) {
      const f = aug[r][col];
      for (let c = col; c <= n; c++) aug[r][c] -= f * aug[pr][c];
    }
    pr++;
  }
  if (pr < n) {
    for (let r = pr; r < n; r++) {
      if (aug[r].slice(0, n).every(v => Math.abs(v) < eps) && Math.abs(aug[r][n]) >= eps) return { kind: "none" };
    }
    return { kind: "infinite" };
  }
  return { kind: "unique", values: aug.map(row => cleanZero(row[n])) };
}

export function solvePolynomial(raw: number[]): { roots: Complex[]; vertex?: { x: number; y: number; isMin: boolean } } {
  const c = [...raw];
  while (c.length > 1 && Math.abs(c[0]) < 1e-14) c.shift();
  const deg = c.length - 1;
  if (deg < 1) throw new Error("Math ERROR");
  if (deg === 1) return { roots: [new Complex(-c[1] / c[0])] };
  if (deg === 2) {
    const [a, b, k] = c;
    const d = b * b - 4 * a * k;
    const roots = d >= 0
      ? [new Complex((-b + Math.sqrt(d)) / (2 * a)), new Complex((-b - Math.sqrt(d)) / (2 * a))]
      : [new Complex(-b / (2 * a), Math.sqrt(-d) / (2 * a)), new Complex(-b / (2 * a), -Math.sqrt(-d) / (2 * a))];
    const vx = -b / (2 * a);
    return { roots, vertex: { x: vx, y: a * vx * vx + b * vx + k, isMin: a > 0 } };
  }
  const monic = c.map(v => v / c[0]);
  const evalP = (z: Complex) => monic.slice(1).reduce((acc, k) => acc.mul(z).add(new Complex(k)), new Complex(monic[0]));
  const radius = 1 + Math.max(...monic.slice(1).map(Math.abs));
  const roots = Array.from({ length: deg }, (_, k) => {
    const ang = (2 * Math.PI * k) / deg + 0.37;
    return new Complex(radius * Math.cos(ang), radius * Math.sin(ang));
  });
  for (let it = 0; it < 250; it++) {
    let md = 0;
    for (let i = 0; i < deg; i++) {
      let den = Complex.one;
      for (let j = 0; j < deg; j++) if (j !== i) den = den.mul(roots[i].sub(roots[j]));
      const step = evalP(roots[i]).div(den);
      roots[i] = roots[i].sub(step);
      md = Math.max(md, step.mag);
    }
    if (md < 1e-13) break;
  }
  const cleaned = roots.map(r => Math.abs(r.im) < 1e-9 ? new Complex(r.re, 0) : r)
    .sort((a, b) => (a.isReal !== b.isReal ? (a.isReal ? -1 : 1) : Math.abs(a.re - b.re) > 1e-7 ? b.re - a.re : b.im - a.im));
  return { roots: cleaned };
}

// 3. Matrix (up to 4x4, +, -, *, det, inv, trans, rref, rank)
export const MatrixCalc = {
  add: (a: number[][], b: number[][]) => a.map((r, i) => r.map((v, j) => cleanZero(v + b[i][j]))),
  sub: (a: number[][], b: number[][]) => a.map((r, i) => r.map((v, j) => cleanZero(v - b[i][j]))),
  mul: (a: number[][], b: number[][]) => a.map((_, i) => b[0].map((__, j) => cleanZero(a[i].reduce((s, v, k) => s + v * b[k][j], 0)))),
  trans: (a: number[][]) => a[0].map((_, j) => a.map(r => r[j])),
  det: (mat: number[][]): number => {
    const n = mat.length, m = mat.map(r => [...r]);
    let d = 1;
    for (let i = 0; i < n; i++) {
      let piv = i;
      for (let r = i + 1; r < n; r++) if (Math.abs(m[r][i]) > Math.abs(m[piv][i])) piv = r;
      if (Math.abs(m[piv][i]) < 1e-12) return 0;
      if (piv !== i) { [m[i], m[piv]] = [m[piv], m[i]]; d = -d; }
      d *= m[i][i];
      for (let r = i + 1; r < n; r++) {
        const f = m[r][i] / m[i][i];
        for (let c = i; c < n; c++) m[r][c] -= f * m[i][c];
      }
    }
    return cleanZero(d);
  },
  inv: (mat: number[][]): number[][] => {
    const n = mat.length;
    const aug = mat.map((r, i) => [...r, ...Array.from({ length: n }, (_, j) => (i === j ? 1 : 0))]);
    for (let col = 0; col < n; col++) {
      let piv = col;
      for (let r = col + 1; r < n; r++) if (Math.abs(aug[r][col]) > Math.abs(aug[piv][col])) piv = r;
      if (Math.abs(aug[piv][col]) < 1e-12) throw new Error("Math ERROR: det = 0");
      [aug[col], aug[piv]] = [aug[piv], aug[col]];
      const div = aug[col][col];
      for (let c = 0; c < 2 * n; c++) aug[col][c] /= div;
      for (let r = 0; r < n; r++) if (r !== col) {
        const f = aug[r][col];
        for (let c = 0; c < 2 * n; c++) aug[r][c] -= f * aug[col][c];
      }
    }
    return aug.map(r => r.slice(n).map(cleanZero));
  },
  rref: (mat: number[][]): { matrix: number[][]; rank: number } => {
    const rows = mat.length, cols = mat[0].length, m = mat.map(r => [...r]);
    let lead = 0, rank = 0;
    for (let r = 0; r < rows && lead < cols; r++) {
      let i = r;
      while (Math.abs(m[i][lead]) < 1e-11) {
        i++;
        if (i === rows) { i = r; lead++; if (lead === cols) return { matrix: m.map(row => row.map(cleanZero)), rank }; }
      }
      [m[i], m[r]] = [m[r], m[i]];
      const lv = m[r][lead];
      for (let c = 0; c < cols; c++) m[r][c] /= lv;
      for (let k = 0; k < rows; k++) if (k !== r && Math.abs(m[k][lead]) > 1e-11) {
        const f = m[k][lead];
        for (let c = 0; c < cols; c++) m[k][c] -= f * m[r][c];
      }
      rank++; lead++;
    }
    return { matrix: m.map(row => row.map(cleanZero)), rank };
  }
};

// 4. Vector (2D / 3D)
export const VectorCalc = {
  add: (a: number[], b: number[]) => a.map((v, i) => cleanZero(v + (b[i] ?? 0))),
  sub: (a: number[], b: number[]) => a.map((v, i) => cleanZero(v - (b[i] ?? 0))),
  dot: (a: number[], b: number[]) => cleanZero(a.reduce((s, v, i) => s + v * (b[i] ?? 0), 0)),
  cross: (a: number[], b: number[]) => [
    cleanZero((a[1] ?? 0) * (b[2] ?? 0) - (a[2] ?? 0) * (b[1] ?? 0)),
    cleanZero((a[2] ?? 0) * (b[0] ?? 0) - (a[0] ?? 0) * (b[2] ?? 0)),
    cleanZero((a[0] ?? 0) * (b[1] ?? 0) - (a[1] ?? 0) * (b[0] ?? 0))
  ],
  mag: (a: number[]) => Math.hypot(...a),
  angle: (a: number[], b: number[], u: AngleUnit) => {
    const m = Math.hypot(...a) * Math.hypot(...b);
    if (m < 1e-14) throw new Error("Math ERROR");
    return fromRad(Math.acos(Math.max(-1, Math.min(1, VectorCalc.dot(a, b) / m))), u);
  }
};

// 5. Inequality Solver (deg 2 & 3)
export function solveInequality(coeffs: number[], sign: ">" | "<" | "≥" | "≤", fmt: DisplayFormat = "Standard"): string {
  const { roots } = solvePolynomial(coeffs);
  const reals = roots.filter(r => r.isReal).map(r => cleanZero(r.re)).sort((a, b) => a - b);
  const uniq: number[] = [];
  for (const r of reals) if (!uniq.length || Math.abs(r - uniq[uniq.length - 1]) > 1e-7) uniq.push(r);
  const evalP = (x: number) => coeffs.reduce((acc, k) => acc * x + k, 0);
  const ok = (v: number) => sign === ">" ? v > 1e-11 : sign === "<" ? v < -1e-11 : sign === "≥" ? v >= -1e-11 : v <= 1e-11;
  const inc = sign === "≥" || sign === "≤", sym = inc ? "≤" : "<";
  if (!uniq.length) return ok(evalP(0)) ? "All Real Numbers" : "No Solution";

  let ivs: { lo: number | null; hi: number | null }[] = [];
  for (let i = 0; i <= uniq.length; i++) {
    const lo = i === 0 ? null : uniq[i - 1], hi = i === uniq.length ? null : uniq[i];
    const tx = lo !== null && hi !== null ? 0.5 * (lo + hi) : hi !== null ? hi - 1 : (lo as number) + 1;
    if (ok(evalP(tx))) ivs.push({ lo, hi });
  }
  if (inc && ivs.length >= 2) {
    const m = [ivs[0]];
    for (const it of ivs.slice(1)) {
      const prev = m[m.length - 1];
      if (prev.hi !== null && it.lo !== null && Math.abs(prev.hi - it.lo) < 1e-7) prev.hi = it.hi;
      else m.push(it);
    }
    ivs = m;
  }
  if (ivs.length === 1 && ivs[0].lo === null && ivs[0].hi === null) return "All Real Numbers";
  const parts = ivs.map(({ lo, hi }) =>
    lo === null ? `x ${sym} ${formatNumber(hi!, fmt)}` :
    hi === null ? `${formatNumber(lo, fmt)} ${sym} x` :
    `${formatNumber(lo, fmt)} ${sym} x ${sym} ${formatNumber(hi, fmt)}`
  );
  if (inc) {
    for (const r of uniq) {
      const covered = ivs.some(iv => (iv.lo === null || r >= iv.lo - 1e-7) && (iv.hi === null || r <= iv.hi + 1e-7));
      if (!covered) parts.push(`x = ${formatNumber(r, fmt)}`);
    }
  }
  return parts.length ? parts.join(",  ") : "No Solution";
}

// 6. Limit Solver (Vinacal Lim)
export function evaluateLimit(expr: string, target: number, dir: "both" | "right" | "left" | "+inf" | "-inf", fmt: DisplayFormat = "Standard"): string {
  const f = (x: number): number | null => {
    try {
      const v = evaluateReal(expr, { angleUnit: "R", complexMode: false, variables: { x: new Complex(x) } });
      return Number.isFinite(v) ? v : null;
    } catch { return null; }
  };
  const oneSide = (sgn: number): string | null => {
    const vals = [1e-3, 1e-4, 1e-5, 1e-6, 1e-7, 1e-8].map(h => f(target + sgn * h)).filter((v): v is number => v !== null);
    if (vals.length < 3) return null;
    const last = vals[vals.length - 1], prev = vals[vals.length - 2];
    if (Math.abs(last) > 1e7 && Math.abs(last) > Math.abs(prev) * 2.5) return last > 0 ? "+∞" : "−∞";
    if (Math.abs(last - prev) < 1e-4 * Math.max(1, Math.abs(last))) return formatNumber(last, fmt);
    return null;
  };
  const atInf = (sgn: number): string => {
    const vals = [1e3, 1e4, 1e5, 1e6, 1e7].map(x => f(x * sgn)).filter((v): v is number => v !== null);
    if (vals.length < 3) return "Does Not Exist";
    const last = vals[vals.length - 1], prev = vals[vals.length - 2];
    if (Math.abs(last) > 1e7 && Math.abs(last) > Math.abs(prev) * 2) return last > 0 ? "+∞" : "−∞";
    if (Math.abs(last - prev) < 1e-4 * Math.max(1, Math.abs(last))) return formatNumber((10 * last - prev) / 9, fmt);
    return "Does Not Exist";
  };
  if (dir === "+inf") return atInf(1);
  if (dir === "-inf") return atInf(-1);
  if (dir === "right") return oneSide(1) ?? "Does Not Exist";
  if (dir === "left") return oneSide(-1) ?? "Does Not Exist";
  const r = oneSide(1), l = oneSide(-1);
  if (!r || !l) return "Does Not Exist";
  return r === l ? r : `DNE (L=${l}, R=${r})`;
}

// 7. Statistics & Distributions
function erfApprox(x: number): number {
  const s = x < 0 ? -1 : 1;
  const ax = Math.abs(x);
  const t = 1 / (1 + 0.3275911 * ax);
  const y = 1 - (((((1.061405429 * t - 1.453152027) * t) + 1.421413741) * t - 0.284496736) * t + 0.254829592) * t * Math.exp(-ax * ax);
  return s * y;
}

function logFact(n: number): number {
  let s = 0;
  for (let i = 2; i <= n; i++) s += Math.log(i);
  return s;
}

export const DistributionCalc = {
  normalPD: (x: number, mu: number, sd: number) => {
    if (sd <= 0) throw new Error("Math ERROR");
    const z = (x - mu) / sd;
    return Math.exp(-0.5 * z * z) / (sd * Math.sqrt(2 * Math.PI));
  },
  normalCD: (lo: number, hi: number, mu: number, sd: number) => {
    if (sd <= 0) throw new Error("Math ERROR");
    const cdf = (v: number) => 0.5 * (1 + erfApprox((v - mu) / (sd * Math.SQRT2)));
    return Math.max(0, cdf(hi) - cdf(lo));
  },
  invNorm: (p: number, mu: number, sd: number) => {
    if (p <= 0 || p >= 1 || sd <= 0) throw new Error("Math ERROR");
    const a = [-39.69683028665376, 220.9460984245205, -275.9285104469687, 138.357751867269, -30.66479806614716, 2.506628277459239];
    const b = [-54.47609879822406, 161.5858368580409, -155.6989798598866, 66.80131188771972, -13.28068155288572];
    const c = [-0.007784894002430293, -0.3223964580411365, -2.400758277161838, -2.549732539343734, 4.374664141464968, 2.938163982698783];
    const d = [0.007784695709041462, 0.3224671290700398, 2.445134137142996, 3.754408661907416];
    let z = 0;
    if (p < 0.02425) {
      const q = Math.sqrt(-2 * Math.log(p));
      z = (((((c[0]*q+c[1])*q+c[2])*q+c[3])*q+c[4])*q+c[5]) / ((((d[0]*q+d[1])*q+d[2])*q+d[3])*q+1);
    } else if (p <= 1 - 0.02425) {
      const q = p - 0.5, r = q * q;
      z = (((((a[0]*r+a[1])*r+a[2])*r+a[3])*r+a[4])*r+a[5])*q / (((((b[0]*r+b[1])*r+b[2])*r+b[3])*r+b[4])*r+1);
    } else {
      const q = Math.sqrt(-2 * Math.log(1 - p));
      z = -(((((c[0]*q+c[1])*q+c[2])*q+c[3])*q+c[4])*q+c[5]) / ((((d[0]*q+d[1])*q+d[2])*q+d[3])*q+1);
    }
    return mu + z * sd;
  },
  binomPD: (k: number, n: number, p: number) => {
    if (n < 0 || k < 0 || k > n || p < 0 || p > 1) throw new Error("Math ERROR");
    if (p === 0) return k === 0 ? 1 : 0;
    if (p === 1) return k === n ? 1 : 0;
    return Math.exp(logFact(n) - logFact(k) - logFact(n - k) + k * Math.log(p) + (n - k) * Math.log(1 - p));
  },
  binomCD: (k: number, n: number, p: number) => {
    let s = 0; for (let i = 0; i <= k; i++) s += DistributionCalc.binomPD(i, n, p); return Math.min(1, s);
  },
  poissonPD: (k: number, lam: number) => {
    if (k < 0 || lam <= 0) throw new Error("Math ERROR");
    return Math.exp(k * Math.log(lam) - lam - logFact(k));
  },
  poissonCD: (k: number, lam: number) => {
    let s = 0; for (let i = 0; i <= k; i++) s += DistributionCalc.poissonPD(i, lam); return Math.min(1, s);
  }
};

export function oneVarStats(xs: number[]) {
  if (!xs.length) throw new Error("Math ERROR");
  const n = xs.length, sumX = xs.reduce((a, b) => a + b, 0), sumX2 = xs.reduce((a, b) => a + b * b, 0);
  const mean = sumX / n, sq = xs.reduce((a, b) => a + (b - mean) ** 2, 0);
  return { n, sumX, sumX2, mean, popStd: Math.sqrt(sq / n), sampStd: n > 1 ? Math.sqrt(sq / (n - 1)) : 0 };
}

export function linearReg(xs: number[], ys: number[]) {
  if (xs.length !== ys.length || xs.length < 2) throw new Error("Math ERROR");
  const n = xs.length, sx = xs.reduce((a, b) => a + b, 0), sy = ys.reduce((a, b) => a + b, 0);
  const sxx = xs.reduce((a, b) => a + b * b, 0), syy = ys.reduce((a, b) => a + b * b, 0);
  const sxy = xs.reduce((a, x, i) => a + x * ys[i], 0);
  const dx = n * sxx - sx * sx;
  if (Math.abs(dx) < 1e-14) throw new Error("Math ERROR");
  const b = (n * sxy - sx * sy) / dx, a = (sy - b * sx) / n;
  const dy = n * syy - sy * sy;
  const r = dy > 1e-14 ? (n * sxy - sx * sy) / Math.sqrt(dx * dy) : 0;
  return { a: cleanZero(a), b: cleanZero(b), r: cleanZero(r), r2: cleanZero(r * r) };
}

// 8. Number Theory (FACT, ÷R, Recurring Decimal)
const SUP: Record<string, string> = { "0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴", "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹" };
export function primeFactorize(raw: number): string {
  const n0 = Math.trunc(raw);
  if (Math.abs(n0) <= 1) return String(n0);
  let n = Math.abs(n0), d = 2;
  const out: [number, number][] = [];
  while (d * d <= n) {
    let c = 0; while (n % d === 0) { n /= d; c++; }
    if (c) out.push([d, c]);
    d += d === 2 ? 1 : 2;
  }
  if (n > 1) out.push([n, 1]);
  const s = out.map(([b, e]) => e === 1 ? `${b}` : `${b}${String(e).split("").map(ch => SUP[ch] ?? ch).join("")}`).join("×");
  return n0 < 0 ? `-${s}` : s;
}

export function recurringDecimal(val: number): string | null {
  const r = approxRational(val, 1000, 1e-10);
  if (!r || r.den <= 1) return null;
  const sign = r.num < 0 ? "-" : "";
  const a = Math.abs(r.num), b = r.den;
  const whole = Math.floor(a / b);
  let rem = a % b;
  const seen = new Map<number, number>();
  const digs: string[] = [];
  while (rem !== 0 && digs.length < 24) {
    if (seen.has(rem)) {
      const idx = seen.get(rem)!;
      return `${sign}${whole}.${digs.slice(0, idx).join("")}(${digs.slice(idx).join("")})`;
    }
    seen.set(rem, digs.length);
    rem *= 10;
    digs.push(String(Math.floor(rem / b)));
    rem %= b;
  }
  return `${sign}${whole}.${digs.join("")}`;
}

// 9. Spreadsheet & TVM & Constants/Conversions
export function evaluateSpreadsheet(grid: string[][]): (number | null)[][] {
  const rows = grid.length, cols = grid[0]?.length ?? 0;
  const cache: (number | null)[][] = Array.from({ length: rows }, () => Array(cols).fill(null));
  const done: boolean[][] = Array.from({ length: rows }, () => Array(cols).fill(false));
  const visiting = new Set<string>();

  const parseRef = (ref: string): [number, number] | null => {
    const m = /^([A-C])([1-8])$/i.exec(ref.trim());
    if (!m) return null;
    const c = m[1].toUpperCase().charCodeAt(0) - 65, r = Number(m[2]) - 1;
    return r >= 0 && r < rows && c >= 0 && c < cols ? [r, c] : null;
  };

  const evalCell = (r: number, c: number): number | null => {
    if (done[r][c]) return cache[r][c];
    const k = `${r}_${c}`;
    if (visiting.has(k)) return null;
    visiting.add(k);
    try {
      const raw = grid[r][c].trim();
      if (!raw) return null;
      if (!raw.startsWith("=")) {
        try { cache[r][c] = evaluateReal(raw); } catch { cache[r][c] = null; }
        return cache[r][c];
      }
      let f = raw.slice(1).trim().toUpperCase();
      f = f.replace(/(SUM|MEAN)\(([A-C][1-8]):([A-C][1-8])\)/g, (_, fn, p1s, p2s) => {
        const p1 = parseRef(p1s), p2 = parseRef(p2s);
        if (!p1 || !p2) return "0";
        const vals: number[] = [];
        for (let rr = Math.min(p1[0], p2[0]); rr <= Math.max(p1[0], p2[0]); rr++)
          for (let cc = Math.min(p1[1], p2[1]); cc <= Math.max(p1[1], p2[1]); cc++) {
            const v = evalCell(rr, cc); if (v !== null) vals.push(v);
          }
        const sum = vals.reduce((a, b) => a + b, 0);
        return `(${fn === "SUM" ? sum : vals.length ? sum / vals.length : 0})`;
      });
      f = f.replace(/\b([A-C][1-8])\b/g, (tok) => {
        const ref = parseRef(tok);
        const v = ref ? evalCell(ref[0], ref[1]) : null;
        return `(${v ?? 0})`;
      });
      try { cache[r][c] = evaluateReal(f); } catch { cache[r][c] = null; }
      return cache[r][c];
    } finally {
      visiting.delete(k);
      done[r][c] = true;
    }
  };
  for (let r = 0; r < rows; r++) for (let c = 0; c < cols; c++) evalCell(r, c);
  return cache;
}

export function solveTVM(target: "N" | "I%" | "PV" | "PMT" | "FV", n: number, iPct: number, pv: number, pmt: number, fv: number, py = 12): number {
  const r = (iPct / 100) / py;
  if (target === "FV") return Math.abs(r) < 1e-12 ? cleanZero(-(pv + pmt * n)) : cleanZero(-(pv * (1 + r) ** n + pmt * (((1 + r) ** n - 1) / r)));
  if (target === "PV") return Math.abs(r) < 1e-12 ? cleanZero(-(fv + pmt * n)) : cleanZero(-(fv + pmt * (((1 + r) ** n - 1) / r)) / (1 + r) ** n);
  if (target === "PMT") return Math.abs(r) < 1e-12 ? cleanZero(-(pv + fv) / n) : cleanZero(-(pv * (1 + r) ** n + fv) * r / ((1 + r) ** n - 1));
  if (target === "N") {
    if (Math.abs(r) < 1e-12) return cleanZero(-(pv + fv) / pmt);
    return cleanZero(Math.log((pmt - fv * r) / (pmt + pv * r)) / Math.log(1 + r));
  }
  const f = (rate: number) => Math.abs(rate) < 1e-11 ? pv + pmt * n + fv : pv * (1 + rate) ** n + pmt * (((1 + rate) ** n - 1) / rate) + fv;
  let rate = 0.005;
  for (let k = 0; k < 80; k++) {
    const y = f(rate);
    if (Math.abs(y) < 1e-9) return cleanZero(rate * py * 100);
    const dy = (f(rate + 1e-6) - f(rate - 1e-6)) / 2e-6;
    if (Math.abs(dy) < 1e-14) break;
    rate -= y / dy;
  }
  return cleanZero(rate * py * 100);
}

export const CONSTANTS = [
  { code: "01", sym: "mₚ", name: "Proton mass", val: "1.67262192369E-27", unit: "kg" },
  { code: "03", sym: "mₑ", name: "Electron mass", val: "9.1093837015E-31", unit: "kg" },
  { code: "06", sym: "h", name: "Planck constant", val: "6.62607015E-34", unit: "J·s" },
  { code: "23", sym: "e", name: "Elementary charge", val: "1.602176634E-19", unit: "C" },
  { code: "24", sym: "Nₐ", name: "Avogadro constant", val: "6.02214076E23", unit: "mol⁻¹" },
  { code: "25", sym: "k", name: "Boltzmann constant", val: "1.380649E-23", unit: "J/K" },
  { code: "27", sym: "R", name: "Molar gas constant", val: "8.314462618", unit: "J/(mol·K)" },
  { code: "28", sym: "c₀", name: "Speed of light", val: "299792458", unit: "m/s" },
  { code: "35", sym: "g", name: "Standard gravity", val: "9.80665", unit: "m/s²" },
  { code: "39", sym: "G", name: "Gravitational const", val: "6.67430E-11", unit: "m³/kg·s²" },
  { code: "40", sym: "atm", name: "Standard atmosphere", val: "101325", unit: "Pa" }
];

export const CONVERSIONS: { code: string; label: string; fn: (v: number) => number }[] = [
  { code: "01", label: "in → cm", fn: v => v * 2.54 },
  { code: "02", label: "cm → in", fn: v => v / 2.54 },
  { code: "03", label: "ft → m", fn: v => v * 0.3048 },
  { code: "04", label: "m → ft", fn: v => v / 0.3048 },
  { code: "19", label: "km/h → m/s", fn: v => v / 3.6 },
  { code: "20", label: "m/s → km/h", fn: v => v * 3.6 },
  { code: "23", label: "lb → kg", fn: v => v * 0.45359237 },
  { code: "24", label: "kg → lb", fn: v => v / 0.45359237 },
  { code: "25", label: "atm → Pa", fn: v => v * 101325 },
  { code: "26", label: "Pa → atm", fn: v => v / 101325 },
  { code: "37", label: "°F → °C", fn: v => ((v - 32) * 5) / 9 },
  { code: "38", label: "°C → °F", fn: v => (v * 9) / 5 + 32 },
  { code: "39", label: "J → cal", fn: v => v / 4.184 },
  { code: "40", label: "cal → J", fn: v => v * 4.184 }
];
