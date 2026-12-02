import Foundation

// MARK: - 1. Probability Distributions (fx-880BTG DIST & TI-84 DISTR)

public enum DistributionType: String, CaseIterable, Identifiable, Sendable {
    case normalPD = "Normal PD"
    case normalCD = "Normal CD"
    case invNorm = "InvNorm"
    case binomialPD = "Binom PD"
    case binomialCD = "Binom CD"
    case poissonPD = "Poisson PD"
    case poissonCD = "Poisson CD"
    public var id: String { rawValue }
}

public enum DistributionEngine {
    public static func normalPD(x: Double, mean: Double, sd: Double) throws -> Double {
        guard sd > 0 else { throw CalcError.mathError("σ must be > 0") }
        let z = (x - mean) / sd
        return exp(-0.5 * z * z) / (sd * sqrt(2.0 * .pi))
    }

    public static func normalCDF(x: Double, mean: Double, sd: Double) throws -> Double {
        guard sd > 0 else { throw CalcError.mathError("σ must be > 0") }
        let z = (x - mean) / (sd * sqrt(2.0))
        return 0.5 * (1.0 + erf(z))
    }

    public static func normalCD(lower: Double, upper: Double, mean: Double, sd: Double) throws -> Double {
        guard sd > 0 else { throw CalcError.mathError("σ must be > 0") }
        let hi = try normalCDF(x: upper, mean: mean, sd: sd)
        let lo = try normalCDF(x: lower, mean: mean, sd: sd)
        return max(0.0, hi - lo)
    }

    /// Acklam's rational approximation for inverse standard normal CDF (error < 1.15e-9).
    public static func invNormal(area p: Double, mean: Double, sd: Double) throws -> Double {
        guard p > 0 && p < 1 && sd > 0 else {
            throw CalcError.mathError("Area must be in (0, 1) and σ > 0")
        }
        let a = [-3.969683028665376e+01,  2.209460984245205e+02,
                 -2.759285104469687e+02,  1.383577518672690e+02,
                 -3.066479806614716e+01,  2.506628277459239e+00]
        let b = [-5.447609879822406e+01,  1.615858368580409e+02,
                 -1.556989798598866e+02,  6.680131188771972e+01,
                 -1.328068155288572e+01]
        let c = [-7.784894002430293e-03, -3.223964580411365e-01,
                 -2.400758277161838e+00, -2.549732539343734e+00,
                  4.374664141464968e+00,  2.938163982698783e+00]
        let d = [ 7.784695709041462e-03,  3.224671290700398e-01,
                  2.445134137142996e+00,  3.754408661907416e+00]

        let pLow = 0.02425
        let pHigh = 1.0 - pLow
        let z: Double
        if p < pLow {
            let q = sqrt(-2.0 * log(p))
            z = (((((c[0]*q+c[1])*q+c[2])*q+c[3])*q+c[4])*q+c[5]) /
                ((((d[0]*q+d[1])*q+d[2])*q+d[3])*q+1.0)
        } else if p <= pHigh {
            let q = p - 0.5
            let r = q * q
            z = (((((a[0]*r+a[1])*r+a[2])*r+a[3])*r+a[4])*r+a[5])*q /
                (((((b[0]*r+b[1])*r+b[2])*r+b[3])*r+b[4])*r+1.0)
        } else {
            let q = sqrt(-2.0 * log(1.0 - p))
            z = -(((((c[0]*q+c[1])*q+c[2])*q+c[3])*q+c[4])*q+c[5]) /
                 ((((d[0]*q+d[1])*q+d[2])*q+d[3])*q+1.0)
        }
        return mean + z * sd
    }

    public static func binomialPD(k: Int, n: Int, p: Double) throws -> Double {
        guard n >= 0, k >= 0, k <= n, p >= 0, p <= 1 else {
            throw CalcError.mathError("Binomial domain: 0 ≤ k ≤ n, 0 ≤ p ≤ 1")
        }
        if p == 0 { return k == 0 ? 1.0 : 0.0 }
        if p == 1 { return k == n ? 1.0 : 0.0 }
        let logComb = lgamma(Double(n + 1)) - lgamma(Double(k + 1)) - lgamma(Double(n - k + 1))
        return exp(logComb + Double(k) * log(p) + Double(n - k) * log(1.0 - p))
    }

    public static func binomialCD(k: Int, n: Int, p: Double) throws -> Double {
        guard n >= 0, k >= 0, k <= n, p >= 0, p <= 1 else {
            throw CalcError.mathError("Binomial domain: 0 ≤ k ≤ n, 0 ≤ p ≤ 1")
        }
        var sum = 0.0
        for i in 0...k {
            sum += try binomialPD(k: i, n: n, p: p)
        }
        return min(1.0, sum)
    }

    public static func poissonPD(k: Int, lambda: Double) throws -> Double {
        guard k >= 0 && lambda > 0 else {
            throw CalcError.mathError("Poisson domain: k ≥ 0, λ > 0")
        }
        return exp(Double(k) * log(lambda) - lambda - lgamma(Double(k + 1)))
    }

    public static func poissonCD(k: Int, lambda: Double) throws -> Double {
        guard k >= 0 && lambda > 0 else {
            throw CalcError.mathError("Poisson domain: k ≥ 0, λ > 0")
        }
        var sum = 0.0
        for i in 0...k {
            sum += try poissonPD(k: i, lambda: lambda)
        }
        return min(1.0, sum)
    }
}

// MARK: - 2. Ratio Solver (fx-880BTG RATIO)

public enum RatioSolver {
    /// Solves A : B = X : D  => X = A * D / B
    public static func solveLeft(a: Double, b: Double, d: Double) throws -> Double {
        guard abs(b) > 1e-14 else { throw CalcError.mathError("Division by zero (B = 0)") }
        return NumberFormatterHelper.cleanZero(a * d / b)
    }

    /// Solves A : B = C : X  => X = B * C / A
    public static func solveRight(a: Double, b: Double, c: Double) throws -> Double {
        guard abs(a) > 1e-14 else { throw CalcError.mathError("Division by zero (A = 0)") }
        return NumberFormatterHelper.cleanZero(b * c / a)
    }
}

// MARK: - 3. Math Box Simulator (fx-880BTG Dice Roll & Coin Toss)

public struct MathBoxSummary: Sendable {
    public let trials: Int
    public let counts: [(label: String, count: Int, percent: Double)]
    public let lastSample: String
}

public enum MathBoxSimulator {
    public static func rollDice(numDice: Int, trials: Int) -> MathBoxSummary {
        let dice = max(1, min(3, numDice))
        let n = max(1, min(10_000, trials))
        var freq: [Int: Int] = [:]
        var lastRoll: [Int] = []
        for _ in 0..<n {
            var sum = 0
            var cur: [Int] = []
            for _ in 0..<dice {
                let r = Int.random(in: 1...6)
                sum += r
                cur.append(r)
            }
            freq[sum, default: 0] += 1
            lastRoll = cur
        }
        let minS = dice
        let maxS = dice * 6
        let rows = (minS...maxS).map { s -> (String, Int, Double) in
            let c = freq[s, default: 0]
            return ("Sum \(s)", c, Double(c) * 100.0 / Double(n))
        }
        return MathBoxSummary(
            trials: n,
            counts: rows,
            lastSample: lastRoll.map(String.init).joined(separator: " + ")
        )
    }

    public static func tossCoins(numCoins: Int, trials: Int) -> MathBoxSummary {
        let coins = max(1, min(3, numCoins))
        let n = max(1, min(10_000, trials))
        var headCounts: [Int: Int] = [:]
        var lastToss: [String] = []
        for _ in 0..<n {
            var h = 0
            var cur: [String] = []
            for _ in 0..<coins {
                if Bool.random() { h += 1; cur.append("H") } else { cur.append("T") }
            }
            headCounts[h, default: 0] += 1
            lastToss = cur
        }
        let rows = (0...coins).map { h -> (String, Int, Double) in
            let c = headCounts[h, default: 0]
            return ("\(h) Heads", c, Double(c) * 100.0 / Double(n))
        }
        return MathBoxSummary(
            trials: n,
            counts: rows,
            lastSample: lastToss.joined(separator: " ")
        )
    }
}

// MARK: - 4. Mini Spreadsheet Engine (fx-880BTG Spreadsheet A1..C8)

public enum SpreadsheetEngine {
    /// Evaluates a grid of raw strings (e.g. "10", "=A1+B1", "=SUM(A1:A4)", "=MEAN(A1:A4)").
    public static func evaluate(grid: [[String]], engine: MathEngine = MathEngine()) -> [[Double?]] {
        let rows = grid.count
        let cols = grid.first?.count ?? 0
        var cache: [[Double?]] = Array(repeating: Array(repeating: nil, count: cols), count: rows)
        var evaluated: [[Bool]] = Array(repeating: Array(repeating: false, count: cols), count: rows)
        var visiting: Set<String> = []

        func parseCellRef(_ ref: String) -> (Int, Int)? {
            let up = ref.uppercased()
            guard up.count >= 2, let colChar = up.first,
                  let colAscii = colChar.asciiValue, colAscii >= 65 && colAscii <= 67,
                  let rowNum = Int(up.dropFirst()), rowNum >= 1 && rowNum <= rows else {
                return nil
            }
            let c = Int(colAscii - 65)
            let r = rowNum - 1
            guard c < cols else { return nil }
            return (r, c)
        }

        func evalCell(_ r: Int, _ c: Int) -> Double? {
            if evaluated[r][c] { return cache[r][c] }
            let key = "\(r)_\(c)"
            if visiting.contains(key) { return nil } // cycle guard
            visiting.insert(key)
            defer {
                visiting.remove(key)
                evaluated[r][c] = true
            }

            let raw = grid[r][c].trimmingCharacters(in: .whitespacesAndNewlines)
            if raw.isEmpty { return nil }

            if !raw.hasPrefix("=") {
                cache[r][c] = try? engine.evaluateReal(raw)
                return cache[r][c]
            }

            var formula = String(raw.dropFirst()).trimmingCharacters(in: .whitespaces).uppercased()

            // Expand SUM(A1:A5) and MEAN(A1:A5)
            for fn in ["SUM", "MEAN"] {
                while let rangeStart = formula.range(of: "\(fn)(") {
                    guard let closeIdx = formula[rangeStart.upperBound...].firstIndex(of: ")") else { break }
                    let inner = String(formula[rangeStart.upperBound..<closeIdx])
                    let parts = inner.split(separator: ":").map { String($0).trimmingCharacters(in: .whitespaces) }
                    var vals: [Double] = []
                    if parts.count == 2, let p1 = parseCellRef(parts[0]), let p2 = parseCellRef(parts[1]) {
                        for rr in min(p1.0, p2.0)...max(p1.0, p2.0) {
                            for cc in min(p1.1, p2.1)...max(p1.1, p2.1) {
                                if let v = evalCell(rr, cc) { vals.append(v) }
                            }
                        }
                    }
                    let replacementVal: Double
                    if fn == "SUM" {
                        replacementVal = vals.reduce(0, +)
                    } else {
                        replacementVal = vals.isEmpty ? 0.0 : vals.reduce(0, +) / Double(vals.count)
                    }
                    formula.replaceSubrange(rangeStart.lowerBound...closeIdx, with: "(\(replacementVal))")
                }
            }

            // Replace cell references A1..C8 with their evaluated values
            let cellRegex = try? NSRegularExpression(pattern: "\\b([A-C][1-8])\\b")
            if let regex = cellRegex {
                let ns = formula as NSString
                let matches = regex.matches(in: formula, range: NSRange(location: 0, length: ns.length))
                var replaced = formula
                for m in matches.reversed() {
                    let token = ns.substring(with: m.range)
                    if let (rr, cc) = parseCellRef(token), let v = evalCell(rr, cc),
                       let swiftRange = Range(m.range, in: replaced) {
                        replaced.replaceSubrange(swiftRange, with: "(\(v))")
                    }
                }
                formula = replaced
            }

            cache[r][c] = try? engine.evaluateReal(formula)
            return cache[r][c]
        }

        for r in 0..<rows {
            for c in 0..<cols {
                _ = evalCell(r, c)
            }
        }
        return cache
    }
}

// MARK: - 5. TVM Financial Solver (TI-84 Plus Chapter 14)

public enum TVMTarget: String, CaseIterable, Identifiable, Sendable {
    case n = "N (Periods)"
    case interest = "I% (Annual)"
    case pv = "PV (Present)"
    case pmt = "PMT (Payment)"
    case fv = "FV (Future)"
    public var id: String { rawValue }
}

public enum TVMSolver {
    /// Standard TVM equation: PV*(1+r)^n + PMT*((1+r)^n - 1)/r + FV = 0, where r = (I% / 100) / py.
    public static func solve(
        target: TVMTarget,
        n: Double,
        annualRatePercent: Double,
        pv: Double,
        pmt: Double,
        fv: Double,
        paymentsPerYear py: Double = 12.0
    ) throws -> Double {
        guard py > 0 else { throw CalcError.mathError("P/Y must be > 0") }
        let r = (annualRatePercent / 100.0) / py

        switch target {
        case .fv:
            if abs(r) < 1e-12 {
                return NumberFormatterHelper.cleanZero(-(pv + pmt * n))
            }
            let factor = pow(1.0 + r, n)
            return NumberFormatterHelper.cleanZero(-(pv * factor + pmt * (factor - 1.0) / r))

        case .pv:
            if abs(r) < 1e-12 {
                return NumberFormatterHelper.cleanZero(-(fv + pmt * n))
            }
            let factor = pow(1.0 + r, n)
            return NumberFormatterHelper.cleanZero(-(fv + pmt * (factor - 1.0) / r) / factor)

        case .pmt:
            guard abs(n) > 1e-12 else { throw CalcError.mathError("N cannot be 0") }
            if abs(r) < 1e-12 {
                return NumberFormatterHelper.cleanZero(-(pv + fv) / n)
            }
            let factor = pow(1.0 + r, n)
            return NumberFormatterHelper.cleanZero(-(pv * factor + fv) * r / (factor - 1.0))

        case .n:
            if abs(r) < 1e-12 {
                guard abs(pmt) > 1e-12 else { throw CalcError.mathError("Cannot solve N when I%=0 and PMT=0") }
                return NumberFormatterHelper.cleanZero(-(pv + fv) / pmt)
            }
            let num = pmt - fv * r
            let den = pmt + pv * r
            guard num * den > 0 else { throw CalcError.mathError("No valid N solution") }
            return NumberFormatterHelper.cleanZero(log(num / den) / log(1.0 + r))

        case .interest:
            // Solve for periodic rate r via Newton-Raphson
            func f(_ rate: Double) -> Double {
                if abs(rate) < 1e-11 { return pv + pmt * n + fv }
                let fac = pow(1.0 + rate, n)
                return pv * fac + pmt * (fac - 1.0) / rate + fv
            }
            var rate = 0.005
            for _ in 0..<80 {
                let y = f(rate)
                if abs(y) < 1e-9 { return NumberFormatterHelper.cleanZero(rate * py * 100.0) }
                let h = 1e-6
                let dy = (f(rate + h) - f(rate - h)) / (2.0 * h)
                guard abs(dy) > 1e-14 else { break }
                let next = rate - y / dy
                if !next.isFinite || next <= -0.99 { break }
                rate = next
            }
            if abs(f(rate)) < 1e-5 {
                return NumberFormatterHelper.cleanZero(rate * py * 100.0)
            }
            throw CalcError.mathError("Can't converge I%")
        }
    }
}
