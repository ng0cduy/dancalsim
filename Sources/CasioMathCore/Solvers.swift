import Foundation

// MARK: - Equation Solver (Simultaneous Linear & Polynomial)

public enum LinearSystemResult: Equatable, Sendable {
    case unique([Double])
    case noSolution
    case infiniteSolutions
}

public struct PolynomialSolution: Equatable, Sendable {
    public let roots: [ComplexNumber]
    public let vertex: (x: Double, y: Double, isMinimum: Bool)?

    public static func == (lhs: PolynomialSolution, rhs: PolynomialSolution) -> Bool {
        lhs.roots == rhs.roots &&
        lhs.vertex?.x == rhs.vertex?.x &&
        lhs.vertex?.y == rhs.vertex?.y &&
        lhs.vertex?.isMinimum == rhs.vertex?.isMinimum
    }
}

public struct NumericalSolveResult: Equatable, Sendable {
    public let x: Double
    public let residual: Double // L - R
}

public enum NumericalSolver {
    /// Solves `lhs = rhs` (or `expr = 0` if no `=`) for `x` starting near `initialGuess`
    /// using damped Newton-Raphson with Secant & bracketed Bisection fallback (Casio SHIFT+SOLVE style).
    public static func solve(
        equation: String,
        initialGuess: Double = 0.0,
        angleUnit: AngleUnit = .deg,
        variables: [String: ComplexNumber] = [:],
        engine: MathEngine = MathEngine()
    ) throws -> NumericalSolveResult {
        let trimmed = equation.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw CalcError.syntaxError("Empty equation")
        }

        let exprStr: String
        let parts = trimmed.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
        if parts.count == 2 {
            let lhs = parts[0].trimmingCharacters(in: .whitespaces)
            let rhs = parts[1].trimmingCharacters(in: .whitespaces)
            guard !lhs.isEmpty && !rhs.isEmpty else {
                throw CalcError.syntaxError("Invalid equation around '='")
            }
            exprStr = "(\(lhs)) - (\(rhs))"
        } else {
            exprStr = trimmed
        }

        func eval(_ x: Double) -> Double? {
            var vars = variables
            vars["x"] = ComplexNumber(x, 0)
            let ctx = EvalContext(angleUnit: angleUnit, complexMode: false, variables: vars)
            guard let v = try? engine.evaluateReal(exprStr, context: ctx), v.isFinite else { return nil }
            return v
        }

        func deriv(_ x: Double) -> Double? {
            let h = max(1e-6, abs(x) * 1e-6)
            guard let fp = eval(x + h), let fm = eval(x - h) else { return nil }
            return (fp - fm) / (2.0 * h)
        }

        // Try Newton-Raphson from initialGuess and a few nearby nudges if derivative is 0 or undefined
        let seeds = [initialGuess, initialGuess + 0.13, initialGuess - 0.17, initialGuess + 1.1, initialGuess - 1.3, 0.5, -0.5]
        for seed in seeds {
            if let sol = newtonSolve(start: seed, eval: eval, deriv: deriv) {
                return sol
            }
        }

        // Fallback: expanding bracket scan around initialGuess + bisection
        let radii = [0.5, 1.0, 2.0, 5.0, 10.0, 25.0, 100.0, 500.0]
        for radius in radii {
            let lo = initialGuess - radius
            let hi = initialGuess + radius
            let steps = 120
            let dx = (hi - lo) / Double(steps)
            var prevX = lo
            var prevY = eval(prevX)
            for i in 1...steps {
                let x = lo + Double(i) * dx
                let y = eval(x)
                if let py = prevY, let cy = y {
                    if abs(cy) < 1e-11 {
                        return NumericalSolveResult(x: NumberFormatterHelper.cleanZero(x), residual: NumberFormatterHelper.cleanZero(cy))
                    }
                    if py * cy < 0 {
                        if let root = bisect(a: prevX, b: x, fa: py, eval: eval) {
                            let res = eval(root) ?? 0
                            if abs(res) < 1e-6 {
                                return NumericalSolveResult(x: NumberFormatterHelper.cleanZero(root), residual: NumberFormatterHelper.cleanZero(res))
                            }
                        }
                    }
                }
                prevX = x
                prevY = y
            }
        }

        throw CalcError.mathError("Can't Solve")
    }

    private static func newtonSolve(
        start: Double,
        eval: (Double) -> Double?,
        deriv: (Double) -> Double?
    ) -> NumericalSolveResult? {
        var x = start
        for _ in 0..<80 {
            guard let fx = eval(x) else { return nil }
            if abs(fx) < 1e-11 {
                return NumericalSolveResult(x: NumberFormatterHelper.cleanZero(x), residual: NumberFormatterHelper.cleanZero(fx))
            }
            guard let dfx = deriv(x), abs(dfx) > 1e-14 else { return nil }
            var step = fx / dfx
            if !step.isFinite { return nil }
            // Clamp huge jumps and apply backtracking damping
            let maxStep = max(10.0, abs(x) * 2.0)
            if abs(step) > maxStep {
                step = step > 0 ? maxStep : -maxStep
            }

            var nextX = x - step
            var scale = 1.0
            while scale > 1e-4 {
                if let nextF = eval(nextX), abs(nextF) < abs(fx) || abs(step * scale) < 1e-12 {
                    break
                }
                scale *= 0.5
                nextX = x - step * scale
            }
            if abs(nextX - x) < 1e-12 {
                if let finalF = eval(nextX), abs(finalF) < 1e-7 {
                    return NumericalSolveResult(x: NumberFormatterHelper.cleanZero(nextX), residual: NumberFormatterHelper.cleanZero(finalF))
                }
                return nil
            }
            x = nextX
        }
        if let finalF = eval(x), abs(finalF) < 1e-7 {
            return NumericalSolveResult(x: NumberFormatterHelper.cleanZero(x), residual: NumberFormatterHelper.cleanZero(finalF))
        }
        return nil
    }

    private static func bisect(a: Double, b: Double, fa: Double, eval: (Double) -> Double?) -> Double? {
        var lo = a, hi = b, flo = fa
        for _ in 0..<60 {
            let mid = 0.5 * (lo + hi)
            guard let fmid = eval(mid) else { return nil }
            if abs(fmid) < 1e-12 || abs(hi - lo) < 1e-12 { return mid }
            if flo * fmid <= 0 {
                hi = mid
            } else {
                lo = mid
                flo = fmid
            }
        }
        return 0.5 * (lo + hi)
    }
}

public enum EquationSolver {
    /// Solves A * x = b using Gaussian elimination with partial pivoting.
    public static func solveLinearSystem(a: [[Double]], b: [Double]) throws -> LinearSystemResult {
        let n = a.count
        guard n > 0, b.count == n, a.allSatisfy({ $0.count == n }) else {
            throw CalcError.dimensionError("Invalid linear system dimensions")
        }

        var aug = (0..<n).map { i in a[i] + [b[i]] }
        let eps = 1e-12
        var pivotRow = 0

        for col in 0..<n {
            var maxRow = pivotRow
            var maxVal = abs(aug[pivotRow][col])
            for r in (pivotRow + 1)..<n {
                let v = abs(aug[r][col])
                if v > maxVal {
                    maxVal = v
                    maxRow = r
                }
            }
            if maxVal < eps { continue }
            if maxRow != pivotRow {
                aug.swapAt(pivotRow, maxRow)
            }
            let pivot = aug[pivotRow][col]
            for c in col...n { aug[pivotRow][c] /= pivot }
            for r in 0..<n where r != pivotRow {
                let factor = aug[r][col]
                if abs(factor) > eps {
                    for c in col...n {
                        aug[r][c] -= factor * aug[pivotRow][c]
                    }
                }
            }
            pivotRow += 1
        }

        if pivotRow < n {
            for r in pivotRow..<n {
                let allZero = (0..<n).allSatisfy { abs(aug[r][$0]) < eps }
                if allZero && abs(aug[r][n]) >= eps {
                    return .noSolution
                }
            }
            return .infiniteSolutions
        }

        let solution = (0..<n).map { NumberFormatterHelper.cleanZero(aug[$0][n]) }
        return .unique(solution)
    }

    /// Solves polynomial c[0]*x^n + c[1]*x^(n-1) + ... + c[n] = 0 for degree 1..4.
    public static func solvePolynomial(coefficients raw: [Double]) throws -> PolynomialSolution {
        var coeffs = raw
        while coeffs.count > 1 && abs(coeffs[0]) < 1e-14 {
            coeffs.removeFirst()
        }
        let degree = coeffs.count - 1
        guard degree >= 1 else {
            throw CalcError.mathError("Leading coefficient cannot be zero")
        }

        if degree == 1 {
            return PolynomialSolution(roots: [ComplexNumber(-coeffs[1] / coeffs[0], 0)], vertex: nil)
        }

        if degree == 2 {
            let a = coeffs[0], b = coeffs[1], c = coeffs[2]
            let disc = b * b - 4.0 * a * c
            let roots: [ComplexNumber]
            if disc >= 0 {
                let s = sqrt(disc)
                roots = [
                    ComplexNumber((-b + s) / (2 * a), 0),
                    ComplexNumber((-b - s) / (2 * a), 0)
                ]
            } else {
                let s = sqrt(-disc)
                roots = [
                    ComplexNumber(-b / (2 * a), s / (2 * a)),
                    ComplexNumber(-b / (2 * a), -s / (2 * a))
                ]
            }
            let vx = -b / (2 * a)
            let vy = a * vx * vx + b * vx + c
            return PolynomialSolution(roots: roots, vertex: (vx, vy, a > 0))
        }

        // Normalize monic polynomial
        let lead = coeffs[0]
        let monic = coeffs.map { $0 / lead }

        // Durand-Kerner method for degree 3..4 (and general degree)
        func evalPoly(_ z: ComplexNumber) -> ComplexNumber {
            var acc = ComplexNumber(monic[0], 0)
            for c in monic.dropFirst() {
                acc = acc * z + ComplexNumber(c, 0)
            }
            return acc
        }

        let radius = 1.0 + (monic.dropFirst().map { abs($0) }.max() ?? 1.0)
        var roots: [ComplexNumber] = (0..<degree).map { k in
            let angle = 2.0 * .pi * Double(k) / Double(degree) + 0.37
            return ComplexNumber(radius * cos(angle), radius * sin(angle))
        }

        for _ in 0..<250 {
            var maxDelta = 0.0
            for i in 0..<degree {
                var denom = ComplexNumber.one
                for j in 0..<degree where j != i {
                    denom = denom * (roots[i] - roots[j])
                }
                let pVal = evalPoly(roots[i])
                if let step = try? pVal / denom {
                    roots[i] = roots[i] - step
                    maxDelta = max(maxDelta, step.magnitude)
                }
            }
            if maxDelta < 1e-13 { break }
        }

        // Clean near-real roots and sort (reals descending first, then complex conjugates)
        let cleaned = roots.map { r -> ComplexNumber in
            abs(r.im) < 1e-9 ? ComplexNumber(r.re, 0) : r
        }.sorted { a, b in
            if a.isReal != b.isReal { return a.isReal }
            if abs(a.re - b.re) > 1e-7 { return a.re > b.re }
            return a.im > b.im
        }

        return PolynomialSolution(roots: cleaned, vertex: nil)
    }
}

// MARK: - Matrix Calculator (up to 4x4)

public struct MatrixValue: Equatable, Sendable {
    public let rows: Int
    public let cols: Int
    public var data: [[Double]]

    public init(rows: Int, cols: Int, fill: Double = 0.0) {
        self.rows = max(1, min(4, rows))
        self.cols = max(1, min(4, cols))
        self.data = Array(repeating: Array(repeating: fill, count: self.cols), count: self.rows)
    }

    public init(_ data: [[Double]]) throws {
        guard !data.isEmpty, let cols = data.first?.count, cols > 0,
              data.allSatisfy({ $0.count == cols }) else {
            throw CalcError.dimensionError("Malformed matrix")
        }
        self.rows = data.count
        self.cols = cols
        self.data = data
    }

    public static func + (lhs: MatrixValue, rhs: MatrixValue) throws -> MatrixValue {
        guard lhs.rows == rhs.rows && lhs.cols == rhs.cols else {
            throw CalcError.dimensionError("Matrix sizes must match for addition")
        }
        var out = MatrixValue(rows: lhs.rows, cols: lhs.cols)
        for r in 0..<lhs.rows {
            for c in 0..<lhs.cols {
                out.data[r][c] = lhs.data[r][c] + rhs.data[r][c]
            }
        }
        return out
    }

    public static func - (lhs: MatrixValue, rhs: MatrixValue) throws -> MatrixValue {
        guard lhs.rows == rhs.rows && lhs.cols == rhs.cols else {
            throw CalcError.dimensionError("Matrix sizes must match for subtraction")
        }
        var out = MatrixValue(rows: lhs.rows, cols: lhs.cols)
        for r in 0..<lhs.rows {
            for c in 0..<lhs.cols {
                out.data[r][c] = lhs.data[r][c] - rhs.data[r][c]
            }
        }
        return out
    }

    public static func * (lhs: MatrixValue, rhs: MatrixValue) throws -> MatrixValue {
        guard lhs.cols == rhs.rows else {
            throw CalcError.dimensionError("Inner dimensions must match (\(lhs.rows)x\(lhs.cols) * \(rhs.rows)x\(rhs.cols))")
        }
        var out = MatrixValue(rows: lhs.rows, cols: rhs.cols)
        for r in 0..<lhs.rows {
            for c in 0..<rhs.cols {
                var sum = 0.0
                for k in 0..<lhs.cols {
                    sum += lhs.data[r][k] * rhs.data[k][c]
                }
                out.data[r][c] = NumberFormatterHelper.cleanZero(sum)
            }
        }
        return out
    }

    public func transposed() -> MatrixValue {
        var out = MatrixValue(rows: cols, cols: rows)
        for r in 0..<rows {
            for c in 0..<cols {
                out.data[c][r] = data[r][c]
            }
        }
        return out
    }

    public func determinant() throws -> Double {
        guard rows == cols else { throw CalcError.dimensionError("Determinant requires square matrix") }
        let n = rows
        var m = data
        var det = 1.0
        for i in 0..<n {
            var pivot = i
            for r in (i + 1)..<n where abs(m[r][i]) > abs(m[pivot][i]) {
                pivot = r
            }
            if abs(m[pivot][i]) < 1e-12 { return 0.0 }
            if pivot != i {
                m.swapAt(i, pivot)
                det = -det
            }
            det *= m[i][i]
            for r in (i + 1)..<n {
                let factor = m[r][i] / m[i][i]
                for c in i..<n {
                    m[r][c] -= factor * m[i][c]
                }
            }
        }
        return NumberFormatterHelper.cleanZero(det)
    }

    public func inverted() throws -> MatrixValue {
        guard rows == cols else { throw CalcError.dimensionError("Inverse requires square matrix") }
        let n = rows
        var aug = (0..<n).map { r in
            data[r] + (0..<n).map { c in r == c ? 1.0 : 0.0 }
        }
        for col in 0..<n {
            var pivot = col
            for r in (col + 1)..<n where abs(aug[r][col]) > abs(aug[pivot][col]) {
                pivot = r
            }
            if abs(aug[pivot][col]) < 1e-12 {
                throw CalcError.mathError("Singular matrix (det = 0)")
            }
            if pivot != col { aug.swapAt(col, pivot) }
            let div = aug[col][col]
            for c in 0..<(2 * n) { aug[col][c] /= div }
            for r in 0..<n where r != col {
                let factor = aug[r][col]
                for c in 0..<(2 * n) {
                    aug[r][c] -= factor * aug[col][c]
                }
            }
        }
        let invData = aug.map { Array($0[n..<(2 * n)]).map { NumberFormatterHelper.cleanZero($0) } }
        return try MatrixValue(invData)
    }

    /// Reduced Row Echelon Form (TI-84 Plus `rref(A)`).
    public func rref() -> (matrix: MatrixValue, rank: Int) {
        var m = data
        let eps = 1e-11
        var lead = 0
        var rank = 0

        for r in 0..<rows {
            if lead >= cols { break }
            var i = r
            while abs(m[i][lead]) < eps {
                i += 1
                if i == rows {
                    i = r
                    lead += 1
                    if lead == cols {
                        let clean = m.map { $0.map { NumberFormatterHelper.cleanZero($0) } }
                        return ((try? MatrixValue(clean)) ?? self, rank)
                    }
                }
            }
            if i != r { m.swapAt(i, r) }
            let lv = m[r][lead]
            for c in 0..<cols { m[r][c] /= lv }
            for k in 0..<rows where k != r {
                let factor = m[k][lead]
                if abs(factor) > eps {
                    for c in 0..<cols { m[k][c] -= factor * m[r][c] }
                }
            }
            rank += 1
            lead += 1
        }
        let clean = m.map { $0.map { NumberFormatterHelper.cleanZero($0) } }
        return ((try? MatrixValue(clean)) ?? self, rank)
    }
}

// MARK: - Table Generator

public struct TableRow: Identifiable, Sendable {
    public let id: Int
    public let x: Double
    public let fx: Double?
    public let gx: Double?
}

public enum TableGenerator {
    public static func generate(
        fxExpr: String,
        gxExpr: String?,
        start: Double,
        end: Double,
        step: Double,
        angleUnit: AngleUnit = .deg,
        engine: MathEngine = MathEngine()
    ) throws -> [TableRow] {
        guard step > 0 else { throw CalcError.mathError("Step must be > 0") }
        guard end >= start else { throw CalcError.mathError("End must be ≥ Start") }
        let count = Int(floor((end - start) / step)) + 1
        guard count <= 200 else { throw CalcError.mathError("Too many table rows (max 200)") }

        var rows: [TableRow] = []
        for i in 0..<count {
            let x = NumberFormatterHelper.cleanZero(start + Double(i) * step)
            let ctx = EvalContext(angleUnit: angleUnit, complexMode: false, variables: ["x": ComplexNumber(x, 0)])
            let fxVal = try? engine.evaluateReal(fxExpr, context: ctx)
            let gxVal: Double?
            if let gx = gxExpr, !gx.trimmingCharacters(in: .whitespaces).isEmpty {
                gxVal = try? engine.evaluateReal(gx, context: ctx)
            } else {
                gxVal = nil
            }
            rows.append(TableRow(id: i, x: x, fx: fxVal, gx: gxVal))
        }
        return rows
    }
}

// MARK: - Base-N Calculator (32-bit signed)

public enum NumberBase: String, CaseIterable, Sendable {
    case dec = "DEC"
    case hex = "HEX"
    case bin = "BIN"
    case oct = "OCT"

    public var radix: Int {
        switch self {
        case .dec: return 10
        case .hex: return 16
        case .bin: return 2
        case .oct: return 8
        }
    }
}

public enum BaseNHelper {
    public static func parse(_ str: String, base: NumberBase) -> Int32? {
        let cleaned = str.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !cleaned.isEmpty else { return 0 }
        if base == .dec {
            return Int32(cleaned, radix: 10)
        }
        if let u = UInt32(cleaned, radix: base.radix) {
            return Int32(bitPattern: u)
        }
        return Int32(cleaned, radix: base.radix)
    }

    public static func format(_ value: Int32, base: NumberBase) -> String {
        switch base {
        case .dec:
            return String(value)
        case .hex:
            return String(UInt32(bitPattern: value), radix: 16).uppercased()
        case .bin:
            return String(UInt32(bitPattern: value), radix: 2)
        case .oct:
            return String(UInt32(bitPattern: value), radix: 8)
        }
    }
}
