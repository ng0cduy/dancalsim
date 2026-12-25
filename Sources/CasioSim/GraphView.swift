import SwiftUI
import CasioMathCore

struct GraphView: View {
    @Bindable var state: CalculatorState
    private let dragHolder = DragStateHolder()

    var body: some View {
        VStack(spacing: 0) {
            if state.graphShowEditor {
                yEditorView
            } else if state.graphSplitTable && state.graphPlotMode == .function {
                HStack(spacing: 0) {
                    plotAreaView
                    Divider()
                    gtSplitTablePanel
                        .frame(width: 112)
                }
            } else {
                plotAreaView
            }
        }
    }

    // MARK: - TI-84 Style Y= / Param / Polar Editor

    private var yEditorView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 5) {
                    Picker("Mode", selection: $state.graphPlotMode) {
                        ForEach(GraphPlotMode.allCases) { m in
                            Text(state.t(m.rawValue)).tag(m)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.segmented)
                    .controlSize(.mini)

                    Toggle("RAD", isOn: $state.graphUseRadians)
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .controlSize(.mini)
                        .toggleStyle(.button)

                    Button(state.t("Plot")) { state.graphShowEditor = false }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.mini)
                }

                if state.graphPlotMode == .function {
                    ForEach($state.graphFunctions) { $fn in
                        HStack(spacing: 5) {
                            Toggle("", isOn: $fn.isEnabled)
                                .labelsHidden()
                                .toggleStyle(.switch)
                                .controlSize(.mini)
                            Circle().fill(fn.swiftUIColor).frame(width: 7, height: 7)
                            Text("\(fn.name)=")
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(fn.swiftUIColor)
                                .frame(width: 26, alignment: .leading)
                            TextField("sin(x), x^2-1", text: $fn.expression)
                                .textFieldStyle(.plain)
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2.5)
                                .background(Color.white.opacity(0.65))
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                                .onChange(of: fn.expression) { _, newVal in
                                    if !newVal.isEmpty { fn.isEnabled = true }
                                }
                                .onSubmit { state.graphShowEditor = false }
                        }
                    }

                    // TI-84 Draw Tangent, Shade Integral, G-T Split options
                    HStack(spacing: 6) {
                        Toggle(state.t("Tangent"), isOn: $state.graphShowTangent)
                        Toggle(state.t("Shade ∫"), isOn: $state.graphShowShade)
                        Toggle(state.t("G-T Split"), isOn: $state.graphSplitTable)
                    }
                    .toggleStyle(.button)
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .controlSize(.mini)

                    if state.graphShowShade {
                        HStack(spacing: 4) {
                            Text(state.t("∫ from")).font(.system(size: 9, design: .monospaced))
                            TextField("0", text: $state.graphShadeA)
                                .textFieldStyle(.plain)
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .frame(width: 48).padding(2).background(Color.white.opacity(0.6)).clipShape(RoundedRectangle(cornerRadius: 3))
                            Text(state.t("to")).font(.system(size: 9, design: .monospaced))
                            TextField("3.14", text: $state.graphShadeB)
                                .textFieldStyle(.plain)
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .frame(width: 52).padding(2).background(Color.white.opacity(0.6)).clipShape(RoundedRectangle(cornerRadius: 3))
                        }
                    }
                } else if state.graphPlotMode == .parametric {
                    HStack(spacing: 4) {
                        Text("X(t)=").font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        TextField("3cos(t)", text: $state.paramXExpr)
                            .textFieldStyle(.plain).font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .padding(3).background(Color.white.opacity(0.65)).clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                    HStack(spacing: 4) {
                        Text("Y(t)=").font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        TextField("3sin(t)", text: $state.paramYExpr)
                            .textFieldStyle(.plain).font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .padding(3).background(Color.white.opacity(0.65)).clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                    HStack(spacing: 5) {
                        Text("t ∈ [").font(.system(size: 9.5, design: .monospaced))
                        TextField("0", text: $state.paramTMin).textFieldStyle(.plain).frame(width: 45).padding(2).background(Color.white.opacity(0.6)).clipShape(RoundedRectangle(cornerRadius: 3))
                        Text(",").font(.system(size: 9.5, design: .monospaced))
                        TextField("2pi", text: $state.paramTMax).textFieldStyle(.plain).frame(width: 55).padding(2).background(Color.white.opacity(0.6)).clipShape(RoundedRectangle(cornerRadius: 3))
                        Text("]").font(.system(size: 9.5, design: .monospaced))
                    }
                } else {
                    HStack(spacing: 4) {
                        Text("r(t)=").font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        TextField("3cos(3t)", text: $state.polarRExpr)
                            .textFieldStyle(.plain).font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .padding(3).background(Color.white.opacity(0.65)).clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                    HStack(spacing: 5) {
                        Text("θ ∈ [0,").font(.system(size: 9.5, design: .monospaced))
                        TextField("2pi", text: $state.polarTMax).textFieldStyle(.plain).frame(width: 55).padding(2).background(Color.white.opacity(0.6)).clipShape(RoundedRectangle(cornerRadius: 3))
                        Text("]  \(state.t("(use t for θ)"))").font(.system(size: 9, design: .monospaced)).foregroundStyle(.secondary)
                    }
                }

                HStack(spacing: 5) {
                    Button(state.t("Zoom Std")) { state.graphZoomStandard(); state.graphShowEditor = false }
                    Button(state.t("Zoom Trig")) { state.graphZoomTrig(); state.graphShowEditor = false }
                    Spacer()
                    Toggle(state.t("Zeros/Int"), isOn: $state.graphShowFeatures)
                        .toggleStyle(.button)
                        .font(.system(size: 9, design: .monospaced))
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
            }
            .padding(7)
        }
    }

    // MARK: - G-T Split Table Side Panel (TI-84 Chapter 9)

    private var gtSplitTablePanel: some View {
        let angleUnit: AngleUnit = state.graphUseRadians ? .rad : state.angleUnit
        let primaryExpr = state.graphFunctions.first(where: { $0.isEnabled && !$0.expression.isEmpty })?.expression ?? "sin(x)"
        let step = max(0.25, ((state.graphXMax - state.graphXMin) / 10.0).rounded())
        let start = ceil(state.graphXMin)
        let rows = (try? TableGenerator.generate(fxExpr: primaryExpr, gxExpr: nil, start: start, end: start + step * 10, step: step, angleUnit: angleUnit, engine: state.engine)) ?? []

        return VStack(spacing: 2) {
            HStack {
                Text("X").frame(maxWidth: .infinity, alignment: .leading)
                Text("Y₁").frame(maxWidth: .infinity, alignment: .trailing)
            }
            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
            .padding(.horizontal, 4)
            .padding(.top, 4)
            Divider()
            ScrollView {
                VStack(spacing: 2) {
                    ForEach(rows) { r in
                        HStack {
                            Text(NumberFormatterHelper.formatDecimal(r.x, maxDigits: 4))
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text(r.fx.map { NumberFormatterHelper.formatDecimal($0, maxDigits: 4) } ?? "—")
                                .frame(maxWidth: .infinity, alignment: .trailing)
                        }
                        .font(.system(size: 8.5, design: .monospaced))
                        .padding(.horizontal, 4)
                    }
                }
            }
        }
        .background(Color(red: 0.90, green: 0.93, blue: 0.90))
    }

    // MARK: - Interactive Plot Canvas

    private var plotAreaView: some View {
        let angleUnit: AngleUnit = state.graphUseRadians ? .rad : state.angleUnit
        let activeFuncs = state.graphFunctions.filter { $0.isEnabled && !$0.expression.trimmingCharacters(in: .whitespaces).isEmpty }

        let features: [GraphFeaturePoint] = {
            guard state.graphPlotMode == .function && state.graphShowFeatures else { return [] }
            var pts: [GraphFeaturePoint] = []
            if let first = activeFuncs.first {
                pts += GraphEngine.findZeros(expression: first.expression, xMin: state.graphXMin, xMax: state.graphXMax, angleUnit: angleUnit, engine: state.engine)
            }
            if activeFuncs.count >= 2 {
                pts += GraphEngine.findIntersections(expr1: activeFuncs[0].expression, expr2: activeFuncs[1].expression, xMin: state.graphXMin, xMax: state.graphXMax, angleUnit: angleUnit, engine: state.engine)
            }
            return pts
        }()

        let shadeArea: Double? = {
            guard state.graphPlotMode == .function && state.graphShowShade, let first = activeFuncs.first,
                  let a = try? state.engine.evaluateReal(state.graphShadeA),
                  let b = try? state.engine.evaluateReal(state.graphShadeB) else { return nil }
            let ctx = EvalContext(angleUnit: angleUnit, complexMode: false)
            return try? state.engine.evaluateReal("∫(\(first.expression), \(a), \(b))", context: ctx)
        }()

        return ZStack(alignment: .topLeading) {
            GeometryReader { geo in
                let size = geo.size
                Canvas { ctx, canvasSize in
                    drawGridAndAxes(ctx: ctx, size: canvasSize)

                    if state.graphPlotMode == .function {
                        // Optional Shade Integral under Y1
                        if state.graphShowShade, let first = activeFuncs.first,
                           let aRaw = try? state.engine.evaluateReal(state.graphShadeA),
                           let bRaw = try? state.engine.evaluateReal(state.graphShadeB) {
                            let lo = min(aRaw, bRaw), hi = max(aRaw, bRaw)
                            let segs = GraphEngine.sampleSegments(expression: first.expression, xMin: lo, xMax: hi, yMin: state.graphYMin, yMax: state.graphYMax, samples: 120, angleUnit: angleUnit, engine: state.engine)
                            for seg in segs where seg.count >= 2 {
                                var areaPath = Path()
                                areaPath.move(to: toScreen(seg[0].x, 0, size: canvasSize))
                                for pt in seg { areaPath.addLine(to: toScreen(pt.x, pt.y, size: canvasSize)) }
                                areaPath.addLine(to: toScreen(seg.last!.x, 0, size: canvasSize))
                                areaPath.closeSubpath()
                                ctx.fill(areaPath, with: .color(first.swiftUIColor.opacity(0.22)))
                            }
                        }

                        // Draw Function curves
                        for fn in activeFuncs {
                            let segments = GraphEngine.sampleSegments(expression: fn.expression, xMin: state.graphXMin, xMax: state.graphXMax, yMin: state.graphYMin, yMax: state.graphYMax, samples: max(200, Int(canvasSize.width * 1.5)), angleUnit: angleUnit, engine: state.engine)
                            for seg in segments {
                                var path = Path()
                                for (i, pt) in seg.enumerated() {
                                    let p = toScreen(pt.x, pt.y, size: canvasSize)
                                    if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
                                }
                                ctx.stroke(path, with: .color(fn.swiftUIColor), lineWidth: 2.0)
                            }
                        }

                        // Draw Tangent Line at Trace X
                        if state.graphShowTangent, let first = activeFuncs.first,
                           let tanInfo = GraphEngine.tangentAt(expression: first.expression, x0: state.graphTraceX, angleUnit: angleUnit, engine: state.engine) {
                            let x1 = state.graphXMin
                            let y1 = tanInfo.y0 + tanInfo.slope * (x1 - state.graphTraceX)
                            let x2 = state.graphXMax
                            let y2 = tanInfo.y0 + tanInfo.slope * (x2 - state.graphTraceX)
                            var tPath = Path()
                            tPath.move(to: toScreen(x1, y1, size: canvasSize))
                            tPath.addLine(to: toScreen(x2, y2, size: canvasSize))
                            ctx.stroke(tPath, with: .color(.orange), style: StrokeStyle(lineWidth: 1.5, dash: [5, 3]))
                        }

                        // Draw Zero & Intersection markers
                        for fp in features {
                            let p = toScreen(fp.x, fp.y, size: canvasSize)
                            guard p.x >= -5 && p.x <= canvasSize.width + 5 && p.y >= -5 && p.y <= canvasSize.height + 5 else { continue }
                            let markerColor: Color = fp.kind == .intersection ? .orange : Color(red: 0.12, green: 0.15, blue: 0.18)
                            let rect = CGRect(x: p.x - 3.5, y: p.y - 3.5, width: 7, height: 7)
                            ctx.fill(Path(ellipseIn: rect), with: .color(markerColor))
                            ctx.stroke(Path(ellipseIn: rect), with: .color(.white), lineWidth: 1)
                        }

                        // TRACE crosshair
                        if state.graphTraceEnabled, !activeFuncs.isEmpty {
                            let idx = state.graphTraceFuncIndex % activeFuncs.count
                            let fn = activeFuncs[idx]
                            if let ty = GraphEngine.evaluateAt(expression: fn.expression, x: state.graphTraceX, angleUnit: angleUnit, engine: state.engine) {
                                let p = toScreen(state.graphTraceX, ty, size: canvasSize)
                                var cross = Path()
                                cross.move(to: CGPoint(x: p.x, y: 0)); cross.addLine(to: CGPoint(x: p.x, y: canvasSize.height))
                                cross.move(to: CGPoint(x: 0, y: p.y)); cross.addLine(to: CGPoint(x: canvasSize.width, y: p.y))
                                ctx.stroke(cross, with: .color(fn.swiftUIColor.opacity(0.55)), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                                let dot = CGRect(x: p.x - 4.5, y: p.y - 4.5, width: 9, height: 9)
                                ctx.fill(Path(ellipseIn: dot), with: .color(fn.swiftUIColor))
                                ctx.stroke(Path(ellipseIn: dot), with: .color(.white), lineWidth: 1.5)
                            }
                        }
                    } else if state.graphPlotMode == .parametric {
                        let tMin = (try? state.engine.evaluateReal(state.paramTMin)) ?? 0
                        let tMax = (try? state.engine.evaluateReal(state.paramTMax)) ?? (2 * .pi)
                        let segs = GraphEngine.sampleParametric(xExpr: state.paramXExpr, yExpr: state.paramYExpr, tMin: tMin, tMax: tMax, angleUnit: angleUnit, engine: state.engine)
                        for seg in segs {
                            var path = Path()
                            for (i, pt) in seg.enumerated() {
                                let p = toScreen(pt.x, pt.y, size: canvasSize)
                                if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
                            }
                            ctx.stroke(path, with: .color(Color(red: 0.10, green: 0.45, blue: 0.85)), lineWidth: 2.2)
                        }
                    } else {
                        let tMax = (try? state.engine.evaluateReal(state.polarTMax)) ?? (2 * .pi)
                        let segs = GraphEngine.samplePolar(rExpr: state.polarRExpr, thetaMin: 0, thetaMax: tMax, angleUnit: angleUnit, engine: state.engine)
                        for seg in segs {
                            var path = Path()
                            for (i, pt) in seg.enumerated() {
                                let p = toScreen(pt.x, pt.y, size: canvasSize)
                                if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
                            }
                            ctx.stroke(path, with: .color(Color(red: 0.55, green: 0.18, blue: 0.72)), lineWidth: 2.2)
                        }
                    }
                }
                .background(Color(red: 0.95, green: 0.97, blue: 0.95))
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 1)
                        .onChanged { value in
                            if state.graphTraceEnabled && state.graphPlotMode == .function {
                                let ratio = value.location.x / max(1, size.width)
                                state.graphTraceX = state.graphXMin + ratio * (state.graphXMax - state.graphXMin)
                            } else {
                                if dragHolder.startBounds == nil {
                                    dragHolder.startBounds = (state.graphXMin, state.graphXMax, state.graphYMin, state.graphYMax)
                                }
                                if let b = dragHolder.startBounds {
                                    let dx = -Double(value.translation.width / max(1, size.width)) * (b.1 - b.0)
                                    let dy = Double(value.translation.height / max(1, size.height)) * (b.3 - b.2)
                                    state.graphXMin = b.0 + dx; state.graphXMax = b.1 + dx
                                    state.graphYMin = b.2 + dy; state.graphYMax = b.3 + dy
                                }
                            }
                        }
                        .onEnded { _ in dragHolder.startBounds = nil }
                )
            }

            // Overlays
            VStack {
                HStack {
                    if state.graphPlotMode == .function {
                        HStack(spacing: 3) {
                            ForEach(activeFuncs.prefix(2)) { fn in
                                Text("\(fn.name)=\(fn.expression)")
                                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 4).padding(.vertical, 1.5)
                                    .background(fn.swiftUIColor.opacity(0.88))
                                    .clipShape(RoundedRectangle(cornerRadius: 3))
                                    .lineLimit(1)
                            }
                        }
                    } else if state.graphPlotMode == .parametric {
                        Text("\(state.t("Param")): (\(state.paramXExpr), \(state.paramYExpr))")
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 5).padding(.vertical, 1.5)
                            .background(Color.blue.opacity(0.85))
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                            .lineLimit(1)
                    } else {
                        Text("\(state.t("Polar")): r=\(state.polarRExpr)")
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 5).padding(.vertical, 1.5)
                            .background(Color.purple.opacity(0.85))
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                            .lineLimit(1)
                    }

                    Spacer()
                    HStack(spacing: 3) {
                        miniOverlayBtn("+") { state.graphZoom(factor: 0.72) }
                        miniOverlayBtn("−") { state.graphZoom(factor: 1.38) }
                        miniOverlayBtn("Y=") { state.graphShowEditor = true }
                    }
                }
                .padding(5)

                Spacer()

                // Bottom info bar
                if let area = shadeArea {
                    HStack {
                        Text("∫[\(state.graphShadeA), \(state.graphShadeB)] = \(NumberFormatterHelper.formatDecimal(area, maxDigits: 6))")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color(red: 0.1, green: 0.25, blue: 0.55))
                        Spacer()
                    }
                    .padding(.horizontal, 6).padding(.vertical, 2.5)
                    .background(Color.white.opacity(0.88))
                } else if state.graphTraceEnabled && state.graphPlotMode == .function, !activeFuncs.isEmpty {
                    let idx = state.graphTraceFuncIndex % activeFuncs.count
                    let fn = activeFuncs[idx]
                    let ty = GraphEngine.evaluateAt(expression: fn.expression, x: state.graphTraceX, angleUnit: angleUnit, engine: state.engine)
                    HStack(spacing: 6) {
                        Text("\(state.t("TRACE")) \(fn.name)").font(.system(size: 9, weight: .black, design: .monospaced)).foregroundStyle(fn.swiftUIColor)
                        Text("X=\(NumberFormatterHelper.formatDecimal(state.graphTraceX, maxDigits: 5))")
                        Text("Y=\(ty.map { NumberFormatterHelper.formatDecimal($0, maxDigits: 5) } ?? state.t("undef"))")
                        if state.graphShowTangent, let t = GraphEngine.tangentAt(expression: fn.expression, x0: state.graphTraceX, angleUnit: angleUnit, engine: state.engine) {
                            Text("m=\(NumberFormatterHelper.formatDecimal(t.slope, maxDigits: 4))")
                                .foregroundStyle(.orange)
                        }
                        Spacer()
                    }
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color(red: 0.1, green: 0.12, blue: 0.15))
                    .padding(.horizontal, 6).padding(.vertical, 3)
                    .background(Color.white.opacity(0.88))
                } else if let firstFeature = features.first {
                    HStack(spacing: 6) {
                        Text("\(state.t(firstFeature.kind.rawValue)): \(firstFeature.label)")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color(red: 0.15, green: 0.2, blue: 0.25))
                        if features.count > 1 {
                            Text("+\(features.count - 1)").font(.system(size: 8.5, design: .monospaced)).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(state.t("Drag: Pan")).font(.system(size: 8.5, design: .monospaced)).foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 6).padding(.vertical, 2.5)
                    .background(Color.white.opacity(0.78))
                }
            }
        }
    }

    private func miniOverlayBtn(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(Color(red: 0.12, green: 0.15, blue: 0.2))
                .padding(.horizontal, 5).padding(.vertical, 2)
                .background(Color.white.opacity(0.85))
                .clipShape(RoundedRectangle(cornerRadius: 4))
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.black.opacity(0.2), lineWidth: 0.6))
        }
        .buttonStyle(.plain)
    }

    private func toScreen(_ x: Double, _ y: Double, size: CGSize) -> CGPoint {
        let sx = (x - state.graphXMin) / max(1e-9, state.graphXMax - state.graphXMin) * size.width
        let sy = (1.0 - (y - state.graphYMin) / max(1e-9, state.graphYMax - state.graphYMin)) * size.height
        return CGPoint(x: sx, y: sy)
    }

    private func niceStep(span: Double) -> Double {
        let raw = span / 8.0
        let exp = pow(10.0, floor(log10(max(1e-9, raw))))
        let f = raw / exp
        if f < 1.5 { return 1.0 * exp }
        if f < 3.5 { return 2.0 * exp }
        if f < 7.5 { return 5.0 * exp }
        return 10.0 * exp
    }

    private func drawGridAndAxes(ctx: GraphicsContext, size: CGSize) {
        let xStep = niceStep(span: state.graphXMax - state.graphXMin)
        let yStep = niceStep(span: state.graphYMax - state.graphYMin)
        var gridPath = Path()
        var x = ceil(state.graphXMin / xStep) * xStep
        while x <= state.graphXMax {
            let p = toScreen(x, 0, size: size)
            gridPath.move(to: CGPoint(x: p.x, y: 0)); gridPath.addLine(to: CGPoint(x: p.x, y: size.height))
            x += xStep
        }
        var y = ceil(state.graphYMin / yStep) * yStep
        while y <= state.graphYMax {
            let p = toScreen(0, y, size: size)
            gridPath.move(to: CGPoint(x: 0, y: p.y)); gridPath.addLine(to: CGPoint(x: size.width, y: p.y))
            y += yStep
        }
        ctx.stroke(gridPath, with: .color(Color.black.opacity(0.09)), lineWidth: 0.7)

        let origin = toScreen(0, 0, size: size)
        var axes = Path()
        if origin.y >= 0 && origin.y <= size.height {
            axes.move(to: CGPoint(x: 0, y: origin.y)); axes.addLine(to: CGPoint(x: size.width, y: origin.y))
        }
        if origin.x >= 0 && origin.x <= size.width {
            axes.move(to: CGPoint(x: origin.x, y: 0)); axes.addLine(to: CGPoint(x: origin.x, y: size.height))
        }
        ctx.stroke(axes, with: .color(Color.black.opacity(0.55)), lineWidth: 1.2)
    }
}

@MainActor
private final class DragStateHolder {
    var startBounds: (Double, Double, Double, Double)?
}
