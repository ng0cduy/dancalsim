import Foundation
import CasioMathCore

// The same cases as windows/tests/regress.test.ts and lookup.test.ts, so every platform gives the same answers.
@MainActor func checkEqual<T: Equatable>(_ name: String, _ got: T, _ want: T) {
    check(got == want ? name : "\(name)  (got \(got), want \(want))", got == want)
}

@MainActor func runRegressions() {
    let engine = MathEngine()
    let vars: [String: ComplexNumber] = ["A": .init(2), "B": .init(3), "x": .init(4), "Ans": .init(5)]
    func run(_ e: String, complex: Bool = false) -> String {
        do { return try engine.evaluate(e, context: EvalContext(angleUnit: .deg, complexMode: complex, variables: vars)).formatted() }
        catch { return (error as? CalcError)?.shortTitle ?? "\(error)" }
    }

    for (e, want) in [
        // Large numbers are not multiples of π, small ones do not collapse to zero
        ("999999999999+1", "1×10^12"), ("2500π", "2500π"), ("6.62607015E-34×299792458", "1.986445857×10^-25"),
        ("1.602176634E-19", "1.602176634×10^-19"), ("1E-12", "1×10^-12"), ("1÷1E-20", "1×10^20"),
        // Rounding noise still does
        ("sin(180)", "0"), ("cos(90)", "0"), ("tan(180)", "0"), ("sin(360000)", "0"), ("0.1+0.2-0.3", "0"), ("√(2)²-2", "0"), ("√(3)×√(3)-3", "0"),
        ("1÷sin(180)", "Math ERROR"), ("tan(90)", "Math ERROR"), ("1÷0", "Math ERROR"), ("1E15+1-1E15", "1"),
        // Implied multiplication binds tighter than ÷
        ("1÷2π", "0.1591549431"), ("6÷2(1+2)", "1"), ("6÷2×3", "9"), ("-2²", "-4"), ("2^2π", "4π"), ("2x²", "32"), ("5C2", "10"),
        // Names typed back to back
        ("πx", "4π"), ("AB", "6"), ("2ABx", "48"), ("xsin(30)", "2"), ("AnsA", "10"), ("foo", "Syntax ERROR"),
        // Closing parentheses may be left out at the very end
        ("sin(30", "1/2"), ("2(3+4", "14"), ("2)3", "Syntax ERROR"), ("()", "Syntax ERROR"),
        ("Rnd(1÷3)×3", "0.9999999999"), ("Pol(3,4)", "5"), ("log(2,8)", "3"), ("Arg(1)", "0"), ("RanInt(3,3)", "3")
    ] { checkEqual(e, run(e), want) }
    checkEqual("99999999999.96 rounds up cleanly", NumberFormatterHelper.formatStandard(99999999999.96), "1×10^11")
    checkEqual("e^(iπ)", run("e^(iπ)", complex: true), "-1")
    checkEqual("2∠90", run("2∠90", complex: true), "2i")

    checkEqual("Arg(-1)", run("Arg(-1)", complex: true), "180")
    checkEqual("ln(-1)", run("ln(-1)", complex: true), "πi")
    // Used to crash the app: the numbers do not fit in an integer
    for e in ["GCD(1E30,2)", "RanInt(1,1E30)", "1E30C2", "Σ(x,1,1E30)"] { checkEqual(e, run(e), "Math ERROR") }
    checkEqual("LCM(9999999999,9999999998)", run("LCM(9999999999,9999999998)"), "9.999999997×10^19")

    let pol = try? engine.evaluateWithPair("Pol(3,4)").pair
    check("Pol(3,4) = (5, 53.13°)", pol?.name == "Pol" && pol?.a == 5 && abs((pol?.b ?? 0) - 53.13010235) < 1e-8)
    let rec = try? engine.evaluateWithPair("Rec(2,30)").pair
    check("Rec(2,30) = (√3, 1)", rec?.name == "Rec" && abs((rec?.a ?? 0) - 1.7320508076) < 1e-9 && abs((rec?.b ?? 0) - 1) < 1e-12)

    // Editor
    var ed = MathEditor()
    ed.insertTemplate(.sqrt)
    for t in ["4", "×", "sin(", "9", "0"] { ed.insertToken(t) }
    ed.moveRight(); ed.insertToken("+"); ed.insertToken("1")
    checkEqual("open parenthesis inside √ stays inside √", run(ed.text), "3")
    func wrap(_ toks: [String]) -> String {
        var e = MathEditor()
        toks.forEach { e.insertToken($0) }
        toks.forEach { _ in e.moveLeft() }
        e.insertTemplate(.sqrt, wrapRight: true)
        return e.text
    }
    checkEqual("INS √ before 12+1", wrap(["1", "2", "+", "1"]), "√(12)+1")
    checkEqual("INS √ before (1+2)3", wrap(["(", "1", "+", "2", ")", "3"]), "√((1+2))3")
    checkEqual("INS √ before sin(30)+1", wrap(["sin(", "3", "0", ")", "+", "1"]), "√(sin(30))+1")
    checkEqual("INS √ at the end", wrap([]), "√()")

    // Repeated roots
    func roots(_ c: [Double]) -> [String] { ((try? EquationSolver.solvePolynomial(coefficients: c))?.roots ?? []).map { $0.formatted() } }
    checkEqual("(x-1)³", roots([1, -3, 3, -1]), ["1", "1", "1"])
    checkEqual("(x-1)⁴", roots([1, -4, 6, -4, 1]), ["1", "1", "1", "1"])
    checkEqual("(x²-2)²", roots([1, 0, -4, 0, 4]), ["√2", "√2", "-√2", "-√2"])
    checkEqual("(x²+1)²", roots([1, 0, 2, 0, 1]), ["i", "i", "-i", "-i"])
    checkEqual("(x-1)²(x-2)", roots([1, -4, 5, -2]), ["2", "1", "1"])
    checkEqual("x³ = 0", roots([1, 0, 0, 0]), ["0", "0", "0"])
    checkEqual("x³-x", roots([1, 0, -1, 0]), ["1", "0", "-1"])
    checkEqual("1 and 1.001 are not merged", Array(roots([1, -4.001, 5.003, -2.002]).dropFirst()), ["1001/1000", "1"])
    checkEqual("x²-5x+6", roots([1, -5, 6]), ["3", "2"])
    checkEqual("(x-1)³ > 0", try? InequalitySolver.solve(coefficients: [1, -3, 3, -1], sign: .gt), "1 < x")
    checkEqual("(x-1)²(x-2) < 0", try? InequalitySolver.solve(coefficients: [1, -4, 5, -2], sign: .lt), "x < 1,  1 < x < 2")

    // SOLVE rejects points where the equation is undefined
    func solve(_ e: String, _ g: Double = 0) -> Double? { try? NumericalSolver.solve(equation: e, initialGuess: g).x }
    for e in ["(x^2-9)/(x-3)=6", "x^2/x=0", "1/(x-1)=0", "1/x=0"] { checkEqual("\(e) has no solution", solve(e), nil) }
    for (e, want) in [("x^2-5x+6=0", 2.0), ("2^x=8", 3), ("1/(x-3)+2/(x+3)=12/(x^2-9)", 5), ("sqrt(x+7)=x-5", 9), ("(x^2-9)/(x-3)=7", 4),
                      ("(x-1)^2=0", 1), ("1.6E-19x=4.8E-19", 3), ("1E20x=5", 5e-20)] {
        check("\(e) → \(want)", solve(e).map { abs($0 - want) <= 1e-9 * abs(want) } ?? false)
    }

    func lim(_ e: String, _ d: LimitDirection) -> String? { try? LimitSolver.evaluate(expression: e, target: 0, direction: d) }
    checkEqual("lim sin(x)/x, x→+∞", lim("sin(x)/x", .posInf), "0")
    checkEqual("lim 1/x, x→−∞", lim("1/x", .negInf), "0")
    checkEqual("lim (2x+1)/(x-3)", lim("(2x+1)/(x-3)", .posInf), "2")
    checkEqual("lim of a tiny constant", lim("1E-7", .posInf), "1×10^-7")

    // Lookup data
    checkEqual("118 elements", Lookup.elements.count, 118)
    for (q, sym) in [("79", "Au"), ("au", "Au"), ("vàng", "Au"), ("vang", "Au"), ("dong", "Cu"), ("sodium", "Na"), ("O", "O"), (" Natri ", "Na")] {
        checkEqual("search \(q)", Lookup.searchElements(q).first?.symbol, sym)
    }
    checkEqual("search zzz, 0, 119", ["zzz", "0", "119"].flatMap { Lookup.searchElements($0) }.count, 0)
    checkEqual("constants per menu", Lookup.constantGroups.map { $0.items.count }, [9, 7, 17, 9, 4, 4])
    check("every constant evaluates", Lookup.constantGroups.flatMap(\.items).allSatisfy { ((try? engine.evaluateReal("(\($0.val))")) ?? 0) != 0 })
    checkEqual("fx-580VN X order", Lookup.constantGroups.map { $0.items.map(\.sym).joined(separator: " ") }.prefix(2).joined(separator: "|"),
               "h ħ c₀ ε₀ μ₀ Z₀ G lP tP|μN μB e Φ₀ G₀ KJ RK")
    for (e, want) in [("5cm▸in", 1.9685039370), ("5cm▸in+1", 2.9685039370), ("2×1in▸cm", 5.08), ("1÷2in▸cm", 1 / 5.08), ("5cm▸in2", 3.9370078740), ("-40°F▸°C", -40),
                      ("10−-40°F▸°C", 50), ("100°C▸°F", 212), ("1n mile▸m", 1852), ("1kgf/cm²▸Pa", 98066.5), ("1gal(UK)▸L", 4.54609), ("1cal₁₅▸J", 4.1858)] {
        checkApprox(e, (try? engine.evaluateReal(e)) ?? .nan, want, tol: 1e-9 * abs(want))
    }
    checkEqual("commands not understood", Lookup.conversions.filter { (try? engine.evaluateReal("3\($0.name)")) == nil }.map(\.name), [])
    checkEqual("a command needs a value", run("cm▸in"), "Syntax ERROR")
}
