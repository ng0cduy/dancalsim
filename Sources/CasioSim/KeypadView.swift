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
                    topSmallKey("SHIFT", .shift, topLabel: "SHIFT", labelColor: shiftLabelColor, active: state.isShift)
                    topSmallKey("ALPHA", .alpha, topLabel: "ALPHA", labelColor: alphaLabelColor, active: state.isAlpha)
                }
                HStack(spacing: 5) {
                    sciKey("CALC", .calc, shift: "SOLVE", alpha: "=")
                    sciKey("∫□", .intg, shift: "d/dx")
                }
            }
            .frame(maxWidth: .infinity)

            // Center: Iconic 570ES PLUS Cross-Shaped Blue REPLAY Pad
            crossReplayPad

            // Right side: MODE, ON / x⁻¹, log□
            VStack(spacing: 5) {
                HStack(spacing: 5) {
                    topSmallKey("MODE", .mode, topLabel: "SETUP", labelColor: shiftLabelColor, active: state.mode == .home || state.mode == .settings)
                    topSmallKey("ON", .on, topLabel: "ON", labelColor: pal.onLabel, active: false)
                }
                HStack(spacing: 5) {
                    sciKey("x", .varx, shift: "x⁻¹", alpha: "x!")
                    sciKey("log□", .logb, shift: "Σ")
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
                dpadArrow("chevron.up", .up)
                HStack(spacing: 0) {
                    dpadArrow("chevron.left", .left)
                    Button {
                        state.press(.eq)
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
                    dpadArrow("chevron.right", .right)
                }
                dpadArrow("chevron.down", .down)
            }
        }
        .frame(width: 86, height: 86)
    }

    private func dpadArrow(_ sf: String, _ key: CalcKey) -> some View {
        Button { state.press(key) } label: {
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
                sciKey("□/□", .frac, shift: "a b/c")
                sciKey("√□", .sqrt, shift: "∛□")
                sciKey("x²", .sq, shift: "x³")
                sciKey("x□", .pow, shift: "ⁿ√")
                sciKey("log", .log, shift: "10ˣ")
                sciKey("ln", .ln, shift: "eˣ")
            }

            // Row 2: (-)[A], D/R/G[B], hyp[C], sin[D], cos[E], tan[F]
            HStack(spacing: 5) {
                sciKey("(−)", .neg, shift: "abs", alpha: "A")
                sciKey("D/R/G", .drg, shift: "∠", alpha: "B")
                sciKey("hyp", .hyp, shift: "i", alpha: "C", active: state.isHyp)
                sciKey("sin", .sin, shift: "sin⁻¹", alpha: "D")
                sciKey("cos", .cos, shift: "cos⁻¹", alpha: "E")
                sciKey("tan", .tan, shift: "tan⁻¹", alpha: "F")
            }

            // Row 3: STO/RECALL, ENG, ([x], )[y], S⇔D[z], M+[M]
            HStack(spacing: 5) {
                sciKey("STO", .sto, shift: "RECALL", active: state.isSto)
                sciKey("ENG", .eng, shift: "e", alpha: "i")
                sciKey("(", .lp, shift: "%", alpha: "x")
                sciKey(")", .rp, shift: ",", alpha: "y")
                sciKey("S⇔D", .sd, shift: "FMT", alpha: "z")
                sciKey("M+", .mplus, shift: "M−", alpha: "M")
            }
        }
    }

    // MARK: - Classic 570ES PLUS Numpad (4 rows × 5 cols)

    private var numpadGrid: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                numKey("7", .d7, shift: "CONST")
                numKey("8", .d8, shift: "CONV")
                numKey("9", .d9, shift: "STO")
                clearKey("DEL", .del, shift: "INS")
                clearKey("AC", .ac, shift: "OFF")
            }
            HStack(spacing: 6) {
                numKey("4", .d4, shift: "MATRIX")
                numKey("5", .d5, shift: "VECTOR")
                numKey("6", .d6, shift: "EQN")
                opKey("×", .mul, shift: "nPr")
                opKey("÷", .div, shift: "nCr")
            }
            HStack(spacing: 6) {
                numKey("1", .d1, shift: "STAT")
                numKey("2", .d2, shift: "CMPLX")
                numKey("3", .d3, shift: "BASE")
                opKey("+", .add, shift: "Pol")
                opKey("−", .sub, shift: "Rec")
            }
            HStack(spacing: 6) {
                numKey("0", .d0, shift: "Rnd")
                numKey(".", .dot, shift: "Ran#")
                numKey("×10ˣ", .exp10, shift: "π", fontSize: 12)
                opKey("Ans", .ans, shift: "PreAns", fontSize: 13)
                equalsKey("=", .eq)
            }
        }
    }

    // MARK: - Button Components

    private func topSmallKey(_ title: String, _ key: CalcKey, topLabel: String, labelColor: Color, active: Bool) -> some View {
        VStack(spacing: 1) {
            Text(topLabel)
                .font(.system(size: 8, weight: .bold, design: .rounded))
                .foregroundStyle(labelColor)
            Button { state.press(key) } label: {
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

    private func sciKey(_ title: String, _ key: CalcKey, shift: String, alpha: String = "", active: Bool = false) -> some View {
        let isBlueVar = ["A", "B", "C", "D", "E", "F"].contains(alpha)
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

            Button { state.press(key) } label: {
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

    private func numKey(_ title: String, _ key: CalcKey, shift: String, fontSize: CGFloat = 17) -> some View {
        VStack(spacing: 1) {
            Text(shift)
                .font(.system(size: 7.5, weight: .bold, design: .rounded))
                .foregroundStyle(shiftLabelColor)
                .lineLimit(1)
            Button { state.press(key) } label: {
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

    private func opKey(_ title: String, _ key: CalcKey, shift: String, fontSize: CGFloat = 18) -> some View {
        VStack(spacing: 1) {
            Text(shift)
                .font(.system(size: 7.5, weight: .bold, design: .rounded))
                .foregroundStyle(shiftLabelColor)
                .lineLimit(1)
            Button { state.press(key) } label: {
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

    private func clearKey(_ title: String, _ key: CalcKey, shift: String) -> some View {
        VStack(spacing: 1) {
            Text(shift)
                .font(.system(size: 7.5, weight: .bold, design: .rounded))
                .foregroundStyle(shiftLabelColor)
                .lineLimit(1)
            Button { state.press(key) } label: {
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

    private func equalsKey(_ title: String, _ key: CalcKey) -> some View {
        VStack(spacing: 1) {
            Text(" ")
                .font(.system(size: 7.5))
            Button { state.press(key) } label: {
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
