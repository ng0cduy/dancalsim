import { evaluateExpr, evaluateReal, formatStandard } from "../src/core/mathCore.ts";
import {
  DistributionCalc, MatrixCalc, VectorCalc, evaluateLimit, evaluateSpreadsheet,
  linearReg, numericalSolve, oneVarStats, primeFactorize, recurringDecimal,
  solveInequality, solveLinearSystem, solvePolynomial, solveTVM
} from "../src/core/solvers.ts";
import { findIntersections, findZeros, sampleFunction, sampleParametric, samplePolar } from "../src/core/graphEngine.ts";

let passed = 0, failed = 0;
const check = (name: string, ok: boolean) => {
  if (ok) { passed++; console.log(`  [PASS] ${name}`); }
  else { failed++; console.error(`  [FAIL] ${name}`); }
};
const approx = (name: string, a: number, b: number, tol = 1e-9) => check(name, Math.abs(a - b) < tol);

console.log("Running CasioSim Windows Math Core tests...");
approx("2 + 3 × 4 = 14", evaluateReal("2 + 3 × 4"), 14);
approx("2(3+4) = 14", evaluateReal("2(3+4)"), 14);
approx("5C2 = 10", evaluateReal("5C2"), 10);
approx("5P2 = 20", evaluateReal("5P2"), 20);
check("sin(45°) = √2/2", formatStandard(evaluateReal("sin(45)", { angleUnit: "D", complexMode: false, variables: {} })) === "√2/2");
approx("∫(x^2, 0, 1) = 1/3", evaluateReal("∫(x^2, 0, 1)", { angleUnit: "R", complexMode: false, variables: {} }), 1 / 3, 1e-7);
approx("d/dx(x^3, 2) = 12", evaluateReal("d/dx(x^3, 2)", { angleUnit: "R", complexMode: false, variables: {} }), 12, 1e-6);

const cmp = evaluateExpr("(1+2i)(3-i)", { angleUnit: "D", complexMode: true, variables: {} });
approx("Complex (1+2i)(3-i) = 5+5i", cmp.re, 5);
approx("Complex im = 5", cmp.im, 5);

const s1 = numericalSolve("2^x + x = 10", 2);
approx("SHIFT+SOLVE 2^x + x = 10", 2 ** s1.x + s1.x, 10, 1e-8);

const lin = solveLinearSystem([[2, 1], [1, -1]], [5, 1]);
check("Linear system unique (2,1)", lin.kind === "unique" && Math.abs(lin.values[0] - 2) < 1e-9 && Math.abs(lin.values[1] - 1) < 1e-9);
const poly = solvePolynomial([1, -5, 6]);
approx("Poly x^2-5x+6 root1 = 3", poly.roots[0].re, 3);

check("INEQ x^2-5x+6 > 0", solveInequality([1, -5, 6], ">") === "x < 2,  3 < x");
check("Limit sin(x)/x = 1", evaluateLimit("sin(x)/x", 0, "both") === "1");
check("Limit (2x+1)/(x-3) +inf = 2", evaluateLimit("(2x+1)/(x-3)", 0, "+inf") === "2");
check("Vector cross [1,2,3]×[4,5,6]", VectorCalc.cross([1, 2, 3], [4, 5, 6]).join(",") === "-3,6,-3");
check("Matrix rref rank = 2", MatrixCalc.rref([[1, 2, 3], [2, 4, 6], [1, 0, 1]]).rank === 2);
approx("STAT mean = 6", oneVarStats([2, 4, 6, 8, 10]).mean, 6);
approx("STAT Reg b = 2", linearReg([1, 2, 3, 4], [3, 5, 7, 9]).b, 2);
approx("DIST NormalCD(-1,1) ≈ 0.682689", DistributionCalc.normalCD(-1, 1, 0, 1), 0.68268949, 1e-5);
approx("DIST InvNorm(0.975) ≈ 1.959964", DistributionCalc.invNorm(0.975, 0, 1), 1.95996398, 1e-5);
check("FACT 1260 = 2²×3²×5×7", primeFactorize(1260) === "2²×3²×5×7");
check("Recurring 1/3 = 0.(3)", recurringDecimal(1 / 3) === "0.(3)");

const sh = evaluateSpreadsheet([["10", "20", "=A1+B1"], ["30", "40", "=SUM(A1:A2)"]]);
approx("Spreadsheet =A1+B1", sh[0][2] ?? 0, 30);
approx("Spreadsheet =SUM(A1:A2)", sh[1][2] ?? 0, 40);
approx("TVM PMT ≈ -386.656", solveTVM("PMT", 60, 6, 20000, 0, 0, 12), -386.65603, 1e-4);

check("Graph 1/x splits asymptote", sampleFunction("1/x", -5, 5, -5, 5).length >= 2);
check("Graph zeros x^2-4", findZeros("x^2 - 4", -5, 5).length === 2);
check("Graph intersections", findIntersections("x", "x^2 - 2", -5, 5).length === 2);
check("Parametric circle", (sampleParametric("3cos(t)", "3sin(t)", 0, 2 * Math.PI)[0]?.length ?? 0) > 100);
check("Polar rose", (samplePolar("3cos(3t)", 0, 2 * Math.PI)[0]?.length ?? 0) > 100);

console.log(`\nSummary: ${passed} passed, ${failed} failed.`);
if (failed > 0) process.exit(1);
