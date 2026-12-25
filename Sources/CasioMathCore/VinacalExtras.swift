import Foundation

// MARK: - 1. Vector Calculator (2D / 3D)

public struct VectorValue: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var z: Double
    public var is3D: Bool

    public init(x: Double, y: Double, z: Double = 0, is3D: Bool = true) {
        self.x = x; self.y = y; self.z = is3D ? z : 0; self.is3D = is3D
    }

    public var magnitude: Double {
        sqrt(x * x + y * y + (is3D ? z * z : 0))
    }

    public static func + (l: VectorValue, r: VectorValue) -> VectorValue {
        VectorValue(x: l.x + r.x, y: l.y + r.y, z: l.z + r.z, is3D: l.is3D || r.is3D)
    }

    public static func - (l: VectorValue, r: VectorValue) -> VectorValue {
        VectorValue(x: l.x - r.x, y: l.y - r.y, z: l.z - r.z, is3D: l.is3D || r.is3D)
    }

    public static func dot(_ l: VectorValue, _ r: VectorValue) -> Double {
        NumberFormatterHelper.cleanZero(l.x * r.x + l.y * r.y + (l.is3D && r.is3D ? l.z * r.z : 0))
    }

    public static func cross(_ l: VectorValue, _ r: VectorValue) -> VectorValue {
        VectorValue(
            x: NumberFormatterHelper.cleanZero(l.y * r.z - l.z * r.y),
            y: NumberFormatterHelper.cleanZero(l.z * r.x - l.x * r.z),
            z: NumberFormatterHelper.cleanZero(l.x * r.y - l.y * r.x),
            is3D: true
        )
    }

    public static func angle(_ l: VectorValue, _ r: VectorValue, unit: AngleUnit) throws -> Double {
        let m = l.magnitude * r.magnitude
        guard m > 1e-14 else { throw CalcError.mathError("Zero vector has no angle") }
        let cosT = max(-1.0, min(1.0, dot(l, r) / m))
        return unit.fromRadians(acos(cosT))
    }

    public func formatted(mode: ResultDisplayFormat) -> String {
        let fx = NumberFormatterHelper.format(x, mode: mode)
        let fy = NumberFormatterHelper.format(y, mode: mode)
        if is3D {
            let fz = NumberFormatterHelper.format(z, mode: mode)
            return "[ \(fx),  \(fy),  \(fz) ]"
        }
        return "[ \(fx),  \(fy) ]"
    }
}

// MARK: - 2. Inequality Solver (Degree 2 & Degree 3)

public enum InequalitySign: String, CaseIterable, Identifiable, Sendable {
    case gt = ">"
    case lt = "<"
    case ge = "≥"
    case le = "≤"
    public var id: String { rawValue }
}

public enum InequalitySolver {
    /// Solves polynomial P(x) <sign> 0 for degree 2 or 3.
    public static func solve(
        coefficients: [Double],
        sign: InequalitySign,
        format: ResultDisplayFormat = .standard
    ) throws -> String {
        let sol = try EquationSolver.solvePolynomial(coefficients: coefficients)
        let realRoots = sol.roots
            .filter { $0.isReal }
            .map { NumberFormatterHelper.cleanZero($0.re) }
            .sorted()

        // Deduplicate near-equal roots
        var uniqueRoots: [Double] = []
        for r in realRoots {
            if let last = uniqueRoots.last, abs(r - last) < 1e-7 { continue }
            uniqueRoots.append(r)
        }

        func evalPoly(_ x: Double) -> Double {
            var acc = 0.0
            for c in coefficients { acc = acc * x + c }
            return acc
        }

        func satisfies(_ val: Double) -> Bool {
            switch sign {
            case .gt: return val > 1e-11
            case .lt: return val < -1e-11
            case .ge: return val >= -1e-11
            case .le: return val <= 1e-11
            }
        }

        let inclusive = (sign == .ge || sign == .le)
        let sym = inclusive ? "≤" : "<"

        if uniqueRoots.isEmpty {
            return satisfies(evalPoly(0)) ? "All Real Numbers" : "No Solution"
        }

        // Build test points in each open interval (-inf, r0), (r0, r1), ..., (rn, +inf)
        var intervals: [(lo: Double?, hi: Double?)] = []
        let count = uniqueRoots.count
        for i in 0...count {
            let testX: Double
            let lo: Double? = i == 0 ? nil : uniqueRoots[i - 1]
            let hi: Double? = i == count ? nil : uniqueRoots[i]
            if let l = lo, let h = hi {
                testX = 0.5 * (l + h)
            } else if let h = hi {
                testX = h - 1.0
            } else if let l = lo {
                testX = l + 1.0
            } else {
                testX = 0.0
            }
            if satisfies(evalPoly(testX)) {
                intervals.append((lo, hi))
            }
        }

        // Merge adjacent intervals if inclusive (e.g. (-inf, 2] U [2, +inf) -> All Real Numbers)
        if inclusive && intervals.count >= 2 {
            var merged: [(lo: Double?, hi: Double?)] = [intervals[0]]
            for item in intervals.dropFirst() {
                if let prevHi = merged[merged.count - 1].hi, let curLo = item.lo, abs(prevHi - curLo) < 1e-7 {
                    merged[merged.count - 1].hi = item.hi
                } else {
                    merged.append(item)
                }
            }
            intervals = merged
        }

        if intervals.count == 1 && intervals[0].lo == nil && intervals[0].hi == nil {
            return "All Real Numbers"
        }

        var parts: [String] = intervals.map { iv in
            switch (iv.lo, iv.hi) {
            case (nil, let h?):
                return "x \(sym) \(NumberFormatterHelper.format(h, mode: format))"
            case (let l?, nil):
                return "\(NumberFormatterHelper.format(l, mode: format)) \(sym) x"
            case (let l?, let h?):
                return "\(NumberFormatterHelper.format(l, mode: format)) \(sym) x \(sym) \(NumberFormatterHelper.format(h, mode: format))"
            default:
                return "All Real Numbers"
            }
        }

        // Check isolated roots when inclusive (e.g., (x-2)^2 <= 0 -> x = 2)
        if inclusive {
            for r in uniqueRoots {
                let covered = intervals.contains { iv in
                    let okLo = iv.lo.map { r >= $0 - 1e-7 } ?? true
                    let okHi = iv.hi.map { r <= $0 + 1e-7 } ?? true
                    return okLo && okHi
                }
                if !covered {
                    parts.append("x = \(NumberFormatterHelper.format(r, mode: format))")
                }
            }
        }

        return parts.isEmpty ? "No Solution" : parts.joined(separator: ",  ")
    }
}

// MARK: - 3. Limit Solver (Vinacal 570ES PLUS II Signature Feature)

public enum LimitDirection: String, CaseIterable, Identifiable, Sendable {
    case both = "x → a"
    case right = "x → a⁺"
    case left = "x → a⁻"
    case posInf = "x → +∞"
    case negInf = "x → −∞"
    public var id: String { rawValue }
}

public enum LimitSolver {
    public static func evaluate(
        expression: String,
        target: Double,
        direction: LimitDirection,
        angleUnit: AngleUnit = .rad,
        format: ResultDisplayFormat = .standard,
        engine: MathEngine = MathEngine()
    ) throws -> String {
        let trimmed = expression.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw CalcError.syntaxError("Empty expression") }

        func f(_ x: Double) -> Double? {
            let ctx = EvalContext(angleUnit: angleUnit, complexMode: false, variables: ["x": ComplexNumber(x, 0)])
            guard let v = try? engine.evaluateReal(trimmed, context: ctx), v.isFinite else { return nil }
            return v
        }

        func oneSided(sign: Double) -> String? {
            let hs = [1e-3, 1e-4, 1e-5, 1e-6, 1e-7, 1e-8]
            let vals = hs.compactMap { f(target + sign * $0) }
            guard vals.count >= 3 else { return nil }
            let last = vals[vals.count - 1]
            let prev = vals[vals.count - 2]
            if abs(last) > 1e7 && abs(last) > abs(prev) * 2.5 {
                return last > 0 ? "+∞" : "−∞"
            }
            if abs(last - prev) < 1e-4 * max(1.0, abs(last)) {
                return NumberFormatterHelper.format(last, mode: format)
            }
            return nil
        }

        func atInfinity(sign: Double) -> String {
            let xs = [1e3, 1e4, 1e5, 1e6, 1e7].map { $0 * sign }
            let vals = xs.compactMap { f($0) }
            guard vals.count >= 3 else { return "Undefined / DNE" }
            let last = vals[vals.count - 1]
            let prev = vals[vals.count - 2]
            if abs(last) > 1e7 && abs(last) > abs(prev) * 2.0 {
                return last > 0 ? "+∞" : "−∞"
            }
            if abs(last - prev) < 1e-4 * max(1.0, abs(last)) {
                // Richardson extrapolation for O(1/x) convergence across 10x step
                let extrap = (10.0 * last - prev) / 9.0
                return abs(extrap) < 1e-3 * abs(vals[0]) ? "0" : NumberFormatterHelper.format(extrap, mode: format)
            }
            return "Does Not Exist"
        }

        switch direction {
        case .right:
            return oneSided(sign: 1.0) ?? "Does Not Exist"
        case .left:
            return oneSided(sign: -1.0) ?? "Does Not Exist"
        case .both:
            guard let r = oneSided(sign: 1.0), let l = oneSided(sign: -1.0) else {
                return "Does Not Exist"
            }
            if r == l { return r }
            // Check numerical closeness
            if let rv = try? engine.evaluateReal(r), let lv = try? engine.evaluateReal(l), abs(rv - lv) < 1e-4 {
                return NumberFormatterHelper.format(0.5 * (rv + lv), mode: format)
            }
            return "DNE (L=\(l), R=\(r))"
        case .posInf:
            return atInfinity(sign: 1.0)
        case .negInf:
            return atInfinity(sign: -1.0)
        }
    }
}

// MARK: - 4. Statistics (1-Var & 2-Var Linear Regression)

public struct OneVarStats: Sendable {
    public let n: Int
    public let sumX: Double
    public let sumX2: Double
    public let mean: Double
    public let popStdDev: Double   // σx
    public let sampleStdDev: Double // sx
    public let minVal: Double
    public let maxVal: Double
}

public struct LinearRegStats: Sendable {
    public let a: Double // intercept (y = a + bx)
    public let b: Double // slope
    public let r: Double // correlation coefficient
    public let r2: Double
}

public enum StatisticsEngine {
    public static func oneVar(_ xs: [Double]) throws -> OneVarStats {
        guard !xs.isEmpty else { throw CalcError.mathError("No data points") }
        let n = xs.count
        let sumX = xs.reduce(0, +)
        let sumX2 = xs.reduce(0) { $0 + $1 * $1 }
        let mean = sumX / Double(n)
        let sqDiff = xs.reduce(0) { $0 + ($1 - mean) * ($1 - mean) }
        let popStd = sqrt(sqDiff / Double(n))
        let sampStd = n > 1 ? sqrt(sqDiff / Double(n - 1)) : 0.0
        return OneVarStats(
            n: n,
            sumX: sumX,
            sumX2: sumX2,
            mean: mean,
            popStdDev: popStd,
            sampleStdDev: sampStd,
            minVal: xs.min() ?? 0,
            maxVal: xs.max() ?? 0
        )
    }

    public static func linearRegression(xs: [Double], ys: [Double]) throws -> LinearRegStats {
        guard xs.count == ys.count && xs.count >= 2 else {
            throw CalcError.mathError("Need ≥ 2 (x, y) pairs")
        }
        let n = Double(xs.count)
        let sx = xs.reduce(0, +)
        let sy = ys.reduce(0, +)
        let sxx = xs.reduce(0) { $0 + $1 * $1 }
        let syy = ys.reduce(0) { $0 + $1 * $1 }
        let sxy = zip(xs, ys).reduce(0) { $0 + $1.0 * $1.1 }

        let denomX = n * sxx - sx * sx
        guard abs(denomX) > 1e-14 else { throw CalcError.mathError("Vertical data (variance X = 0)") }
        let b = (n * sxy - sx * sy) / denomX
        let a = (sy - b * sx) / n
        let denomY = n * syy - sy * sy
        let r = denomY > 1e-14 ? (n * sxy - sx * sy) / sqrt(denomX * denomY) : 0.0
        return LinearRegStats(
            a: NumberFormatterHelper.cleanZero(a),
            b: NumberFormatterHelper.cleanZero(b),
            r: NumberFormatterHelper.cleanZero(r),
            r2: NumberFormatterHelper.cleanZero(r * r)
        )
    }
}

// MARK: - 5. Number Theory (FACT, Quotient-Remainder ÷R, Recurring Decimal)

public enum NumberTheoryHelper {
    public static func primeFactorize(_ raw: Int64) -> String {
        if raw == 0 || raw == 1 || raw == -1 { return "\(raw)" }
        let neg = raw < 0
        var n = abs(raw)
        var factors: [(Int64, Int)] = []

        var d: Int64 = 2
        while d * d <= n {
            var count = 0
            while n % d == 0 {
                n /= d
                count += 1
            }
            if count > 0 { factors.append((d, count)) }
            d += (d == 2 ? 1 : 2)
            if d > 10_000_000 { break }
        }
        if n > 1 { factors.append((n, 1)) }

        let rendered = factors.map { base, exp -> String in
            exp == 1 ? "\(base)" : "\(base)\(superscriptInt(exp))"
        }.joined(separator: "×")

        return neg ? "-\(rendered)" : rendered
    }

    public static func quotientRemainder(_ a: Int64, _ b: Int64) throws -> (q: Int64, r: Int64) {
        guard b != 0 else { throw CalcError.mathError("Division by zero") }
        let q = a / b
        let r = a % b
        return (q, r)
    }

    /// Formats a rational number as recurring decimal if it repeats (e.g. 1/3 -> 0.(3)).
    public static func recurringDecimal(_ value: Double) -> String? {
        guard let rat = Rational.approximate(value, maxDenominator: 1000, tolerance: 1e-10), rat.den > 1 else {
            return nil
        }
        let sign = rat.num < 0 ? "-" : ""
        let a = abs(rat.num)
        let b = rat.den
        let whole = a / b
        var rem = a % b
        if rem == 0 { return "\(sign)\(whole)" }

        var seen: [Int64: Int] = [:]
        var digits: [Character] = []
        while rem != 0 && digits.count < 24 {
            if let repeatStart = seen[rem] {
                let nonRep = String(digits[..<repeatStart])
                let rep = String(digits[repeatStart...])
                return "\(sign)\(whole).\(nonRep)(\(rep))"
            }
            seen[rem] = digits.count
            rem *= 10
            let q = rem / b
            digits.append(Character("\(q)"))
            rem %= b
        }
        return "\(sign)\(whole).\(String(digits))"
    }

    private static func superscriptInt(_ n: Int) -> String {
        let map: [Character: Character] = [
            "0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴",
            "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹"
        ]
        return String(String(n).map { map[$0] ?? $0 })
    }
}

// MARK: - 6. VERIFY Mode (TRUE / FALSE Comparison)

public enum VerifyOperator: String, CaseIterable, Identifiable, Sendable {
    case eq = "="
    case neq = "≠"
    case gt = ">"
    case lt = "<"
    case ge = "≥"
    case le = "≤"
    public var id: String { rawValue }
}

public enum VerifyEngine {
    public static func evaluate(
        lhs: String,
        op: VerifyOperator,
        rhs: String,
        angleUnit: AngleUnit = .deg,
        variables: [String: ComplexNumber] = [:],
        engine: MathEngine = MathEngine()
    ) throws -> Bool {
        let ctx = EvalContext(angleUnit: angleUnit, complexMode: false, variables: variables)
        let a = try engine.evaluateReal(lhs, context: ctx)
        let b = try engine.evaluateReal(rhs, context: ctx)
        let eps = 1e-10 * max(1.0, max(abs(a), abs(b)))
        switch op {
        case .eq: return abs(a - b) <= eps
        case .neq: return abs(a - b) > eps
        case .gt: return a > b + eps
        case .lt: return a < b - eps
        case .ge: return a >= b - eps
        case .le: return a <= b + eps
        }
    }
}

// MARK: - 7. Scientific Constants (SHIFT 7 — CONST) & Unit Conversions (SHIFT 8 — CONV)

public struct ScientificConstant: Identifiable, Sendable {
    public let id: String
    public let code: String
    public let symbol: String
    public let name: String
    public let value: String
    public let unit: String
}

public struct UnitConversionItem: Identifiable, Sendable {
    public let id: String
    public let code: String
    public let label: String
    public let convert: @Sendable (Double) -> Double
}

public enum VinacalCatalogData {
    public static let constants: [ScientificConstant] = [
        .init(id: "01", code: "01", symbol: "mₚ", name: "Proton mass", value: "1.67262192369E-27", unit: "kg"),
        .init(id: "02", code: "02", symbol: "mₙ", name: "Neutron mass", value: "1.67492749804E-27", unit: "kg"),
        .init(id: "03", code: "03", symbol: "mₑ", name: "Electron mass", value: "9.1093837015E-31", unit: "kg"),
        .init(id: "06", code: "06", symbol: "h", name: "Planck constant", value: "6.62607015E-34", unit: "J·s"),
        .init(id: "07", code: "07", symbol: "ℏ", name: "Reduced Planck", value: "1.054571817E-34", unit: "J·s"),
        .init(id: "23", code: "23", symbol: "e", name: "Elementary charge", value: "1.602176634E-19", unit: "C"),
        .init(id: "24", code: "24", symbol: "Nₐ", name: "Avogadro constant", value: "6.02214076E23", unit: "mol⁻¹"),
        .init(id: "25", code: "25", symbol: "k", name: "Boltzmann constant", value: "1.380649E-23", unit: "J/K"),
        .init(id: "27", code: "27", symbol: "R", name: "Molar gas constant", value: "8.314462618", unit: "J/(mol·K)"),
        .init(id: "28", code: "28", symbol: "c₀", name: "Speed of light", value: "299792458", unit: "m/s"),
        .init(id: "32", code: "32", symbol: "ε₀", name: "Vacuum permittivity", value: "8.8541878128E-12", unit: "F/m"),
        .init(id: "33", code: "33", symbol: "μ₀", name: "Vacuum permeability", value: "1.25663706212E-6", unit: "N/A²"),
        .init(id: "35", code: "35", symbol: "g", name: "Standard gravity", value: "9.80665", unit: "m/s²"),
        .init(id: "39", code: "39", symbol: "G", name: "Gravitational const", value: "6.67430E-11", unit: "m³/(kg·s²)"),
        .init(id: "40", code: "40", symbol: "atm", name: "Standard atmosphere", value: "101325", unit: "Pa")
    ]

    public static let conversions: [UnitConversionItem] = [
        .init(id: "01", code: "01", label: "in → cm") { $0 * 2.54 },
        .init(id: "02", code: "02", label: "cm → in") { $0 / 2.54 },
        .init(id: "03", code: "03", label: "ft → m") { $0 * 0.3048 },
        .init(id: "04", code: "04", label: "m → ft") { $0 / 0.3048 },
        .init(id: "07", code: "07", label: "mile → km") { $0 * 1.609344 },
        .init(id: "08", code: "08", label: "km → mile") { $0 / 1.609344 },
        .init(id: "19", code: "19", label: "km/h → m/s") { $0 / 3.6 },
        .init(id: "20", code: "20", label: "m/s → km/h") { $0 * 3.6 },
        .init(id: "23", code: "23", label: "lb → kg") { $0 * 0.45359237 },
        .init(id: "24", code: "24", label: "kg → lb") { $0 / 0.45359237 },
        .init(id: "25", code: "25", label: "atm → Pa") { $0 * 101325.0 },
        .init(id: "26", code: "26", label: "Pa → atm") { $0 / 101325.0 },
        .init(id: "37", code: "37", label: "°F → °C") { ($0 - 32.0) * 5.0 / 9.0 },
        .init(id: "38", code: "38", label: "°C → °F") { $0 * 9.0 / 5.0 + 32.0 },
        .init(id: "39", code: "39", label: "J → cal") { $0 / 4.184 },
        .init(id: "40", code: "40", label: "cal → J") { $0 * 4.184 }
    ]
}
