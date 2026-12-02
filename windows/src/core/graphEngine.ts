import { AngleUnit, Complex, cleanZero, evaluateReal, formatDecimal, toRad } from "./mathCore.ts";

export interface GPoint { x: number; y: number; }
export interface FeaturePt { kind: "Zero" | "Intersect"; x: number; y: number; label: string; }

export function evalAtX(expr: string, x: number, u: AngleUnit = "R"): number | null {
  if (!expr.trim()) return null;
  try {
    const y = evaluateReal(expr, { angleUnit: u, complexMode: false, variables: { x: new Complex(x) } });
    return Number.isFinite(y) ? cleanZero(y) : null;
  } catch { return null; }
}

export function sampleFunction(expr: string, xMin: number, xMax: number, yMin: number, yMax: number, samples = 360, u: AngleUnit = "R"): GPoint[][] {
  if (!expr.trim() || xMax <= xMin) return [];
  const ySpan = Math.max(1e-6, yMax - yMin);
  const jump = ySpan * 1.4, clamp = ySpan * 6 + Math.max(Math.abs(yMin), Math.abs(yMax));
  const segs: GPoint[][] = [];
  let cur: GPoint[] = [];
  const dx = (xMax - xMin) / samples;
  for (let i = 0; i <= samples; i++) {
    const x = xMin + i * dx, y = evalAtX(expr, x, u);
    if (y !== null && Math.abs(y) < clamp) {
      if (cur.length && Math.abs(y - cur[cur.length - 1].y) > jump) {
        if (cur.length >= 2) segs.push(cur);
        cur = [{ x, y }];
      } else cur.push({ x, y });
    } else {
      if (cur.length >= 2) segs.push(cur);
      cur = [];
    }
  }
  if (cur.length >= 2) segs.push(cur);
  return segs;
}

export function sampleParametric(xExpr: string, yExpr: string, tMin: number, tMax: number, samples = 300, u: AngleUnit = "R"): GPoint[][] {
  if (!xExpr.trim() || !yExpr.trim() || tMax <= tMin) return [];
  const segs: GPoint[][] = [];
  let cur: GPoint[] = [];
  const dt = (tMax - tMin) / samples;
  for (let i = 0; i <= samples; i++) {
    const t = tMin + i * dt;
    try {
      const ctx = { angleUnit: u, complexMode: false, variables: { t: new Complex(t), x: new Complex(t) } };
      const px = evaluateReal(xExpr, ctx), py = evaluateReal(yExpr, ctx);
      if (Number.isFinite(px) && Number.isFinite(py)) cur.push({ x: px, y: py });
      else { if (cur.length >= 2) segs.push(cur); cur = []; }
    } catch { if (cur.length >= 2) segs.push(cur); cur = []; }
  }
  if (cur.length >= 2) segs.push(cur);
  return segs;
}

export function samplePolar(rExpr: string, tMin: number, tMax: number, samples = 360, u: AngleUnit = "R"): GPoint[][] {
  if (!rExpr.trim() || tMax <= tMin) return [];
  const segs: GPoint[][] = [];
  let cur: GPoint[] = [];
  const dt = (tMax - tMin) / samples;
  for (let i = 0; i <= samples; i++) {
    const th = tMin + i * dt;
    try {
      const r = evaluateReal(rExpr, { angleUnit: u, complexMode: false, variables: { t: new Complex(th), x: new Complex(th) } });
      if (Number.isFinite(r)) {
        const rad = toRad(th, u);
        cur.push({ x: r * Math.cos(rad), y: r * Math.sin(rad) });
      } else { if (cur.length >= 2) segs.push(cur); cur = []; }
    } catch { if (cur.length >= 2) segs.push(cur); cur = []; }
  }
  if (cur.length >= 2) segs.push(cur);
  return segs;
}

export function tangentAt(expr: string, x0: number, u: AngleUnit = "R"): { y0: number; slope: number } | null {
  const y0 = evalAtX(expr, x0, u);
  const yp = evalAtX(expr, x0 + 1e-5, u), ym = evalAtX(expr, x0 - 1e-5, u);
  if (y0 === null || yp === null || ym === null) return null;
  return { y0, slope: cleanZero((yp - ym) / 2e-5) };
}

function bisect(a: number, b: number, fa: number, f: (x: number) => number | null): number | null {
  let lo = a, hi = b, flo = fa;
  for (let i = 0; i < 40; i++) {
    const m = 0.5 * (lo + hi), fm = f(m);
    if (fm === null) return null;
    if (Math.abs(fm) < 1e-11 || Math.abs(hi - lo) < 1e-10) return cleanZero(m);
    if (flo * fm <= 0) hi = m; else { lo = m; flo = fm; }
  }
  return cleanZero(0.5 * (lo + hi));
}

export function findZeros(expr: string, xMin: number, xMax: number, u: AngleUnit = "R"): FeaturePt[] {
  const out: FeaturePt[] = [], steps = 180, dx = (xMax - xMin) / steps;
  const f = (x: number) => evalAtX(expr, x, u);
  let px = xMin, py = f(px);
  for (let i = 1; i <= steps; i++) {
    const x = xMin + i * dx, y = f(x);
    if (y !== null && Math.abs(y) < 1e-9) {
      const rx = cleanZero(x);
      if (!out.some(p => Math.abs(p.x - rx) < 1e-4))
        out.push({ kind: "Zero", x: rx, y: 0, label: `(${formatDecimal(rx, 5)}, 0)` });
    } else if (py !== null && y !== null && py * y < 0 && Math.abs(y - py) < 50) {
      const rx = bisect(px, x, py, f);
      if (rx !== null && !out.some(p => Math.abs(p.x - rx) < 1e-4))
        out.push({ kind: "Zero", x: rx, y: 0, label: `(${formatDecimal(rx, 5)}, 0)` });
    }
    px = x; py = y;
  }
  return out.slice(0, 8);
}

export function findIntersections(e1: string, e2: string, xMin: number, xMax: number, u: AngleUnit = "R"): FeaturePt[] {
  const out: FeaturePt[] = [], steps = 180, dx = (xMax - xMin) / steps;
  const diff = (x: number) => {
    const a = evalAtX(e1, x, u), b = evalAtX(e2, x, u);
    return a !== null && b !== null ? a - b : null;
  };
  let px = xMin, pd = diff(px);
  for (let i = 1; i <= steps; i++) {
    const x = xMin + i * dx, d = diff(x);
    if (d !== null && Math.abs(d) < 1e-9) {
      const rx = cleanZero(x), ry = evalAtX(e1, rx, u);
      if (ry !== null && !out.some(p => Math.abs(p.x - rx) < 1e-4))
        out.push({ kind: "Intersect", x: rx, y: ry, label: `(${formatDecimal(rx, 5)}, ${formatDecimal(ry, 5)})` });
    } else if (pd !== null && d !== null && pd * d < 0 && Math.abs(d - pd) < 50) {
      const rx = bisect(px, x, pd, diff);
      const ry = rx !== null ? evalAtX(e1, rx, u) : null;
      if (rx !== null && ry !== null && !out.some(p => Math.abs(p.x - rx) < 1e-4))
        out.push({ kind: "Intersect", x: rx, y: ry, label: `(${formatDecimal(rx, 5)}, ${formatDecimal(ry, 5)})` });
    }
    px = x; pd = d;
  }
  return out.slice(0, 8);
}
