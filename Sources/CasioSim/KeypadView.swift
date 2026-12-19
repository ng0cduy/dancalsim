import SwiftUI
#if os(iOS)
import UIKit
#endif

struct KeyPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1.0)
            .opacity(configuration.isPressed ? 0.85 : 1.0)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                #if os(iOS)
                if pressed {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                }
                #endif
            }
    }
}

struct KeypadView: View {
    @Bindable var state: CalculatorState

    private var pal: ThemePalette { state.palette }
    private var isLight: Bool { pal.isLight }
    private var primaryBlue: Color { pal.primaryKey }
    private var deepBlue: Color { pal.deepKey }
    private var accentClear: Color { pal.accentClear }
    private var shiftLabelColor: Color { pal.shiftLabel }
    private var alphaLabelColor: Color { pal.alphaLabel }

    var body: some View {
        VStack(spacing: 6) {
            tiGraphQuickStrip
            topReplayCluster
            scientificGrid
            numpadGrid
        }
    }

    // MARK: - TI-84 Style Quick Graph Strip (right under LCD)

    private var tiGraphQuickStrip: some View {
        HStack(spacing: 5) {
            tiMiniButton("Y=", active: state.mode == .graph && state.graphShowEditor) {
                state.openMode(.graph)
                state.graphShowEditor.toggle()
            }
            tiMiniButton("GRAPH", active: state.mode == .graph && !state.graphShowEditor) {
                if state.mode == .graph && !state.graphShowEditor {
                    state.openMode(.calculate)
                } else {
                    state.openMode(.graph)
                    state.graphShowEditor = false
                }
            }
            tiMiniButton("TRACE", active: state.mode == .graph && state.graphTraceEnabled) {
                state.openMode(.graph)
                state.graphShowEditor = false
                state.graphTraceEnabled.toggle()
            }
            tiMiniButton("ZOOM", active: false) {
                state.openMode(.graph)
                state.graphShowEditor = false
                state.graphZoomStandard()
            }
            tiMiniButton("CAT", active: state.mode == .catalog) {
                state.openMode(state.mode == .catalog ? state.previousMode : .catalog)
            }
        }
    }

    private func tiMiniButton(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 9.5, weight: .heavy, design: .rounded))
                .foregroundStyle(active ? .white : pal.tiStripInk)
                .frame(maxWidth: .infinity)
                .frame(height: 21)
                .background(active ? pal.tiActiveBg : pal.tiStripBg)
                .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .stroke(pal.keyBorder == .clear ? pal.primaryKey.opacity(0.28) : pal.keyBorder, lineWidth: 0.8)
                )
        }
        .buttonStyle(KeyPressStyle())
    }

    // MARK: - Classic 570ES PLUS Top Cluster (SHIFT/ALPHA | Cross REPLAY | MODE/ON)

    private var topReplayCluster: some View {
        HStack(alignment: .center, spacing: 6) {
            // Left side: SHIFT, ALPHA / CALC, ∫
            VStack(spacing: 5) {
                HStack(spacing: 5) {
                    topSmallKey("SHIFT", topLabel: "SHIFT", labelColor: shiftLabelColor, active: state.isShift) {
                        state.isShift.toggle()
                        if state.isShift { state.isAlpha = false; state.isSto = false }
                    }
                    topSmallKey("ALPHA", topLabel: "ALPHA", labelColor: alphaLabelColor, active: state.isAlpha) {
                        state.isAlpha.toggle()
                        if state.isAlpha { state.isShift = false; state.isSto = false }
                    }
                }
                HStack(spacing: 5) {
                    sciKey("CALC", shift: "SOLVE", alpha: "=") {
                        if state.isShift {
                            state.openShiftSolve()
                        } else if state.isAlpha {
                            state.insert("=")
                        } else {
                            state.openCalcSubstitute()
                        }
                    }
                    sciKey("∫□", shift: "d/dx") {
                        state.insert(state.isShift ? "d/dx(" : "∫(")
                    }
                }
            }
            .frame(maxWidth: .infinity)

            // Center: Iconic 570ES PLUS Cross-Shaped Blue REPLAY Pad
            crossReplayPad

            // Right side: MODE, ON / x⁻¹, log□
            VStack(spacing: 5) {
                HStack(spacing: 5) {
                    topSmallKey("MODE", topLabel: "SETUP", labelColor: shiftLabelColor, active: state.mode == .home || state.mode == .settings) {
                        if state.isShift {
                            state.openMode(.settings)
                        } else {
                            state.openMode(state.mode == .home ? .calculate : .home)
                        }
                    }
                    topSmallKey("ON", topLabel: "ON", labelColor: pal.onLabel, active: false) {
                        state.isSto = false
                        state.allClear()
                        state.openMode(.calculate)
                    }
                }
                HStack(spacing: 5) {
                    sciKey("x", shift: "x⁻¹", alpha: "x!") {
                        if state.isShift {
                            state.insert("⁻¹")
                        } else if state.isAlpha {
                            state.insert("!")
                        } else {
                            state.insert("x")
                        }
                    }
                    sciKey("log□", shift: "Σ") {
                        state.insert(state.isShift ? "Σ(" : "log(")
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var crossReplayPad: some View {
        ZStack {
            // Cross background (iconic Vinacal / 570ES / Flexio shape)
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(pal.dpadBg)
                .frame(width: 82, height: 30)
                .shadow(color: .black.opacity(0.18), radius: 2, y: 1.5)
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(pal.dpadBg)
                .frame(width: 30, height: 82)
                .shadow(color: .black.opacity(0.18), radius: 2, y: 1.5)

            VStack(spacing: 0) {
                dpadArrow("chevron.up") { state.moveUp() }
                HStack(spacing: 0) {
                    dpadArrow("chevron.left") { state.moveCursorLeft() }
                    Button {
                        state.pressOKOrEXE()
                    } label: {
                        Circle()
                            .fill(pal.dpadOkBg)
                            .frame(width: 24, height: 24)
                            .overlay(
                                Text("OK")
                                    .font(.system(size: 8.5, weight: .bold, design: .rounded))
                                    .foregroundStyle(pal.dpadInk.opacity(0.92))
                            )
                    }
                    .buttonStyle(.plain)
                    dpadArrow("chevron.right") { state.moveCursorRight() }
                }
                dpadArrow("chevron.down") { state.moveDown() }
            }
        }
        .frame(width: 86, height: 86)
    }

    private func dpadArrow(_ sf: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: sf)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(pal.dpadInk)
                .frame(width: 26, height: 26)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Classic 570ES PLUS Scientific Block (3 rows × 6 cols)

    private var scientificGrid: some View {
        VStack(spacing: 4) {
            // Row 1: Fraction, Root, x², x□, log, ln
            HStack(spacing: 5) {
                sciKey("□/□", shift: "a b/c") {
                    if state.isShift {
                        state.cycleFormat()
                        state.isShift = false
                    } else {
                        state.insertTemplate(.frac)
                    }
                }
                sciKey("√□", shift: "∛□") {
                    if state.isShift { state.insert("∛(") } else { state.insertTemplate(.sqrt) }
                }
                sciKey("x²", shift: "x³") {
                    state.insert(state.isShift ? "³" : "²")
                }
                sciKey("x□", shift: "ⁿ√") {
                    if state.isShift { state.insert("nthRoot(") } else { state.insertTemplate(.pow) }
                }
                sciKey("log", shift: "10ˣ") {
                    if state.isShift { state.insertTemplate(.pow, before: "10") } else { state.insert("log(") }
                }
                sciKey("ln", shift: "eˣ") {
                    if state.isShift { state.insertTemplate(.pow, before: "e") } else { state.insert("ln(") }
                }
            }

            // Row 2: (-)[A], D/R/G[B], hyp[C], sin[D], cos[E], tan[F]
            HStack(spacing: 5) {
                sciKey("(−)", shift: "abs", alpha: "A", varKey: "A") {
                    state.insert(state.isShift ? "abs(" : "-")
                }
                sciKey("D/R/G", shift: "∠", alpha: "B", varKey: "B") {
                    if state.isShift {
                        state.insert("∠")
                    } else {
                        state.cycleAngleUnit()
                    }
                }
                sciKey("hyp", shift: "i", alpha: "C", varKey: "C", active: state.isHyp) {
                    if state.isShift {
                        state.insert("i")
                    } else {
                        state.isHyp.toggle()
                    }
                }
                sciKey("sin", shift: "sin⁻¹", alpha: "D", varKey: "D") {
                    if state.isHyp {
                        state.insert(state.isShift ? "asinh(" : "sinh(")
                    } else {
                        state.insert(state.isShift ? "sin⁻¹(" : "sin(")
                    }
                }
                sciKey("cos", shift: "cos⁻¹", alpha: "E", varKey: "E") {
                    if state.isHyp {
                        state.insert(state.isShift ? "acosh(" : "cosh(")
                    } else {
                        state.insert(state.isShift ? "cos⁻¹(" : "cos(")
                    }
                }
                sciKey("tan", shift: "tan⁻¹", alpha: "F", varKey: "F") {
                    if state.isHyp {
                        state.insert(state.isShift ? "atanh(" : "tanh(")
                    } else {
                        state.insert(state.isShift ? "tan⁻¹(" : "tan(")
                    }
                }
            }

            // Row 3: STO/RECALL, ENG, ([x], )[y], S⇔D[z], M+[M]
            HStack(spacing: 5) {
                sciKey("STO", shift: "RECALL", active: state.isSto) {
                    if state.isShift || state.isSto {
                        state.isShift = false
                        state.isSto = false
                        state.openMode(.varsMenu)
                    } else {
                        state.isSto = true
                        state.isShift = false
                        state.isAlpha = false
                    }
                }
                sciKey("ENG", shift: "e", alpha: "i") {
                    if state.isShift {
                        state.insert("e")
                    } else if state.isAlpha {
                        state.insert("i")
                    } else {
                        state.displayFormat = state.displayFormat == .engineering ? .standard : .engineering
                        if let v = state.lastResult { state.formattedResult = state.formatValue(v) }
                    }
                }
                sciKey("(", shift: "%", alpha: "x", varKey: "x") {
                    state.insert(state.isShift ? "%" : "(")
                }
                sciKey(")", shift: ",", alpha: "y", varKey: "y") {
                    state.insert(state.isShift ? "," : ")")
                }
                sciKey("S⇔D", shift: "FMT", alpha: "z", varKey: "z") {
                    if state.isShift {
                        state.cycleFormat()
                        state.isShift = false
                    } else {
                        state.toggleSD()
                    }
                }
                sciKey("M+", shift: "M−", alpha: "M", varKey: "M") {
                    state.addToM(state.isShift ? -1.0 : 1.0)
                    state.isShift = false
                }
            }
        }
    }

    // MARK: - Classic 570ES PLUS Numpad (4 rows × 5 cols)

    private var numpadGrid: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                numKey("7", shift: "CONST") {
                    if state.isShift { state.openMode(.constMenu) } else { state.insert("7") }
                }
                numKey("8", shift: "CONV") {
                    if state.isShift { state.openMode(.convMenu) } else { state.insert("8") }
                }
                numKey("9", shift: "STO") {
                    if state.isShift { state.openMode(.varsMenu) } else { state.insert("9") }
                }
                clearKey("DEL", shift: "INS") { state.backspace() }
                clearKey("AC", shift: "OFF") { state.allClear() }
            }
            HStack(spacing: 6) {
                numKey("4", shift: "MATRIX") {
                    if state.isShift { state.openMode(.matrix) } else { state.insert("4") }
                }
                numKey("5", shift: "VECTOR") {
                    if state.isShift { state.openMode(.vector) } else { state.insert("5") }
                }
                numKey("6", shift: "EQN") {
                    if state.isShift { state.openMode(.equation) } else { state.insert("6") }
                }
                opKey("×", shift: "nPr") { state.insert(state.isShift ? "P" : "×") }
                opKey("÷", shift: "nCr") { state.insert(state.isShift ? "C" : "÷") }
            }
            HStack(spacing: 6) {
                numKey("1", shift: "STAT") {
                    if state.isShift { state.openMode(.stat) } else { state.insert("1") }
                }
                numKey("2", shift: "CMPLX") {
                    if state.isShift { state.openMode(.complex) } else { state.insert("2") }
                }
                numKey("3", shift: "BASE") {
                    if state.isShift { state.openMode(.baseN) } else { state.insert("3") }
                }
                opKey("+", shift: "Pol") { state.insert("+") }
                opKey("−", shift: "Rec") { state.insert("−") }
            }
            HStack(spacing: 6) {
                numKey("0", shift: "Rnd") { state.insert("0") }
                numKey(".", shift: "Ran#") { state.insert(state.isShift ? "Ran#" : ".") }
                numKey("×10ˣ", shift: "π", fontSize: 12) { if state.isShift { state.insert("π") } else { state.insertTemplate(.pow, before: "×10") } }
                opKey("Ans", shift: "PreAns", fontSize: 13) { state.insert(state.isShift ? "PreAns" : "Ans") }
                equalsKey("=") { state.pressOKOrEXE() }
            }
        }
    }

    // MARK: - Button Components

    private func topSmallKey(_ title: String, topLabel: String, labelColor: Color, active: Bool, action: @escaping () -> Void) -> some View {
        VStack(spacing: 1) {
            Text(topLabel)
                .font(.system(size: 8, weight: .bold, design: .rounded))
                .foregroundStyle(labelColor)
            Button(action: action) {
                Text(title)
                    .font(.system(size: 9.5, weight: .bold, design: .rounded))
                    .foregroundStyle(active ? .white : pal.topKeyInk)
                    .frame(maxWidth: .infinity)
                    .frame(height: 22)
                    .background(active ? Color(red: 0.90, green: 0.56, blue: 0.12) : pal.topKey)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(pal.keyBorder, lineWidth: 0.8)
                    )
                    .shadow(color: .black.opacity(0.16), radius: 1, y: 1)
            }
            .buttonStyle(KeyPressStyle())
        }
    }

    private func sciKey(_ title: String, shift: String, alpha: String = "", varKey: String? = nil, active: Bool = false, action: @escaping () -> Void) -> some View {
        let isBlueVar = (varKey != nil && ["A", "B", "C", "D", "E", "F"].contains(varKey!))
        return VStack(spacing: 1) {
            HStack(spacing: 2) {
                Text(shift)
                    .font(.system(size: 7.8, weight: .bold, design: .rounded))
                    .foregroundStyle(shiftLabelColor)
                if !alpha.isEmpty {
                    Spacer(minLength: 1)
                    Text(alpha)
                        .font(.system(size: 8.2, weight: .heavy, design: .rounded))
                        .foregroundStyle(isBlueVar ? Color(red: 0.184, green: 0.427, blue: 0.710) : alphaLabelColor)
                }
            }
            .padding(.horizontal, 1)
            .lineLimit(1)
            .minimumScaleFactor(0.65)

            Button {
                if let v = varKey, state.isSto {
                    state.storeCurrentValue(to: v)
                } else if let v = varKey, state.isAlpha {
                    state.insert(v)
                } else {
                    action()
                }
            } label: {
                Text(title)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(active ? .white : pal.deepKeyInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity)
                    .frame(height: 26)
                    .background(active ? Color(red: 0.85, green: 0.52, blue: 0.12) : deepBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .stroke(pal.keyBorder, lineWidth: 0.8)
                    )
                    .shadow(color: .black.opacity(0.16), radius: 1, y: 1)
            }
            .buttonStyle(KeyPressStyle())
        }
    }

    private func numKey(_ title: String, shift: String, fontSize: CGFloat = 17, action: @escaping () -> Void) -> some View {
        VStack(spacing: 1) {
            Text(shift)
                .font(.system(size: 7.5, weight: .bold, design: .rounded))
                .foregroundStyle(shiftLabelColor)
                .lineLimit(1)
            Button(action: action) {
                Text(title)
                    .font(.system(size: fontSize, weight: .bold, design: .rounded))
                    .foregroundStyle(pal.primaryKeyInk)
                    .frame(maxWidth: .infinity)
                    .frame(height: 36)
                    .background(primaryBlue)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .stroke(pal.keyBorder, lineWidth: 0.9)
                    )
                    .shadow(color: .black.opacity(0.16), radius: 1.2, y: 1.5)
            }
            .buttonStyle(KeyPressStyle())
        }
    }

    private func opKey(_ title: String, shift: String, fontSize: CGFloat = 18, action: @escaping () -> Void) -> some View {
        VStack(spacing: 1) {
            Text(shift)
                .font(.system(size: 7.5, weight: .bold, design: .rounded))
                .foregroundStyle(shiftLabelColor)
                .lineLimit(1)
            Button(action: action) {
                Text(title)
                    .font(.system(size: fontSize, weight: .bold, design: .rounded))
                    .foregroundStyle(pal.opKeyInk)
                    .frame(maxWidth: .infinity)
                    .frame(height: 36)
                    .background(pal.opKey)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .stroke(pal.keyBorder, lineWidth: 0.9)
                    )
                    .shadow(color: .black.opacity(0.16), radius: 1.2, y: 1.5)
            }
            .buttonStyle(KeyPressStyle())
        }
    }

    private func clearKey(_ title: String, shift: String, action: @escaping () -> Void) -> some View {
        VStack(spacing: 1) {
            Text(shift)
                .font(.system(size: 7.5, weight: .bold, design: .rounded))
                .foregroundStyle(shiftLabelColor)
                .lineLimit(1)
            Button(action: action) {
                Text(title)
                    .font(.system(size: 13.5, weight: .heavy, design: .rounded))
                    .foregroundStyle(pal.accentClearInk)
                    .frame(maxWidth: .infinity)
                    .frame(height: 36)
                    .background(accentClear)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .stroke(Color.white.opacity(0.45), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.18), radius: 1.2, y: 1.5)
            }
            .buttonStyle(KeyPressStyle())
        }
    }

    private func equalsKey(_ title: String, action: @escaping () -> Void) -> some View {
        VStack(spacing: 1) {
            Text(" ")
                .font(.system(size: 7.5))
            Button(action: action) {
                Text(title)
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundStyle(pal.eqKeyInk)
                    .frame(maxWidth: .infinity)
                    .frame(height: 36)
                    .background(pal.eqKey)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .stroke(pal.keyBorder, lineWidth: 0.9)
                    )
                    .shadow(color: .black.opacity(0.18), radius: 1.5, y: 1.5)
            }
            .buttonStyle(KeyPressStyle())
        }
    }
}
