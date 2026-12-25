import Foundation
import CasioMathCore

var passed = 0
var failed = 0

@MainActor func check(_ name: String, _ condition: Bool) {
    if condition {
        passed += 1
        print("  [PASS] \(name)")
    } else {
        failed += 1
        print("  [FAIL] \(name)")
    }
}

@MainActor func checkApprox(_ name: String, _ a: Double, _ b: Double, tol: Double = 1e-10) {
    check(name, abs(a - b) < tol)
}

let engine = MathEngine()

do {
    print("Running CasioMathCore verification suite...")

    // 1. Basic arithmetic & implicit multiplication
    checkApprox("2 + 3 × 4 = 14", try engine.evaluateReal("2 + 3 × 4"), 14.0)
    checkApprox("2(3+4) = 14", try engine.evaluateReal("2(3+4)"), 14.0)
    checkApprox("(1+2)(3+4) = 21", try engine.evaluateReal("(1+2)(3+4)"), 21.0)
    checkApprox("2^3^2 = 512", try engine.evaluateReal("2^3^2"), 512.0)
    checkApprox("5! = 120", try engine.evaluateReal("5!"), 120.0)
    checkApprox("5C2 = 10", try engine.evaluateReal("5C2"), 10.0)
    checkApprox("5P2 = 20", try engine.evaluateReal("5P2"), 20.0)

    // 2. Trigonometry & Exact Formatting
    let degCtx = EvalContext(angleUnit: .deg)
    let sin30 = try engine.evaluateReal("sin(30)", context: degCtx)
    checkApprox("sin(30°) = 0.5", sin30, 0.5)
    check("formatStandard(0.5) == 1/2", NumberFormatterHelper.formatStandard(sin30) == "1/2")

    let sin45 = try engine.evaluateReal("sin(45)", context: degCtx)
    check("formatStandard(sin 45°) == √2/2", NumberFormatterHelper.formatStandard(sin45) == "√2/2")

    let radCtx = EvalContext(angleUnit: .rad)
    let piOver3 = try engine.evaluateReal("acos(1/2)", context: radCtx)
    check("formatStandard(acos(1/2) rad) == π/3", NumberFormatterHelper.formatStandard(piOver3) == "π/3")

    // 3. Calculus: Integral, Derivative, Summation
    checkApprox("∫(x^2, 0, 1) = 1/3", try engine.evaluateReal("∫(x^2, 0, 1)", context: radCtx), 1.0 / 3.0, tol: 1e-7)
    checkApprox("d/dx(x^3, 2) = 12", try engine.evaluateReal("d/dx(x^3, 2)", context: radCtx), 12.0, tol: 1e-6)
    checkApprox("Σ(x, 1, 10) = 55", try engine.evaluateReal("Σ(x, 1, 10)", context: radCtx), 55.0)

    // 4. Complex numbers
    let cmpCtx = EvalContext(angleUnit: .deg, complexMode: true)
    let prod = try engine.evaluate("(1+2i)(3-i)", context: cmpCtx)
    checkApprox("(1+2i)(3-i).re = 5", prod.re, 5.0)
    checkApprox("(1+2i)(3-i).im = 5", prod.im, 5.0)

    let polar = try engine.evaluate("2∠60", context: cmpCtx)
    checkApprox("2∠60.re = 1", polar.re, 1.0)
    checkApprox("2∠60.im = √3", polar.im, sqrt(3.0))

    // 5. Equation solvers
    let lin = try EquationSolver.solveLinearSystem(a: [[2, 1], [1, -1]], b: [5, 1])
    if case .unique(let sol) = lin {
        checkApprox("Linear system x = 2", sol[0], 2.0)
        checkApprox("Linear system y = 1", sol[1], 1.0)
    } else {
        check("Linear system unique solution", false)
    }

    let quad = try EquationSolver.solvePolynomial(coefficients: [1, -5, 6])
    checkApprox("Quadratic x1 = 3", quad.roots[0].re, 3.0)
    checkApprox("Quadratic x2 = 2", quad.roots[1].re, 2.0)

    let cubic = try EquationSolver.solvePolynomial(coefficients: [1, -6, 11, -6])
    checkApprox("Cubic x1 = 3", cubic.roots[0].re, 3.0, tol: 1e-8)
    checkApprox("Cubic x2 = 2", cubic.roots[1].re, 2.0, tol: 1e-8)
    checkApprox("Cubic x3 = 1", cubic.roots[2].re, 1.0, tol: 1e-8)

    // 6. Matrix operations
    let mA = try MatrixValue([[1, 2], [3, 4]])
    checkApprox("det([[1,2],[3,4]]) = -2", try mA.determinant(), -2.0)
    let mInv = try mA.inverted()
    let mI = try mA * mInv
    checkApprox("A * A^-1 [0,0] = 1", mI.data[0][0], 1.0)
    checkApprox("A * A^-1 [0,1] = 0", mI.data[0][1], 0.0)
    checkApprox("A * A^-1 [1,0] = 0", mI.data[1][0], 0.0)
    checkApprox("A * A^-1 [1,1] = 1", mI.data[1][1], 1.0)

    // 7. Table & Base-N
    let rows = try TableGenerator.generate(fxExpr: "x^2", gxExpr: nil, start: 0, end: 3, step: 1)
    check("Table row count == 4", rows.count == 4 && rows[3].fx == 9.0)
    check("Base-N 255 -> HEX FF", BaseNHelper.format(255, base: .hex) == "FF")
    check("Base-N 255 -> BIN 11111111", BaseNHelper.format(255, base: .bin) == "11111111")

    // 8. TI-Style Graph Engine
    let segs = GraphEngine.sampleSegments(expression: "1/x", xMin: -5, xMax: 5, yMin: -5, yMax: 5)
    check("Graph 1/x splits across asymptote (>=2 segments)", segs.count >= 2)
    let zeros = GraphEngine.findZeros(expression: "x^2 - 4", xMin: -5, xMax: 5)
    check("Graph zeros of x^2 - 4 found 2 roots", zeros.count == 2)
    let inters = GraphEngine.findIntersections(expr1: "x", expr2: "x^2 - 2", xMin: -5, xMax: 5)
    check("Graph intersections of x and x^2-2 found 2 pts", inters.count == 2)

    // 9. SHIFT+SOLVE Numerical Solver
    let s1 = try NumericalSolver.solve(equation: "2^x + x = 10", initialGuess: 2.0)
    checkApprox("SHIFT+SOLVE 2^x + x = 10 satisfies equation", pow(2.0, s1.x) + s1.x, 10.0, tol: 1e-9)
    checkApprox("SHIFT+SOLVE residual L-R ≈ 0", s1.residual, 0.0, tol: 1e-9)

    let s2 = try NumericalSolver.solve(equation: "sin(x) = 0.5", initialGuess: 20.0, angleUnit: .deg)
    checkApprox("SHIFT+SOLVE sin(x) = 0.5 (DEG) -> x = 30", s2.x, 30.0, tol: 1e-7)

    let s3 = try NumericalSolver.solve(equation: "x^3 - 3x - 1 = 0", initialGuess: 2.0)
    checkApprox("SHIFT+SOLVE x^3 - 3x - 1 = 0 -> x ≈ 1.8793852", s3.x, 1.87938524157, tol: 1e-7)

    // 10. Vinacal 570ES PLUS II Extras: Vector, INEQ, Lim, STAT, FACT, ÷R, Recurring, VERIFY
    let vA = VectorValue(x: 1, y: 2, z: 3, is3D: true)
    let vB = VectorValue(x: 4, y: 5, z: 6, is3D: true)
    checkApprox("Vector A·B = 32", VectorValue.dot(vA, vB), 32.0)
    let vCross = VectorValue.cross(vA, vB)
    check("Vector A×B = [-3, 6, -3]", vCross.x == -3 && vCross.y == 6 && vCross.z == -3)

    let ineq1 = try InequalitySolver.solve(coefficients: [1, -5, 6], sign: .gt)
    check("INEQ x^2 - 5x + 6 > 0 -> x < 2,  3 < x", ineq1 == "x < 2,  3 < x")
    let ineq2 = try InequalitySolver.solve(coefficients: [1, -4, 4], sign: .le)
    check("INEQ (x-2)^2 <= 0 -> x = 2", ineq2 == "x = 2")

    let lim1 = try LimitSolver.evaluate(expression: "sin(x)/x", target: 0, direction: .both)
    check("Limit sin(x)/x as x->0 == 1", lim1 == "1")
    let lim2 = try LimitSolver.evaluate(expression: "(2x+1)/(x-3)", target: 0, direction: .posInf)
    check("Limit (2x+1)/(x-3) as x->+inf == 2", lim2 == "2")

    let st1 = try StatisticsEngine.oneVar([2, 4, 6, 8, 10])
    checkApprox("STAT 1-Var mean = 6", st1.mean, 6.0)
    let reg = try StatisticsEngine.linearRegression(xs: [1, 2, 3, 4], ys: [3, 5, 7, 9])
    checkApprox("STAT Reg a = 1", reg.a, 1.0)
    checkApprox("STAT Reg b = 2", reg.b, 2.0)
    checkApprox("STAT Reg r = 1", reg.r, 1.0)

    check("FACT 1260 == 2²×3²×5×7", NumberTheoryHelper.primeFactorize(1260) == "2²×3²×5×7")
    let qr = try NumberTheoryHelper.quotientRemainder(17, 5)
    check("17 ÷R 5 == Q=3, R=2", qr.q == 3 && qr.r == 2)
    check("Recurring 1/3 == 0.(3)", NumberTheoryHelper.recurringDecimal(1.0 / 3.0) == "0.(3)")

    check("VERIFY sin(30) = 1/2 is TRUE", try VerifyEngine.evaluate(lhs: "sin(30)", op: .eq, rhs: "1/2", angleUnit: .deg))
    check("VERIFY 2+2 = 5 is FALSE", !(try VerifyEngine.evaluate(lhs: "2+2", op: .eq, rhs: "5")))

    // 11. fx-880BTG & TI-84 Advanced Features
    let normCD = try DistributionEngine.normalCD(lower: -1, upper: 1, mean: 0, sd: 1)
    checkApprox("DIST NormalCD(-1, 1, 0, 1) ≈ 0.682689", normCD, 0.68268949, tol: 1e-6)
    let invN = try DistributionEngine.invNormal(area: 0.975, mean: 0, sd: 1)
    checkApprox("DIST InvNorm(0.975) ≈ 1.959964", invN, 1.95996398, tol: 1e-5)
    let binom = try DistributionEngine.binomialPD(k: 2, n: 4, p: 0.5)
    checkApprox("DIST BinomPD(2, 4, 0.5) = 0.375", binom, 0.375, tol: 1e-9)
    let pois = try DistributionEngine.poissonPD(k: 0, lambda: 2.0)
    checkApprox("DIST PoissonPD(0, 2) = e^-2", pois, exp(-2.0), tol: 1e-9)

    checkApprox("RATIO 3:4 = 9:X -> X = 12", try RatioSolver.solveRight(a: 3, b: 4, c: 9), 12.0)
    checkApprox("RATIO 3:4 = X:8 -> X = 6", try RatioSolver.solveLeft(a: 3, b: 4, d: 8), 6.0)

    let sheetOut = SpreadsheetEngine.evaluate(grid: [
        ["10", "20", "=A1+B1"],
        ["30", "40", "=SUM(A1:A2)"]
    ])
    checkApprox("Spreadsheet =A1+B1 -> 30", sheetOut[0][2] ?? 0, 30.0)
    checkApprox("Spreadsheet =SUM(A1:A2) -> 40", sheetOut[1][2] ?? 0, 40.0)

    let pmt = try TVMSolver.solve(target: .pmt, n: 60, annualRatePercent: 6, pv: 20000, pmt: 0, fv: 0, paymentsPerYear: 12)
    checkApprox("TVM 20k @ 6% 60m PMT ≈ -386.656", pmt, -386.65603, tol: 1e-4)

    let mRank = try MatrixValue([[1, 2, 3], [2, 4, 6], [1, 0, 1]])
    let (_, rk) = mRank.rref()
    check("Matrix rref rank == 2", rk == 2)

    let pSegs = GraphEngine.sampleParametric(xExpr: "3cos(t)", yExpr: "3sin(t)", tMin: 0, tMax: 2 * .pi)
    check("Parametric circle sampled", (pSegs.first?.count ?? 0) > 100)
    let polSegs = GraphEngine.samplePolar(rExpr: "3cos(3t)", thetaMin: 0, thetaMax: 2 * .pi)
    check("Polar rose sampled", (polSegs.first?.count ?? 0) > 100)

    // Natural display editor: keys are digits/ops, "/" fraction, "r" root, "^" power,
    // ">" right, "<" DEL, "a" up, "v" down.
    func typed(_ keys: String) -> MathEditor {
        var ed = MathEditor()
        for k in keys {
            switch k {
            case "/": ed.insertTemplate(.frac)
            case "r": ed.insertTemplate(.sqrt)
            case "^": ed.insertTemplate(.pow)
            case ">": ed.moveRight()
            case "<": ed.deleteBack()
            case "a": ed.moveVertical(up: true)
            case "v": ed.moveVertical(up: false)
            default: ed.insertToken(String(k))
            }
        }
        return ed
    }
    func typedValue(_ keys: String) throws -> Double { try engine.evaluateReal(typed(keys).text) }
    checkApprox("Natural 1/2 = 0.5", try typedValue("1/2"), 0.5)
    checkApprox("Natural empty frac then 3 → 4 = 0.75", try typedValue("/3>4"), 0.75)
    checkApprox("Natural 1+1/2 = 1.5", try typedValue("1+1/2"), 1.5)
    checkApprox("Natural 1/2 then → +1 = 1.5", try typedValue("1/2>+1"), 1.5)
    checkApprox("Natural nested 1/(1/2) = 2", try typedValue("1/1/2"), 2)
    checkApprox("Natural √9 → +1 = 4", try typedValue("r9>+1"), 4)
    checkApprox("Natural 2^3 → +1 = 9", try typedValue("2^3>+1"), 9)
    checkApprox("Natural up to numerator: 1/2 ↑ 0 → 10/2 = 5", try typedValue("1/2a0"), 5)
    checkApprox("Natural DEL unwraps fraction: 1/2 DEL DEL = 1", try typedValue("1/2<<"), 1)
    check("Natural DEL at empty denominator keeps 12", typed("12/<").text == "12")
    check("Natural empty slot is a syntax error", (try? typedValue("1/")) == nil)
    let rn = MathEditor.resultNodes("-√2/2")
    check("Result -√2/2 → sign then stacked √2 over 2",
          rn == [.token("-"), .frac([.token("√2")], [.token("2")])])
    check("Result 1 1/2 keeps whole part", MathEditor.resultNodes("1 1/2") == [.token("1 "), .frac([.token("1")], [.token("2")])])
    check("Result Q=3, R=1 stays plain", MathEditor.resultNodes("Q=3, R=1") == [.token("Q=3, R=1")])

    runRegressions()

    print("\nSummary: \(passed) passed, \(failed) failed.")
    if failed > 0 { exit(1) }
} catch {
    print("Unexpected error: \(error)")
    exit(1)
}
