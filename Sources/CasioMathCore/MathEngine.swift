import Foundation

public struct EvalContext: Sendable {
    public var angleUnit: AngleUnit
    public var complexMode: Bool
    public var variables: [String: ComplexNumber]

    public init(
        angleUnit: AngleUnit = .deg,
        complexMode: Bool = false,
        variables: [String: ComplexNumber] = [:]
    ) {
        self.angleUnit = angleUnit
        self.complexMode = complexMode
        self.variables = variables
    }
}

public enum Token: Equatable, Sendable {
    case number(Double)
    case identifier(String)
    case plus
    case minus
    case multiply
    case implied // multiplication without a sign, as in 2π
    case divide
    case power
    case angle // ∠ for polar complex
    case lparen
    case rparen
    case comma
    case factorial
    case percent
    case square      // ²
    case cube        // ³
    case reciprocal  // ⁻¹
    case nCr
    case nPr
    case conversion(Int) // index in Lookup.conversions
}

/// What Pol( or Rec( leaves behind besides its first value: (r, θ) or (x, y).
public struct CoordinatePair: Equatable, Sendable {
    public let name: String
    public let a: Double
    public let b: Double
}

public final class MathEngine: Sendable {
    public init() {}

    public func evaluate(_ input: String, context: EvalContext = EvalContext()) throws -> ComplexNumber {
        try evaluateWithPair(input, context: context).value
    }

    public func evaluateWithPair(_ input: String, context: EvalContext = EvalContext()) throws -> (value: ComplexNumber, pair: CoordinatePair?) {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw CalcError.syntaxError("Empty expression")
        }
        let tokens = try tokenize(trimmed)
        let parser = Parser(tokens: tokens, context: context, engine: self)
        let result = try parser.parseExpression()
        if !parser.isAtEnd {
            throw CalcError.syntaxError("Unexpected token")
        }
        guard result.re.isFinite && result.im.isFinite else {
            throw CalcError.mathError("Overflow / Undefined")
        }
        if !context.complexMode && !result.isReal {
            throw CalcError.mathError("Non-real result in Real mode")
        }
        return (result, parser.pair)
    }

    public func evaluateReal(_ input: String, context: EvalContext = EvalContext()) throws -> Double {
        let val = try evaluate(input, context: context)
        guard val.isReal else {
            throw CalcError.mathError("Expected real value")
        }
        return val.re
    }

    // MARK: - Tokenizer

    func tokenize(_ raw: String) throws -> [Token] {
        // Normalize user-friendly Unicode calculator symbols
        var source = raw
        if source.contains("▸") {
            for (name, index) in Self.conversionNames { source = source.replacingOccurrences(of: name, with: "▸\(index);") }
        }
        let s = source
            .replacingOccurrences(of: "×", with: "*")
            .replacingOccurrences(of: "·", with: "*")
            .replacingOccurrences(of: "÷", with: "/")
            .replacingOccurrences(of: "−", with: "-")
            .replacingOccurrences(of: "–", with: "-")
            .replacingOccurrences(of: "π", with: "pi")
            .replacingOccurrences(of: "√", with: "sqrt")
            .replacingOccurrences(of: "∛", with: "cbrt")
            .replacingOccurrences(of: "∫", with: "intg")
            .replacingOccurrences(of: "Σ", with: "sum")
            .replacingOccurrences(of: "Π", with: "prod")
            .replacingOccurrences(of: "d/dx", with: "deriv")
            .replacingOccurrences(of: "sin⁻¹", with: "asin")
            .replacingOccurrences(of: "cos⁻¹", with: "acos")
            .replacingOccurrences(of: "tan⁻¹", with: "atan")
            .replacingOccurrences(of: "⁻¹", with: "~")

        let chars = Array(s)
        var i = 0
        var tokens: [Token] = []

        while i < chars.count {
            let c = chars[i]

            if c.isWhitespace {
                i += 1
                continue
            }

            if c.isASCIIDigit || c == "." {
                var numStr = ""
                var hasDot = false
                while i < chars.count && (chars[i].isASCIIDigit || (chars[i] == "." && !hasDot)) {
                    if chars[i] == "." { hasDot = true }
                    numStr.append(chars[i])
                    i += 1
                }
                // Scientific notation E (e.g. 1.5E-3)
                if i < chars.count && chars[i] == "E" {
                    let save = i
                    i += 1
                    var expStr = "E"
                    if i < chars.count && (chars[i] == "+" || chars[i] == "-") {
                        expStr.append(chars[i])
                        i += 1
                    }
                    var expDigits = ""
                    while i < chars.count && chars[i].isASCIIDigit {
                        expDigits.append(chars[i])
                        i += 1
                    }
                    if expDigits.isEmpty {
                        i = save
                    } else {
                        numStr += expStr + expDigits
                    }
                }
                guard let val = Double(numStr) else {
                    throw CalcError.syntaxError("Invalid number '\(numStr)'")
                }
                tokens.append(.number(val))
                continue
            }

            if c.isLetter || c == "_" {
                if (c == "C" || c == "P") && shouldTreatAsCombinatoric(prev: tokens.last) {
                    let nextIsLetter = (i + 1 < chars.count) && chars[i + 1].isLetter
                    if !nextIsLetter {
                        tokens.append(c == "C" ? .nCr : .nPr)
                        i += 1
                        continue
                    }
                }
                var ident = ""
                while i < chars.count && (chars[i].isLetter || chars[i].isASCIIDigit || chars[i] == "_" || chars[i] == "#") {
                    ident.append(chars[i])
                    i += 1
                }
                if ident == "nCr" {
                    tokens.append(.nCr)
                } else if ident == "nPr" {
                    tokens.append(.nPr)
                } else {
                    tokens += Self.splitNames(ident).map { .identifier($0) }
                }
                continue
            }

            if c == "▸" {
                guard let end = chars[i...].firstIndex(of: ";"), let index = Int(String(chars[(i + 1)..<end])) else {
                    throw CalcError.syntaxError("Unknown symbol '▸'")
                }
                tokens.append(.conversion(index))
                i = end + 1
                continue
            }

            switch c {
            case "+": tokens.append(.plus)
            case "-": tokens.append(.minus)
            case "*": tokens.append(.multiply)
            case "/": tokens.append(.divide)
            case "^": tokens.append(.power)
            case "∠": tokens.append(.angle)
            case "(": tokens.append(.lparen)
            case ")": tokens.append(.rparen)
            case ",": tokens.append(.comma)
            case "!": tokens.append(.factorial)
            case "%": tokens.append(.percent)
            case "²": tokens.append(.square)
            case "³": tokens.append(.cube)
            case "~": tokens.append(.reciprocal)
            default:
                throw CalcError.syntaxError("Unknown symbol '\(c)'")
            }
            i += 1
        }

        return insertImplicitMultiplication(tokens)
    }

    private func shouldTreatAsCombinatoric(prev: Token?) -> Bool {
        guard let prev else { return false }
        switch prev {
        case .number, .rparen, .factorial, .square, .cube: return true
        default: return false
        }
    }

    private func insertImplicitMultiplication(_ raw: [Token]) -> [Token] {
        guard !raw.isEmpty else { return [] }
        var out: [Token] = []
        for tok in raw {
            if let prev = out.last, needsImplicitMultiply(prev: prev, next: tok) {
                out.append(.implied)
            }
            out.append(tok)
        }
        return out
    }

    private func needsImplicitMultiply(prev: Token, next: Token) -> Bool {
        let prevIsValue: Bool
        switch prev {
        case .number, .rparen, .factorial, .percent, .square, .cube, .reciprocal, .conversion:
            prevIsValue = true
        case .identifier(let name):
            prevIsValue = !Self.functionNames.contains(name.lowercased())
        default:
            prevIsValue = false
        }

        let nextStartsValue: Bool
        switch next {
        case .number, .lparen, .identifier:
            nextStartsValue = true
        default:
            nextStartsValue = false
        }

        return prevIsValue && nextStartsValue
    }

    static let functionNames: Set<String> = [
        "sin", "cos", "tan", "asin", "acos", "atan",
        "sinh", "cosh", "tanh", "asinh", "acosh", "atanh",
        "log", "ln", "logbase", "sqrt", "cbrt", "nthroot",
        "abs", "exp", "floor", "ceil", "round", "fact",
        "gcd", "lcm", "intg", "deriv", "sum", "prod",
        "arg", "conjg", "rep", "imp", "ranint", "rnd", "pol", "rec"
    ]

    private static let conversionNames = Lookup.conversions.enumerated().map { ($1.name, $0) }.sorted { $0.0.count > $1.0.count }

    /// Names the keypad can type back to back ("πx", "2AB", "Asin("), longest first.
    private static let names: [String] = (functionNames + ["nthRoot", "Rnd", "Pol", "Rec", "Arg", "Conjg", "ReP", "ImP", "GCD", "LCM", "RanInt", "PreAns", "Ans", "Ran#", "pi"]
        + "ABCDEFMxyzeit".map(String.init)).sorted { $0.count > $1.count }
    private static let nameSet = Set(names)

    private static func splitNames(_ id: String) -> [String] {
        if nameSet.contains(id) { return [id] }
        var rest = Substring(id)
        var parts: [String] = []
        while !rest.isEmpty {
            guard let name = names.first(where: { rest.hasPrefix($0) }) else { return [id] }
            parts.append(name)
            rest = rest.dropFirst(name.count)
        }
        return parts
    }

    public static func integer(_ v: Double) throws -> Int {
        guard let n = Int(exactly: v.rounded()) else { throw CalcError.mathError("Number too large") }
        return n
    }

    // MARK: - Calculus & Combinatorics Helpers

    func integrate(exprTokens: [Token], a: Double, b: Double, context: EvalContext) throws -> Double {
        guard a.isFinite && b.isFinite else { throw CalcError.mathError("Invalid integral bounds") }
        if abs(b - a) < 1e-15 { return 0.0 }

        func f(_ x: Double) throws -> Double {
            var ctx = context
            ctx.variables["x"] = ComplexNumber(x, 0)
            let p = Parser(tokens: exprTokens, context: ctx, engine: self)
            let v = try p.parseExpression()
            guard v.isReal && v.re.isFinite else { throw CalcError.mathError("Integrand undefined") }
            return v.re
        }

        func simpson(_ x0: Double, _ x1: Double, _ f0: Double, _ fm: Double, _ f1: Double) -> Double {
            (x1 - x0) * (f0 + 4.0 * fm + f1) / 6.0
        }

        func adaptive(_ x0: Double, _ x1: Double, _ f0: Double, _ fm: Double, _ f1: Double, _ whole: Double, _ tol: Double, _ depth: Int) throws -> Double {
            let xm = 0.5 * (x0 + x1)
            let xl = 0.5 * (x0 + xm)
            let xr = 0.5 * (xm + x1)
            let fl = try f(xl)
            let fr = try f(xr)
            let left = simpson(x0, xm, f0, fl, fm)
            let right = simpson(xm, x1, fm, fr, f1)
            let delta = left + right - whole
            if depth <= 0 || abs(delta) <= 15.0 * tol {
                return left + right + delta / 15.0
            }
            return try adaptive(x0, xm, f0, fl, fm, left, tol / 2.0, depth - 1)
                + adaptive(xm, x1, fm, fr, f1, right, tol / 2.0, depth - 1)
        }

        let fa = try f(a)
        let fb = try f(b)
        let fm = try f(0.5 * (a + b))
        let whole = simpson(a, b, fa, fm, fb)
        return try adaptive(a, b, fa, fm, fb, whole, 1e-9, 14)
    }

    func derivative(exprTokens: [Token], x0: Double, context: EvalContext) throws -> Double {
        func f(_ x: Double) throws -> Double {
            var ctx = context
            ctx.variables["x"] = ComplexNumber(x, 0)
            let p = Parser(tokens: exprTokens, context: ctx, engine: self)
            let v = try p.parseExpression()
            guard v.isReal && v.re.isFinite else { throw CalcError.mathError("Derivative undefined") }
            return v.re
        }

        let h = max(1e-5, abs(x0) * 1e-5)
        // 5-point stencil: (-f(x+2h) + 8f(x+h) - 8f(x-h) + f(x-2h)) / (12h)
        let f_p2 = try f(x0 + 2 * h)
        let f_p1 = try f(x0 + h)
        let f_m1 = try f(x0 - h)
        let f_m2 = try f(x0 - 2 * h)
        return (-f_p2 + 8.0 * f_p1 - 8.0 * f_m1 + f_m2) / (12.0 * h)
    }

    static func factorial(_ n: Double) throws -> Double {
        guard n >= 0 && n <= 170 else { throw CalcError.mathError("Factorial domain error") }
        if abs(n - n.rounded()) < 1e-12 {
            let k = Int(n.rounded())
            if k <= 1 { return 1.0 }
            var acc = 1.0
            for i in 2...k { acc *= Double(i) }
            return acc
        }
        return tgamma(n + 1.0)
    }

    static func nPr(_ n: Double, _ r: Double) throws -> Double {
        guard n >= 0, r >= 0, r <= n,
              abs(n - n.rounded()) < 1e-12,
              abs(r - r.rounded()) < 1e-12 else {
            throw CalcError.mathError("nPr domain error")
        }
        let ni = try integer(n)
        let ri = try integer(r)
        var acc = 1.0
        for i in 0..<ri {
            acc *= Double(ni - i)
            if !acc.isFinite { throw CalcError.mathError("Overflow") }
        }
        return acc
    }

    static func nCr(_ n: Double, _ r: Double) throws -> Double {
        guard n >= 0, r >= 0, r <= n,
              abs(n - n.rounded()) < 1e-12,
              abs(r - r.rounded()) < 1e-12 else {
            throw CalcError.mathError("nCr domain error")
        }
        let ni = try integer(n)
        let ri = min(try integer(r), ni - (try integer(r)))
        var acc = 1.0
        for i in 1...max(1, ri) where ri > 0 {
            acc = acc * Double(ni - ri + i) / Double(i)
            if !acc.isFinite { throw CalcError.mathError("Overflow") }
        }
        return acc.rounded()
    }
}

// MARK: - Recursive Descent Parser

private extension Character {
    var isASCIIDigit: Bool { isASCII && isNumber }
}

private final class Parser {
    var pair: CoordinatePair?
    let tokens: [Token]
    let context: EvalContext
    let engine: MathEngine
    var pos: Int = 0

    init(tokens: [Token], context: EvalContext, engine: MathEngine) {
        self.tokens = tokens
        self.context = context
        self.engine = engine
    }

    var isAtEnd: Bool { pos >= tokens.count }
    var current: Token? { pos < tokens.count ? tokens[pos] : nil }

    func advance() -> Token {
        let t = tokens[pos]
        pos += 1
        return t
    }

    func parseExpression() throws -> ComplexNumber {
        try parseAdditive()
    }

    private func parseAdditive() throws -> ComplexNumber {
        var lhs = try parseMultiplicative()
        while let tok = current {
            switch tok {
            case .plus:
                _ = advance()
                lhs = lhs + (try parseMultiplicative())
            case .minus:
                _ = advance()
                lhs = lhs - (try parseMultiplicative())
            default:
                return lhs
            }
        }
        return lhs
    }

    private func parseMultiplicative() throws -> ComplexNumber {
        var lhs = try parseCombinatoric()
        while let tok = current {
            switch tok {
            case .multiply:
                _ = advance()
                lhs = lhs * (try parseCombinatoric())
            case .divide:
                _ = advance()
                lhs = try lhs / (try parseCombinatoric())
            default:
                return lhs
            }
        }
        return lhs
    }

    private func parseCombinatoric() throws -> ComplexNumber {
        var lhs = try parseImplied()
        while let tok = current {
            switch tok {
            case .nCr:
                _ = advance()
                let rhs = try parseImplied()
                guard lhs.isReal && rhs.isReal else { throw CalcError.mathError("nCr requires real args") }
                lhs = ComplexNumber(try MathEngine.nCr(lhs.re, rhs.re), 0)
            case .nPr:
                _ = advance()
                let rhs = try parseImplied()
                guard lhs.isReal && rhs.isReal else { throw CalcError.mathError("nPr requires real args") }
                lhs = ComplexNumber(try MathEngine.nPr(lhs.re, rhs.re), 0)
            case .angle:
                _ = advance()
                let rhs = try parseImplied()
                guard lhs.isReal && rhs.isReal else { throw CalcError.mathError("Polar requires real r, θ") }
                lhs = ComplexNumber.fromPolar(r: lhs.re, angle: rhs.re, unit: context.angleUnit)
            default:
                return lhs
            }
        }
        return lhs
    }

    /// 2π and 2(3) bind tighter than × and ÷, as on Casio: 1÷2π = 1÷(2π).
    private func parseImplied() throws -> ComplexNumber {
        var lhs = try parseConversion()
        while current == .implied {
            _ = advance()
            lhs = lhs * (try parseConversion())
        }
        return lhs
    }

    /// Unit commands bind looser than the minus sign, as on Casio: -40°F▸°C = (-40)°F▸°C.
    private func parseConversion() throws -> ComplexNumber {
        var val = try parseUnary()
        while case .conversion(let index)? = current {
            _ = advance()
            guard val.isReal else { throw CalcError.mathError("Conversion requires real number") }
            let conv = Lookup.conversions[index]
            val = ComplexNumber(Lookup.convert(val.re, from: conv.from, to: conv.to))
        }
        return val
    }

    private func parseUnary() throws -> ComplexNumber {
        if let tok = current {
            if tok == .plus {
                _ = advance()
                return try parseUnary()
            }
            if tok == .minus {
                _ = advance()
                return -(try parseUnary())
            }
        }
        return try parsePower()
    }

    private func parsePower() throws -> ComplexNumber {
        let base = try parsePostfix()
        if current == .power {
            _ = advance()
            let exp = try parseUnary()
            return try ComplexNumber.pow(base, exp)
        }
        return base
    }

    private func parsePostfix() throws -> ComplexNumber {
        var val = try parsePrimary()
        while let tok = current {
            switch tok {
            case .factorial:
                _ = advance()
                guard val.isReal else { throw CalcError.mathError("Factorial requires real number") }
                val = ComplexNumber(try MathEngine.factorial(val.re), 0)
            case .percent:
                _ = advance()
                val = try val / ComplexNumber(100, 0)
            case .square:
                _ = advance()
                val = val * val
            case .cube:
                _ = advance()
                val = val * val * val
            case .reciprocal:
                _ = advance()
                val = try ComplexNumber.one / val
            default:
                return val
            }
        }
        return val
    }

    /// As on Casio, closing parentheses may be left out at the very end.
    private func closeParen() throws {
        if current == .rparen { _ = advance() } else if !isAtEnd { throw CalcError.syntaxError("missing ')'") }
    }

    private func parsePrimary() throws -> ComplexNumber {
        guard let tok = current else {
            throw CalcError.syntaxError("Unexpected end of expression")
        }

        switch tok {
        case .number(let n):
            _ = advance()
            return ComplexNumber(n, 0)

        case .lparen:
            _ = advance()
            let val = try parseExpression()
            try closeParen()
            return val

        case .identifier(let name):
            _ = advance()
            let lower = name.lowercased()

            // Special symbolic-argument calculus functions
            if ["intg", "deriv", "sum", "prod"].contains(lower) {
                return try parseCalculusFunction(name: lower)
            }

            if MathEngine.functionNames.contains(lower) {
                return try parseStandardFunction(name: lower)
            }

            // Constants & variables
            switch lower {
            case "pi": return ComplexNumber(.pi, 0)
            case "e": return ComplexNumber(M_E, 0)
            case "i":
                if context.complexMode { return ComplexNumber.i }
                if let v = context.variables["i"] { return v }
                return ComplexNumber.i
            case "ran#":
                return ComplexNumber(Double.random(in: 0..<1), 0)
            default:
                if let v = context.variables[name] ?? context.variables[lower] ?? context.variables[name.uppercased()] {
                    return v
                }
                throw CalcError.syntaxError("Unknown identifier '\(name)'")
            }

        default:
            throw CalcError.syntaxError("Unexpected token")
        }
    }

    private func parseStandardFunction(name: String) throws -> ComplexNumber {
        var args: [ComplexNumber] = []
        if current == .lparen {
            _ = advance()
            if current != .rparen {
                while true {
                    args.append(try parseExpression())
                    if current == .comma {
                        _ = advance()
                    } else {
                        break
                    }
                }
            }
            try closeParen()
        } else {
            // Allow Casio-style `sin 30` or `√2` without parens
            args.append(try parseUnary())
        }

        func requireCount(_ count: Int) throws {
            guard args.count == count else {
                throw CalcError.syntaxError("\(name) expects \(count) argument(s)")
            }
        }

        func requireReal(_ idx: Int) throws -> Double {
            guard args[idx].isReal else { throw CalcError.mathError("\(name) requires real input") }
            return args[idx].re
        }

        switch name {
        case "sin":
            try requireCount(1)
            let x = try requireReal(0)
            let rad = context.angleUnit.toRadians(x)
            return ComplexNumber(ComplexNumber.sinClean(rad), 0)
        case "cos":
            try requireCount(1)
            let x = try requireReal(0)
            let rad = context.angleUnit.toRadians(x)
            return ComplexNumber(ComplexNumber.cosClean(rad), 0)
        case "tan":
            try requireCount(1)
            let x = try requireReal(0)
            let rad = context.angleUnit.toRadians(x)
            if ComplexNumber.cosClean(rad) == 0 { throw CalcError.mathError("tan undefined") }
            return ComplexNumber(ComplexNumber.sinClean(rad) == 0 ? 0 : Foundation.tan(rad), 0)
        case "asin":
            try requireCount(1)
            let x = try requireReal(0)
            guard x >= -1 && x <= 1 else { throw CalcError.mathError("asin domain [-1, 1]") }
            return ComplexNumber(context.angleUnit.fromRadians(Foundation.asin(x)), 0)
        case "acos":
            try requireCount(1)
            let x = try requireReal(0)
            guard x >= -1 && x <= 1 else { throw CalcError.mathError("acos domain [-1, 1]") }
            return ComplexNumber(context.angleUnit.fromRadians(Foundation.acos(x)), 0)
        case "atan":
            try requireCount(1)
            let x = try requireReal(0)
            return ComplexNumber(context.angleUnit.fromRadians(Foundation.atan(x)), 0)
        case "sinh":
            try requireCount(1)
            return ComplexNumber(Foundation.sinh(try requireReal(0)), 0)
        case "cosh":
            try requireCount(1)
            return ComplexNumber(Foundation.cosh(try requireReal(0)), 0)
        case "tanh":
            try requireCount(1)
            return ComplexNumber(Foundation.tanh(try requireReal(0)), 0)
        case "asinh":
            try requireCount(1)
            return ComplexNumber(Foundation.asinh(try requireReal(0)), 0)
        case "acosh":
            try requireCount(1)
            let x = try requireReal(0)
            guard x >= 1 else { throw CalcError.mathError("acosh domain [1, ∞)") }
            return ComplexNumber(Foundation.acosh(x), 0)
        case "atanh":
            try requireCount(1)
            let x = try requireReal(0)
            guard x > -1 && x < 1 else { throw CalcError.mathError("atanh domain (-1, 1)") }
            return ComplexNumber(Foundation.atanh(x), 0)
        case "log":
            if args.count == 1 {
                let x = try requireReal(0)
                guard x > 0 else { throw CalcError.mathError("log domain > 0") }
                return ComplexNumber(Foundation.log10(x), 0)
            } else if args.count == 2 {
                let base = try requireReal(0)
                let x = try requireReal(1)
                guard base > 0 && base != 1 && x > 0 else { throw CalcError.mathError("log base domain") }
                return ComplexNumber(Foundation.log(x) / Foundation.log(base), 0)
            }
            throw CalcError.syntaxError("log expects 1 or 2 arguments")
        case "logbase":
            try requireCount(2)
            let base = try requireReal(0)
            let x = try requireReal(1)
            guard base > 0 && base != 1 && x > 0 else { throw CalcError.mathError("log base domain") }
            return ComplexNumber(Foundation.log(x) / Foundation.log(base), 0)
        case "ln":
            try requireCount(1)
            if context.complexMode {
                return try ComplexNumber.ln(args[0])
            }
            let x = try requireReal(0)
            guard x > 0 else { throw CalcError.mathError("ln domain > 0") }
            return ComplexNumber(Foundation.log(x), 0)
        case "exp":
            try requireCount(1)
            return ComplexNumber.exp(args[0])
        case "sqrt":
            try requireCount(1)
            if context.complexMode {
                return ComplexNumber.sqrt(args[0])
            }
            let x = try requireReal(0)
            guard x >= 0 else { throw CalcError.mathError("sqrt of negative") }
            return ComplexNumber(Foundation.sqrt(x), 0)
        case "cbrt":
            try requireCount(1)
            return ComplexNumber(Foundation.cbrt(try requireReal(0)), 0)
        case "nthroot":
            try requireCount(2)
            let n = try requireReal(0)
            let x = try requireReal(1)
            guard n != 0 else { throw CalcError.mathError("0th root undefined") }
            if x < 0 {
                if abs(n - n.rounded()) < 1e-12 && n.rounded().truncatingRemainder(dividingBy: 2) != 0 {
                    return ComplexNumber(-Foundation.pow(-x, 1.0 / n), 0)
                }
                throw CalcError.mathError("Even root of negative")
            }
            return ComplexNumber(Foundation.pow(x, 1.0 / n), 0)
        case "abs":
            try requireCount(1)
            return ComplexNumber(args[0].magnitude, 0)
        case "floor":
            try requireCount(1)
            return ComplexNumber(Foundation.floor(try requireReal(0)), 0)
        case "ceil":
            try requireCount(1)
            return ComplexNumber(Foundation.ceil(try requireReal(0)), 0)
        case "round":
            try requireCount(1)
            return ComplexNumber((try requireReal(0)).rounded(), 0)
        case "fact":
            try requireCount(1)
            return ComplexNumber(try MathEngine.factorial(try requireReal(0)), 0)
        case "gcd":
            try requireCount(2)
            let a = Int64(try MathEngine.integer(try requireReal(0)))
            let b = Int64(try MathEngine.integer(try requireReal(1)))
            return ComplexNumber(Double(Rational.gcd(abs(a), abs(b))), 0)
        case "lcm":
            try requireCount(2)
            let a = abs(Int64(try MathEngine.integer(try requireReal(0))))
            let b = abs(Int64(try MathEngine.integer(try requireReal(1))))
            if a == 0 || b == 0 { return .zero }
            return ComplexNumber(Double(a / Rational.gcd(a, b)) * Double(b), 0)
        case "arg":
            try requireCount(1)
            return ComplexNumber(context.angleUnit.fromRadians(args[0].argumentRadians), 0)
        case "conjg":
            try requireCount(1)
            return args[0].conjugate
        case "rep":
            try requireCount(1)
            return ComplexNumber(args[0].re, 0)
        case "imp":
            try requireCount(1)
            return ComplexNumber(args[0].im, 0)
        case "rnd":
            try requireCount(1)
            let x = try requireReal(0)
            return ComplexNumber(Double(String(format: "%.9e", x)) ?? x)
        case "pol":
            try requireCount(2)
            let x = try requireReal(0), y = try requireReal(1)
            pair = CoordinatePair(name: "Pol", a: hypot(x, y), b: context.angleUnit.fromRadians(ComplexNumber(x, y).argumentRadians))
            return ComplexNumber(hypot(x, y))
        case "rec":
            try requireCount(2)
            let v = ComplexNumber.fromPolar(r: try requireReal(0), angle: try requireReal(1), unit: context.angleUnit)
            pair = CoordinatePair(name: "Rec", a: v.re, b: v.im)
            return ComplexNumber(v.re)
        case "ranint":
            try requireCount(2)
            let a = try MathEngine.integer(try requireReal(0))
            let b = try MathEngine.integer(try requireReal(1))
            guard a <= b else { throw CalcError.mathError("RanInt requires a ≤ b") }
            return ComplexNumber(Double(Int.random(in: a...b)), 0)
        default:
            throw CalcError.syntaxError("Unknown function '\(name)'")
        }
    }

    private func parseCalculusFunction(name: String) throws -> ComplexNumber {
        guard current == .lparen else {
            throw CalcError.syntaxError("\(name) requires '('")
        }
        _ = advance()

        // Split top-level comma-separated token slices
        var slices: [[Token]] = [[]]
        var depth = 0
        while let tok = current {
            if tok == .lparen {
                depth += 1
                slices[slices.count - 1].append(advance())
            } else if tok == .rparen {
                if depth == 0 {
                    _ = advance()
                    break
                }
                depth -= 1
                slices[slices.count - 1].append(advance())
            } else if tok == .comma && depth == 0 {
                _ = advance()
                slices.append([])
            } else {
                slices[slices.count - 1].append(advance())
            }
        }

        func evalSlice(_ s: [Token]) throws -> Double {
            let p = Parser(tokens: s, context: context, engine: engine)
            let v = try p.parseExpression()
            guard v.isReal else { throw CalcError.mathError("Expected real bound") }
            return v.re
        }

        switch name {
        case "intg":
            guard slices.count == 3 else { throw CalcError.syntaxError("∫(f(x), a, b) needs 3 args") }
            let a = try evalSlice(slices[1])
            let b = try evalSlice(slices[2])
            let val = try engine.integrate(exprTokens: slices[0], a: a, b: b, context: context)
            return ComplexNumber(NumberFormatterHelper.cleanZero(val), 0)

        case "deriv":
            guard slices.count == 2 else { throw CalcError.syntaxError("d/dx(f(x), x0) needs 2 args") }
            let x0 = try evalSlice(slices[1])
            let val = try engine.derivative(exprTokens: slices[0], x0: x0, context: context)
            return ComplexNumber(NumberFormatterHelper.cleanZero(val), 0)

        case "sum", "prod":
            guard slices.count == 3 else { throw CalcError.syntaxError("\(name)(f(x), a, b) needs 3 args") }
            let a = try MathEngine.integer(try evalSlice(slices[1]))
            let b = try MathEngine.integer(try evalSlice(slices[2]))
            guard a <= b && Double(b) - Double(a) <= 100_000 else { throw CalcError.mathError("Invalid range") }
            var acc = name == "sum" ? 0.0 : 1.0
            for k in a...b {
                var ctx = context
                ctx.variables["x"] = ComplexNumber(Double(k), 0)
                let p = Parser(tokens: slices[0], context: ctx, engine: engine)
                let v = try p.parseExpression()
                guard v.isReal else { throw CalcError.mathError("Non-real term") }
                if name == "sum" { acc += v.re } else { acc *= v.re }
            }
            return ComplexNumber(NumberFormatterHelper.cleanZero(acc), 0)

        default:
            throw CalcError.syntaxError("Unknown calculus function")
        }
    }
}
