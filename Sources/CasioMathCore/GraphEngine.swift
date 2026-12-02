import Foundation

public struct GraphPoint: Sendable, Equatable {
    public let x: Double
    public let y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

public struct GraphFeaturePoint: Identifiable, Sendable, Equatable {
    public enum Kind: String, Sendable {
        case zero = "Zero"
        case intersection = "Intersect"
        case extremum = "Extremum"
    }
    public let id: String
    public let kind: Kind
    public let x: Double
    public let y: Double
    public let label: String
}

public enum GraphEngine {
    /// Samples f(x) across [xMin, xMax], splitting into continuous polyline segments across asymptotes/NaNs.
    public static func sampleSegments(
        expression: String,
        xMin: Double,
        xMax: Double,
        yMin: Double,
        yMax: Double,
        samples: Int = 360,
        angleUnit: AngleUnit = .rad,
        engine: MathEngine = MathEngine()
    ) -> [[GraphPoint]] {
        let trimmed = expression.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, xMax > xMin, samples >= 2 else { return [] }

        let ySpan = max(1e-6, yMax - yMin)
        let jumpThreshold = ySpan * 1.4
        let clampLimit = ySpan * 6.0

        var segments: [[GraphPoint]] = []
        var current: [GraphPoint] = []
        let dx = (xMax - xMin) / Double(samples)

        for i in 0...samples {
            let x = xMin + Double(i) * dx
            let ctx = EvalContext(angleUnit: angleUnit, complexMode: false, variables: ["x": ComplexNumber(x, 0)])
            if let y = try? engine.evaluateReal(trimmed, context: ctx), y.isFinite, abs(y) < clampLimit + max(abs(yMin), abs(yMax)) {
                if let prev = current.last {
                    // Break segment on vertical asymptotes (large jump with sign flip or steep cliff)
                    if abs(y - prev.y) > jumpThreshold {
                        if current.count >= 2 { segments.append(current) }
                        current = [GraphPoint(x: x, y: y)]
                        continue
                    }
                }
                current.append(GraphPoint(x: x, y: y))
            } else {
                if current.count >= 2 { segments.append(current) }
                current = []
            }
        }
        if current.count >= 2 { segments.append(current) }
        return segments
    }

    /// Evaluates f(x) at a single x for TI-style TRACE.
    public static func evaluateAt(
        expression: String,
        x: Double,
        angleUnit: AngleUnit = .rad,
        engine: MathEngine = MathEngine()
    ) -> Double? {
        let trimmed = expression.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let ctx = EvalContext(angleUnit: angleUnit, complexMode: false, variables: ["x": ComplexNumber(x, 0)])
        guard let y = try? engine.evaluateReal(trimmed, context: ctx), y.isFinite else { return nil }
        return NumberFormatterHelper.cleanZero(y)
    }

    /// Samples a Parametric curve (X(t), Y(t)) for t in [tMin, tMax] (TI-84 Chapter 4).
    public static func sampleParametric(
        xExpr: String,
        yExpr: String,
        tMin: Double,
        tMax: Double,
        samples: Int = 300,
        angleUnit: AngleUnit = .rad,
        engine: MathEngine = MathEngine()
    ) -> [[GraphPoint]] {
        let xT = xExpr.trimmingCharacters(in: .whitespacesAndNewlines)
        let yT = yExpr.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !xT.isEmpty, !yT.isEmpty, tMax > tMin, samples >= 2 else { return [] }

        var segments: [[GraphPoint]] = []
        var cur: [GraphPoint] = []
        let dt = (tMax - tMin) / Double(samples)

        for i in 0...samples {
            let t = tMin + Double(i) * dt
            let ctx = EvalContext(angleUnit: angleUnit, complexMode: false, variables: ["t": ComplexNumber(t, 0), "x": ComplexNumber(t, 0)])
            if let px = try? engine.evaluateReal(xT, context: ctx),
               let py = try? engine.evaluateReal(yT, context: ctx),
               px.isFinite, py.isFinite {
                cur.append(GraphPoint(x: px, y: py))
            } else {
                if cur.count >= 2 { segments.append(cur) }
                cur = []
            }
        }
        if cur.count >= 2 { segments.append(cur) }
        return segments
    }

    /// Samples a Polar curve r(θ) for θ in [thetaMin, thetaMax] (TI-84 Chapter 5).
    public static func samplePolar(
        rExpr: String,
        thetaMin: Double,
        thetaMax: Double,
        samples: Int = 360,
        angleUnit: AngleUnit = .rad,
        engine: MathEngine = MathEngine()
    ) -> [[GraphPoint]] {
        let rT = rExpr.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !rT.isEmpty, thetaMax > thetaMin, samples >= 2 else { return [] }

        var segments: [[GraphPoint]] = []
        var cur: [GraphPoint] = []
        let dTheta = (thetaMax - thetaMin) / Double(samples)

        for i in 0...samples {
            let th = thetaMin + Double(i) * dTheta
            let ctx = EvalContext(angleUnit: angleUnit, complexMode: false, variables: ["t": ComplexNumber(th, 0), "x": ComplexNumber(th, 0)])
            if let r = try? engine.evaluateReal(rT, context: ctx), r.isFinite {
                let rad = angleUnit.toRadians(th)
                cur.append(GraphPoint(x: r * cos(rad), y: r * sin(rad)))
            } else {
                if cur.count >= 2 { segments.append(cur) }
                cur = []
            }
        }
        if cur.count >= 2 { segments.append(cur) }
        return segments
    }

    /// Computes tangent line slope m = f'(x0) and y0 = f(x0) for TI-84 Draw Tangent.
    public static func tangentAt(
        expression: String,
        x0: Double,
        angleUnit: AngleUnit = .rad,
        engine: MathEngine = MathEngine()
    ) -> (y0: Double, slope: Double)? {
        guard let y0 = evaluateAt(expression: expression, x: x0, angleUnit: angleUnit, engine: engine) else { return nil }
        let h = 1e-5
        guard let yp = evaluateAt(expression: expression, x: x0 + h, angleUnit: angleUnit, engine: engine),
              let ym = evaluateAt(expression: expression, x: x0 - h, angleUnit: angleUnit, engine: engine) else { return nil }
        let m = NumberFormatterHelper.cleanZero((yp - ym) / (2.0 * h))
        return (y0, m)
    }

    /// Finds real zeros (x-intercepts) of f(x) in [xMin, xMax] using sign-change scan + bisection.
    public static func findZeros(
        expression: String,
        xMin: Double,
        xMax: Double,
        angleUnit: AngleUnit = .rad,
        engine: MathEngine = MathEngine()
    ) -> [GraphFeaturePoint] {
        let steps = 200
        let dx = (xMax - xMin) / Double(steps)
        var results: [GraphFeaturePoint] = []

        func f(_ x: Double) -> Double? {
            evaluateAt(expression: expression, x: x, angleUnit: angleUnit, engine: engine)
        }

        var prevX = xMin
        var prevY = f(prevX)

        for i in 1...steps {
            let x = xMin + Double(i) * dx
            let y = f(x)
            if let py = prevY, let cy = y {
                if abs(cy) < 1e-9 {
                    appendUnique(&results, kind: .zero, x: x, y: 0)
                } else if py * cy < 0 && abs(cy - py) < 50 {
                    if let root = bisect(a: prevX, b: x, fa: py, fb: cy, f: f) {
                        appendUnique(&results, kind: .zero, x: root, y: 0)
                    }
                }
            }
            prevX = x
            prevY = y
        }
        return Array(results.prefix(8))
    }

    /// Finds intersections between f(x) and g(x) in [xMin, xMax].
    public static func findIntersections(
        expr1: String,
        expr2: String,
        xMin: Double,
        xMax: Double,
        angleUnit: AngleUnit = .rad,
        engine: MathEngine = MathEngine()
    ) -> [GraphFeaturePoint] {
        let steps = 200
        let dx = (xMax - xMin) / Double(steps)
        var results: [GraphFeaturePoint] = []

        func diff(_ x: Double) -> Double? {
            guard let y1 = evaluateAt(expression: expr1, x: x, angleUnit: angleUnit, engine: engine),
                  let y2 = evaluateAt(expression: expr2, x: x, angleUnit: angleUnit, engine: engine) else {
                return nil
            }
            return y1 - y2
        }

        var prevX = xMin
        var prevD = diff(prevX)

        for i in 1...steps {
            let x = xMin + Double(i) * dx
            let d = diff(x)
            if let pd = prevD, let cd = d {
                if abs(cd) < 1e-9, let y = evaluateAt(expression: expr1, x: x, angleUnit: angleUnit, engine: engine) {
                    appendUnique(&results, kind: .intersection, x: x, y: y)
                } else if pd * cd < 0 && abs(cd - pd) < 50 {
                    if let rx = bisect(a: prevX, b: x, fa: pd, fb: cd, f: diff),
                       let ry = evaluateAt(expression: expr1, x: rx, angleUnit: angleUnit, engine: engine) {
                        appendUnique(&results, kind: .intersection, x: rx, y: ry)
                    }
                }
            }
            prevX = x
            prevD = d
        }
        return Array(results.prefix(8))
    }

    private static func bisect(a: Double, b: Double, fa: Double, fb: Double, f: (Double) -> Double?) -> Double? {
        var lo = a, hi = b, flo = fa
        for _ in 0..<40 {
            let mid = 0.5 * (lo + hi)
            guard let fmid = f(mid) else { return nil }
            if abs(fmid) < 1e-11 || abs(hi - lo) < 1e-10 {
                return NumberFormatterHelper.cleanZero(mid)
            }
            if flo * fmid <= 0 {
                hi = mid
            } else {
                lo = mid
                flo = fmid
            }
        }
        return NumberFormatterHelper.cleanZero(0.5 * (lo + hi))
    }

    private static func appendUnique(_ list: inout [GraphFeaturePoint], kind: GraphFeaturePoint.Kind, x: Double, y: Double) {
        let cx = NumberFormatterHelper.cleanZero(x)
        let cy = NumberFormatterHelper.cleanZero(y)
        if list.contains(where: { abs($0.x - cx) < 1e-4 && abs($0.y - cy) < 1e-4 }) { return }
        let xStr = NumberFormatterHelper.formatDecimal(cx, maxDigits: 5)
        let yStr = NumberFormatterHelper.formatDecimal(cy, maxDigits: 5)
        list.append(GraphFeaturePoint(
            id: "\(kind.rawValue)_\(xStr)_\(yStr)",
            kind: kind,
            x: cx,
            y: cy,
            label: "(\(xStr), \(yStr))"
        ))
    }
}
