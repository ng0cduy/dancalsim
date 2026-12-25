import SwiftUI
import UIKit
import CasioMathCore

@main
struct CasioSimiOSApp: App {
    private let state = CalculatorState()

    var body: some Scene {
        WindowGroup {
            iOSCalculatorShellView(state: state)
        }
    }
}

struct iOSCalculatorShellView: View {
    @Bindable var state: CalculatorState

    private var pal: ThemePalette { state.palette }
    private var isLight: Bool { pal.isLight }

    var body: some View {
        GeometryReader { geo in
            let isLandscapeWide = geo.size.width > geo.size.height && geo.size.width >= 660
            ZStack {
                LinearGradient(colors: [pal.bodyTop, pal.bodyBottom], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()

                if isLandscapeWide {
                    // iPhone Landscape / iPad Split Studio Layout
                    HStack(alignment: .center, spacing: 12) {
                        VStack(spacing: 6) {
                            headerBar
                            ScrollView(.vertical, showsIndicators: false) {
                                KeypadView(state: state)
                            }
                        }
                        .frame(width: min(390, geo.size.width * 0.48))
                        .padding(10)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(isLight ? Color.white.opacity(0.65) : Color.white.opacity(0.05))
                        )

                        LCDScreenView(state: state)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                } else {
                    // iPhone 14 Portrait (390x844) Native Layout
                    VStack(spacing: 8) {
                        headerBar
                        LCDScreenView(state: state)
                            .frame(
                                minHeight: state.mode == .graph ? 225 : 165,
                                maxHeight: state.mode == .graph ? 340 : 250
                            )
                            .animation(.easeInOut(duration: 0.18), value: state.mode == .graph)
                        KeypadView(state: state)
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: 430)
                    .padding(.horizontal, 12)
                    .padding(.top, 6)
                    .padding(.bottom, 8)
                }
            }
        }
        .preferredColorScheme(isLight ? .light : .dark)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(state.t("Done")) {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
            }
        }
    }

    private var headerBar: some View {
        HStack(alignment: .center, spacing: 6) {
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    Text("DAN CAL SIM")
                        .font(.system(size: 13, weight: .black, design: .default))
                        .tracking(1.0)
                        .foregroundStyle(pal.brandMain)
                    Text("dan-001")
                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                        .italic()
                        .foregroundStyle(pal.brandAccent)
                }
                Text(state.t("iOS NATIVE · TI-84 GRAPH"))
                    .font(.system(size: 8, weight: .semibold, design: .monospaced))
                    .foregroundStyle(isLight ? Color.black.opacity(0.45) : .white.opacity(0.45))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)

            Spacer(minLength: 0)

            LanguageAndGuideButtons(state: state, size: 28)

            // Quick Theme Cycle (T1 Red & White -> White & Blue -> Dark -> Custom)
            Button {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                state.cycleTheme()
            } label: {
                Image(systemName: "paintpalette.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isLight ? pal.brandMain : .white.opacity(0.85))
                    .frame(width: 28, height: 28)
                    .background(isLight ? Color.black.opacity(0.06) : Color.white.opacity(0.12))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)

            // Copy Result
            Button {
                let text = state.formattedResult.isEmpty ? state.expression : state.formattedResult
                guard !text.isEmpty else { return }
                UIPasteboard.general.string = text
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            } label: {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isLight ? pal.brandAccent : .white.opacity(0.7))
                    .frame(width: 28, height: 28)
                    .background(isLight ? Color.black.opacity(0.06) : Color.white.opacity(0.10))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
    }
}
