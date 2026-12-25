// Regressions: results that used to be silently wrong.
import { Complex, EvalContext, evaluateExpr, formatStandard } from "../src/core/mathCore.ts";
import { insertTemplate, insertToken, moveLeft, moveRight, newEditor, serialize } from "../src/core/mathInput.ts";
import { evaluateLimit, numericalSolve, solveInequality, solvePolynomial } from "../src/core/solvers.ts";

let passed = 0, failed = 0;
const eq = (name: string, got: unknown, want: unknown) => {
  if (JSON.stringify(got) === JSON.stringify(want)) { passed++; console.log(`  [PASS] ${name}`); }
  else { failed++; console.error(`  [FAIL] ${name}  (got ${JSON.stringify(got)}, want ${JSON.stringify(want)})`); }
};
const vars = { A: new Complex(2), B: new Complex(3), x: new Complex(4), Ans: new Complex(5) };
const run = (e: string, complexMode = false, extra: Partial<EvalContext> = {}) => {
  try { return evaluateExpr(e, { angleUnit: "D", complexMode, variables: { ...vars }, ...extra }).format(); }
  catch (err: any) { return String(err.message).split(":")[0]; }
};

console.log("Regression tests...");
// Large numbers must not be reported as multiples of π or √
eq("999999999999+1", run("999999999999+1"), "1×10^12");
eq("99999999999.9 rounds up cleanly", formatStandard(99999999999.96), "1×10^11");
eq("2500π stays exact", run("2500π"), "2500π");
// Small numbers must not collapse to zero
eq("h × c", run("6.62607015E-34×299792458"), "1.986445857×10^-25");
eq("tiny value displays", run("1.602176634E-19"), "1.602176634×10^-19");
eq("1E-12 displays", run("1E-12"), "1×10^-12");
eq("1 ÷ 1E-20", run("1÷1E-20"), "1×10^20");
// ...while floating-point noise still does
for (const e of ["sin(180)", "cos(90)", "tan(180)", "sin(360000)", "0.1+0.2-0.3", "√(2)²-2", "√(3)×√(3)-3"]) eq(`${e} = 0`, run(e), "0");
eq("1÷sin(180)", run("1÷sin(180)"), "Math ERROR");
eq("tan(90)", run("tan(90)"), "Math ERROR");
eq("1÷0", run("1÷0"), "Math ERROR");
eq("1E15+1-1E15 is exact for integers", run("1E15+1-1E15"), "1");
eq("e^(iπ) = -1", run("e^(iπ)", true), "-1");
eq("2∠90 = 2i", run("2∠90", true), "2i");
eq("Arg(-1) = 180", run("Arg(-1)", true), "180");
eq("ln(-1) = πi", run("ln(-1)", true), "πi");
// Implied multiplication binds tighter than ÷
eq("1÷2π", run("1÷2π"), "0.1591549431");
eq("6÷2(1+2)", run("6÷2(1+2)"), "1");
eq("6÷2×3", run("6÷2×3"), "9");
eq("-2²", run("-2²"), "-4");
eq("2^2π", run("2^2π"), "4π");
eq("2x²", run("2x²"), "32");
eq("5C2", run("5C2"), "10");
// Adjacent names
eq("πx", run("πx"), "4π");
eq("AB", run("AB"), "6");
eq("2ABx", run("2ABx"), "48");
eq("xsin(30)", run("xsin(30)"), "2");
eq("AnsA", run("AnsA"), "10");
eq("unknown name is still an error", run("foo"), "Syntax ERROR");
// Trailing parentheses may be omitted, but only at the end
eq("sin(30", run("sin(30"), "1/2");
eq("2(3+4", run("2(3+4"), "14");
eq("2)3", run("2)3"), "Syntax ERROR");
eq("()", run("()"), "Syntax ERROR");
{
  const ed = newEditor();
  insertTemplate(ed, "sqrt");
  for (const t of ["4", "×", "sin(", "9", "0"]) insertToken(ed, t);
  moveRight(ed); insertToken(ed, "+"); insertToken(ed, "1");
  eq("open paren inside √ stays inside √", run(serialize(ed.root)), "3");
}
// Rnd, Pol, Rec
eq("Rnd(1÷3)×3", run("Rnd(1÷3)×3"), "0.9999999999");
{
  const ctx: EvalContext = { angleUnit: "D", complexMode: false, variables: {} };
  eq("Pol(3,4) returns r", evaluateExpr("Pol(3,4)", ctx).re, 5);
  eq("Pol(3,4) angle", ctx.pair && [ctx.pair.name, ctx.pair.a, +ctx.pair.b.toFixed(8)], ["Pol", 5, 53.13010235]);
  evaluateExpr("Rec(2,30)", ctx);
  eq("Rec(2,30)", ctx.pair && [ctx.pair.name, +ctx.pair.a.toFixed(8), +ctx.pair.b.toFixed(8)], ["Rec", 1.73205081, 1]);
}
// INS wraps what follows the cursor
{
  const wrap = (toks: string[], kind: "sqrt" | "frac" | "pow") => {
    const ed = newEditor();
    toks.forEach(t => insertToken(ed, t));
    toks.forEach(() => moveLeft(ed));
    insertTemplate(ed, kind, true);
    return serialize(ed.root);
  };
  eq("INS √ before 12+1", wrap(["1", "2", "+", "1"], "sqrt"), "√(12)+1");
  eq("INS √ before (1+2)3", wrap(["(", "1", "+", "2", ")", "3"], "sqrt"), "√((1+2))3");
  eq("INS √ before sin(30)+1", wrap(["sin(", "3", "0", ")", "+", "1"], "sqrt"), "√(sin(30))+1");
  eq("INS √ at the end", wrap([], "sqrt"), "√()");
}

// Repeated roots
const roots = (c: number[]) => solvePolynomial(c).roots.map(r => r.format());
eq("(x-1)³", roots([1, -3, 3, -1]), ["1", "1", "1"]);
eq("(x-1)⁴", roots([1, -4, 6, -4, 1]), ["1", "1", "1", "1"]);
eq("(x²-2)²", roots([1, 0, -4, 0, 4]), ["√2", "√2", "-√2", "-√2"]);
eq("(x²+1)²", roots([1, 0, 2, 0, 1]), ["i", "i", "-i", "-i"]);
eq("(x-1)²(x-2)", roots([1, -4, 5, -2]), ["2", "1", "1"]);
eq("x³ = 0", roots([1, 0, 0, 0]), ["0", "0", "0"]);
eq("x³-x", roots([1, 0, -1, 0]), ["1", "0", "-1"]);
eq("1 and 1.001 are not merged", roots([1, -4.001, 5.003, -2.002]).slice(1), ["1001/1000", "1"]);
eq("x²-5x+6 unchanged", roots([1, -5, 6]), ["3", "2"]);
eq("x² = 4E-30 keeps tiny roots", solvePolynomial([1, 0, -4e-30]).roots.map(r => +r.re.toPrecision(6)), [2e-15, -2e-15]);
eq("(x-1)³ > 0", solveInequality([1, -3, 3, -1], ">"), "1 < x");
eq("(x-1)²(x-2) < 0", solveInequality([1, -4, 5, -2], "<"), "x < 1,  1 < x < 2");

// SOLVE must not return points where the equation is undefined
const solve = (e: string, g = 0) => { try { return +numericalSolve(e, g).x.toPrecision(10); } catch (err: any) { return err.message; } };
eq("(x²-9)/(x-3)=6", solve("(x^2-9)/(x-3)=6"), "Can't Solve");
eq("x²/x=0", solve("x^2/x=0"), "Can't Solve");
eq("1/(x-1)=0", solve("1/(x-1)=0"), "Can't Solve");
eq("1/x=0", solve("1/x=0"), "Can't Solve");
eq("x²-5x+6=0 is exactly 2", numericalSolve("x^2-5x+6=0", 0).x, 2);
eq("2^x=8 is exactly 3", numericalSolve("2^x=8", 0).x, 3);
eq("rational equation", solve("1/(x-3)+2/(x+3)=12/(x^2-9)"), 5);
eq("√(x+7)=x-5", solve("sqrt(x+7)=x-5"), 9);
eq("(x²-9)/(x-3)=7", solve("(x^2-9)/(x-3)=7"), 4);
eq("(x-1)²=0 is exactly 1", solve("(x-1)^2=0"), 1);
eq("tiny coefficients", solve("1.6E-19x=4.8E-19"), 3);
eq("tiny solution", solve("1E20x=5"), 5e-20);
eq("x²=2", solve("x^2=2", 1), 1.414213562);

// Limits at infinity that decay to zero must not report the leftover value
eq("lim sin(x)/x, x→+∞", evaluateLimit("sin(x)/x", 0, "+inf"), "0");
eq("lim 1/x, x→−∞", evaluateLimit("1/x", 0, "-inf"), "0");
eq("lim (2x+1)/(x-3), x→+∞", evaluateLimit("(2x+1)/(x-3)", 0, "+inf"), "2");
eq("lim of a tiny constant", evaluateLimit("1E-7", 0, "+inf"), "1×10^-7");

console.log(`\nRegressions: ${passed} passed, ${failed} failed`);
if (failed) process.exit(1);
