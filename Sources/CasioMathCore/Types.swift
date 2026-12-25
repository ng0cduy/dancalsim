import Foundation

public enum AngleUnit: String, CaseIterable, Sendable, Codable {
    case deg = "D"
    case rad = "R"
    case grad = "G"

    public var label: String {
        switch self {
        case .deg: return "Degree"
        case .rad: return "Radian"
        case .grad: return "Gradian"
        }
    }

    public func toRadians(_ value: Double) -> Double {
        switch self {
        case .deg: return value * .pi / 180.0
        case .rad: return value
        case .grad: return value * .pi / 200.0
        }
    }

    public func fromRadians(_ radians: Double) -> Double {
        switch self {
        case .deg: return radians * 180.0 / .pi
        case .rad: return radians
        case .grad: return radians * 200.0 / .pi
        }
    }
}

public enum ResultDisplayFormat: String, CaseIterable, Sendable {
    case standard = "Standard"
    case decimal = "Decimal"
    case improperFraction = "a/b"
    case mixedFraction = "a b/c"
    case scientific = "SCI"
    case engineering = "ENG"
}

public enum CalcError: Error, LocalizedError, Equatable, Sendable {
    case syntaxError(String)
    case mathError(String)
    case dimensionError(String)
    case stackError

    public var errorDescription: String? {
        switch self {
        case .syntaxError(let msg): return "Syntax ERROR: \(msg)"
        case .mathError(let msg): return "Math ERROR: \(msg)"
        case .dimensionError(let msg): return "Dimension ERROR: \(msg)"
        case .stackError: return "Stack ERROR"
        }
    }

    public var shortTitle: String {
        switch self {
        case .syntaxError: return "Syntax ERROR"
        case .mathError: return "Math ERROR"
        case .dimensionError: return "Dimension ERROR"
        case .stackError: return "Stack ERROR"
        }
    }
}

public struct Rational: Equatable, Sendable {
    public let num: Int64
    public let den: Int64

    public init(_ num: Int64, _ den: Int64 = 1) {
        guard den != 0 else {
            self.num = 0
            self.den = 1
            return
        }
        let sign: Int64 = den < 0 ? -1 : 1
        let a = num * sign
        let b = abs(den)
        let g = Self.gcd(abs(a), b)
        self.num = a / g
        self.den = b / g
    }

    public static func gcd(_ a: Int64, _ b: Int64) -> Int64 {
        var x = a
        var y = b
        while y != 0 {
            let t = x % y
            x = y
            y = t
        }
        return max(1, x)
    }

    public static func approximate(_ value: Double, maxDenominator: Int64 = 10_000, tolerance: Double = 1e-10) -> Rational? {
        guard value.isFinite, abs(value) < 1e12 else { return nil }
        if abs(value) >= 1e10 && value != value.rounded() { return nil }
        let sign: Int64 = value < 0 ? -1 : 1
        let x = abs(value)

        var h1: Int64 = 1, h2: Int64 = 0
        var k1: Int64 = 0, k2: Int64 = 1
        var b = x

        for _ in 0..<64 {
            let a = Int64(floor(b))
            let (hMul, hOv1) = a.multipliedReportingOverflow(by: h1)
            let (h, hOv2) = hMul.addingReportingOverflow(h2)
            let (kMul, kOv1) = a.multipliedReportingOverflow(by: k1)
            let (k, kOv2) = kMul.addingReportingOverflow(k2)
            if hOv1 || hOv2 || kOv1 || kOv2 || k > maxDenominator {
                break
            }
            h2 = h1; h1 = h
            k2 = k1; k1 = k
            let approx = Double(h1) / Double(k1)
            if abs(x - approx) <= tolerance * max(1.0, x) {
                return Rational(sign * h1, k1)
            }
            let rem = b - Double(a)
            if rem < 1e-12 { break }
            b = 1.0 / rem
        }

        if k1 > 0 && k1 <= maxDenominator {
            let approx = Double(h1) / Double(k1)
            if abs(x - approx) <= tolerance * max(1.0, x) {
                return Rational(sign * h1, k1)
            }
        }
        return nil
    }
}

public enum NumberFormatterHelper {
    public static func cleanZero(_ v: Double) -> Double {
        abs(v) < 1e-13 ? 0.0 : v
    }

    public static func formatDecimal(_ raw: Double, maxDigits: Int = 10) -> String {
        let v = cleanZero(raw)
        if v.isNaN { return "NaN" }
        if v.isInfinite { return v > 0 ? "∞" : "-∞" }
        if v == 0 { return "0" }

        let absV = abs(v)
        if absV >= 1e10 || absV < 1e-4 {
            return formatScientific(v, sigDigits: maxDigits)
        }

        let rounded = (v * 1e10).rounded() / 1e10
        if abs(rounded - rounded.rounded()) < 1e-11 && abs(rounded) < 1e12 {
            return String(Int64(rounded.rounded()))
        }

        let str = String(format: "%.\(maxDigits)g", v)
        if str.contains("e") || str.contains("E") {
            return formatScientific(v, sigDigits: maxDigits)
        }
        return trimTrailingZeros(str)
    }

    public static func formatScientific(_ v: Double, sigDigits: Int = 9) -> String {
        if v == 0 { return "0" }
        let parts = String(format: "%.\(max(1, sigDigits - 1))e", v).components(separatedBy: "e")
        return "\(trimTrailingZeros(parts[0]))×10^\(Int(parts[1]) ?? 0)"
    }

    public static func formatEngineering(_ v: Double) -> String {
        if v == 0 { return "0" }
        let rawExp = Int(floor(log10(abs(v))))
        let engExp = Int(floor(Double(rawExp) / 3.0)) * 3
        let mantissa = v / pow(10.0, Double(engExp))
        let mStr = trimTrailingZeros(String(format: "%.6f", mantissa))
        if engExp == 0 { return mStr }
        return "\(mStr)×10^\(engExp)"
    }

    public static func formatStandard(_ raw: Double) -> String {
        let v = cleanZero(raw)
        if !v.isFinite { return formatDecimal(v) }
        if v == 0 { return "0" }

        // No fraction shown here (denominator ≤ 1000) can be this small.
        if abs(v) < 1e-3 { return formatDecimal(v) }

        // 1. Exact integer or simple rational
        if let rat = Rational.approximate(v, maxDenominator: 1000, tolerance: 1e-11) {
            if rat.den == 1 {
                return "\(rat.num)"
            }
            if abs(rat.num) < 10_000 {
                return "\(rat.num)/\(rat.den)"
            }
        }

        // 2. Exact multiple of π (e.g. π/2, 2π/3, -π)
        if let piRat = Rational.approximate(v / .pi, maxDenominator: 120, tolerance: 1e-10), piRat.num != 0, abs(piRat.num) <= 10_000 {
            return formatSymbolicMultiple(rat: piRat, symbol: "π")
        }

        // 3. Exact square root rational multiple (a√k / b) for small square-free k
        let squareFree = [2, 3, 5, 6, 7, 10, 11, 13, 14, 15]
        for k in squareFree {
            let root = sqrt(Double(k))
            if let r = Rational.approximate(v / root, maxDenominator: 48, tolerance: 1e-10), r.num != 0, abs(r.num) <= 48 {
                return formatSymbolicMultiple(rat: r, symbol: "√\(k)")
            }
        }

        return formatDecimal(v)
    }

    public static func format(_ raw: Double, mode: ResultDisplayFormat) -> String {
        let v = cleanZero(raw)
        switch mode {
        case .standard:
            return formatStandard(v)
        case .decimal:
            return formatDecimal(v)
        case .improperFraction:
            if let r = Rational.approximate(v, maxDenominator: 10_000, tolerance: 1e-10), r.num != 0 || v == 0 {
                return r.den == 1 ? "\(r.num)" : "\(r.num)/\(r.den)"
            }
            return formatDecimal(v)
        case .mixedFraction:
            if let r = Rational.approximate(v, maxDenominator: 10_000, tolerance: 1e-10), r.num != 0 || v == 0 {
                if r.den == 1 { return "\(r.num)" }
                let whole = r.num / r.den
                let rem = abs(r.num % r.den)
                if whole == 0 { return "\(r.num)/\(r.den)" }
                return "\(whole) \(rem)/\(r.den)"
            }
            return formatDecimal(v)
        case .scientific:
            return formatScientific(v)
        case .engineering:
            return formatEngineering(v)
        }
    }

    private static func formatSymbolicMultiple(rat: Rational, symbol: String) -> String {
        let sign = rat.num < 0 ? "-" : ""
        let absN = abs(rat.num)
        let numPart = absN == 1 ? symbol : "\(absN)\(symbol)"
        if rat.den == 1 {
            return "\(sign)\(numPart)"
        }
        return "\(sign)\(numPart)/\(rat.den)"
    }

    private static func trimTrailingZeros(_ str: String) -> String {
        guard str.contains(".") else { return str }
        var s = str
        while s.last == "0" { s.removeLast() }
        if s.last == "." { s.removeLast() }
        return s
    }
}
