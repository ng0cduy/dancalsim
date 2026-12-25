import Foundation

public struct ComplexNumber: Equatable, Sendable {
    public var re: Double
    public var im: Double

    public init(_ re: Double, _ im: Double = 0.0) {
        self.re = re
        self.im = im
    }

    // Rounding noise is judged relative to the operands, so genuinely small values (h, mₑ, ...) survive.
    private static func sumClean(_ a: Double, _ b: Double) -> Double {
        let s = a + b
        if a == a.rounded() && b == b.rounded() { return s }
        return abs(s) < 5e-15 * max(abs(a), abs(b)) ? 0 : s
    }
    static func sinClean(_ rad: Double) -> Double {
        let v = sin(rad)
        return abs(v) < 1e-15 * abs(rad) ? 0 : v
    }
    static func cosClean(_ rad: Double) -> Double {
        let v = cos(rad)
        return abs(v) < 1e-15 * abs(rad) ? 0 : v
    }

    public static let zero = ComplexNumber(0, 0)
    public static let one = ComplexNumber(1, 0)
    public static let i = ComplexNumber(0, 1)

    public var isReal: Bool { abs(im) < 1e-12 }
    public var magnitude: Double { hypot(re, im) }
    public var argumentRadians: Double { atan2(im == 0 ? 0 : im, re) } // -0 would turn Arg(-1) into -180°
    public var conjugate: ComplexNumber { ComplexNumber(re, -im) }

    public static func fromPolar(r: Double, angle: Double, unit: AngleUnit) -> ComplexNumber {
        let rad = unit.toRadians(angle)
        return ComplexNumber(r * cosClean(rad), r * sinClean(rad))
    }

    public static func + (lhs: ComplexNumber, rhs: ComplexNumber) -> ComplexNumber {
        ComplexNumber(sumClean(lhs.re, rhs.re), sumClean(lhs.im, rhs.im))
    }

    public static func - (lhs: ComplexNumber, rhs: ComplexNumber) -> ComplexNumber {
        ComplexNumber(sumClean(lhs.re, -rhs.re), sumClean(lhs.im, -rhs.im))
    }

    public static prefix func - (v: ComplexNumber) -> ComplexNumber {
        ComplexNumber(-v.re, -v.im)
    }

    public static func * (lhs: ComplexNumber, rhs: ComplexNumber) -> ComplexNumber {
        ComplexNumber(sumClean(lhs.re * rhs.re, -lhs.im * rhs.im), sumClean(lhs.re * rhs.im, lhs.im * rhs.re))
    }

    public static func / (lhs: ComplexNumber, rhs: ComplexNumber) throws -> ComplexNumber {
        guard rhs.re != 0 || rhs.im != 0 else { throw CalcError.mathError("Division by zero") }
        if rhs.im == 0 { return ComplexNumber(lhs.re / rhs.re, lhs.im / rhs.re) }
        let denom = rhs.re * rhs.re + rhs.im * rhs.im
        return ComplexNumber(
            sumClean(lhs.re * rhs.re, lhs.im * rhs.im) / denom,
            sumClean(lhs.im * rhs.re, -lhs.re * rhs.im) / denom
        )
    }

    public static func sqrt(_ z: ComplexNumber) -> ComplexNumber {
        let r = z.magnitude
        let re = Foundation.sqrt((r + z.re) / 2.0)
        let imSign: Double = z.im < 0 ? -1.0 : 1.0
        let im = imSign * Foundation.sqrt(max(0.0, (r - z.re) / 2.0))
        return ComplexNumber(re, im)
    }

    public static func exp(_ z: ComplexNumber) -> ComplexNumber {
        let e = Foundation.exp(z.re)
        return ComplexNumber(e * cosClean(z.im), e * sinClean(z.im))
    }

    public static func ln(_ z: ComplexNumber) throws -> ComplexNumber {
        let r = z.magnitude
        guard r > 0 else { throw CalcError.mathError("ln(0) undefined") }
        return ComplexNumber(Foundation.log(r), z.argumentRadians)
    }

    public static func pow(_ base: ComplexNumber, _ exponent: ComplexNumber) throws -> ComplexNumber {
        if base.magnitude == 0 {
            if exponent.re > 0 && exponent.isReal { return .zero }
            if exponent.re == 0 && exponent.isReal { return .one }
            throw CalcError.mathError("0 to negative/complex power")
        }
        // Fast path for integer real powers
        if exponent.isReal && abs(exponent.re - exponent.re.rounded()) < 1e-12 && abs(exponent.re) <= 64 {
            let n = Int(exponent.re.rounded())
            if n == 0 { return .one }
            var result = ComplexNumber.one
            var b = n > 0 ? base : try ComplexNumber.one / base
            var k = abs(n)
            while k > 0 {
                if k & 1 == 1 { result = result * b }
                b = b * b
                k >>= 1
            }
            return result
        }
        let logBase = try ComplexNumber.ln(base)
        return ComplexNumber.exp(logBase * exponent)
    }

    public func formatted(mode: ResultDisplayFormat = .standard, polar: Bool = false, angleUnit: AngleUnit = .deg) -> String {
        if polar {
            let rStr = NumberFormatterHelper.format(magnitude, mode: mode)
            let ang = angleUnit.fromRadians(argumentRadians)
            let aStr = NumberFormatterHelper.format(ang, mode: mode)
            return "\(rStr)∠\(aStr)"
        }
        if isReal {
            if re != 0 && abs(re) < 1e-12 {
                return mode == .engineering ? NumberFormatterHelper.formatEngineering(re) : NumberFormatterHelper.formatScientific(re, sigDigits: 10)
            }
            return NumberFormatterHelper.format(re, mode: mode)
        }
        let reZero = abs(re) < 1e-12
        let imAbs = abs(im)
        let imStr = abs(imAbs - 1.0) < 1e-12 ? "i" : "\(NumberFormatterHelper.format(imAbs, mode: mode))i"
        if reZero {
            return im < 0 ? "-\(imStr)" : imStr
        }
        let reStr = NumberFormatterHelper.format(re, mode: mode)
        let sign = im < 0 ? " - " : " + "
        return "\(reStr)\(sign)\(imStr)"
    }
}
