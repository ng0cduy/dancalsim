import SwiftUI
import AppKit
import CasioMathCore

@main
struct CasioSimApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    private let state = CalculatorState()

    var body: some Scene {
        WindowGroup("Dan Cal Sim — dan-001") {
            CalculatorShellView(state: state)
                .frame(minWidth: 345, idealWidth: 395, minHeight: 685, idealHeight: 755)
                .background(WindowAccessor(alwaysOnTop: state.alwaysOnTop))
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 395, height: 755)
        .commands {
            CommandGroup(replacing: .pasteboard) {
                Button(state.t("Copy Result")) {
                    copyResult()
                }
                .keyboardShortcut("c", modifiers: .command)

                Button(state.t("Paste Expression")) {
                    if let str = NSPasteboard.general.string(forType: .string) {
                        for ch in str { state.insert(String(ch)) }
                    }
                }
                .keyboardShortcut("v", modifiers: .command)
            }
            CommandMenu(state.t("Calculator")) {
                Button(state.t("HOME")) { state.openMode(.home) }
                    .keyboardShortcut("h", modifiers: [.command, .shift])
                Button(state.t("Toggle Always on Top")) { state.alwaysOnTop.toggle() }
                    .keyboardShortcut("t", modifiers: [.command, .shift])
                Button(state.t("Toggle S⇔D Format")) { state.toggleSD() }
                    .keyboardShortcut("d", modifiers: .command)
                Divider()
                Button(state.t("Clear All (AC)")) { state.allClear() }
                    .keyboardShortcut(.escape, modifiers: [])
            }
        }
    }

    private func copyResult() {
        let text = state.formattedResult.isEmpty ? state.expression : state.formattedResult
        guard !text.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

@MainActor
private final class KeyMonitorHolder {
    var monitor: Any?
}

struct CalculatorShellView: View {
    @Bindable var state: CalculatorState
    private let keyHolder = KeyMonitorHolder()

    private var pal: ThemePalette { state.palette }
    private var isLight: Bool { pal.isLight }
    private var bodyTop: Color { pal.bodyTop }
    private var bodyBottom: Color { pal.bodyBottom }

    var body: some View {
        GeometryReader { geo in
            let isWide = geo.size.width >= 760
            ZStack {
                LinearGradient(colors: [bodyTop, bodyBottom], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()

                if isWide {
                    // Wide / Maximized Studio Layout: Ergonomic Keypad on Left + Large LCD/Graph Workspace on Right
                    HStack(alignment: .center, spacing: 16) {
                        VStack(spacing: 10) {
                            headerBar
                            Spacer(minLength: 4)
                            KeypadView(state: state)
                            Spacer(minLength: 4)
                        }
                        .frame(width: 390)
                        .padding(14)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(isLight ? Color.white.opacity(0.65) : Color.white.opacity(0.04))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(isLight ? Color.black.opacity(0.08) : Color.white.opacity(0.08), lineWidth: 1)
                                )
                        )

                        LCDScreenView(state: state)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .padding(18)
                } else {
                    // Compact Portrait Calculator Layout (capped width so keys never stretch awkwardly)
                    VStack(spacing: 8) {
                        headerBar
                        LCDScreenView(state: state)
                            .frame(
                                minHeight: state.mode == .graph ? 210 : 150,
                                maxHeight: state.mode == .graph ? 360 : 240
                            )
                            .animation(.easeInOut(duration: 0.18), value: state.mode == .graph)
                        KeypadView(state: state)
                    }
                    .frame(maxWidth: 430, maxHeight: .infinity, alignment: .top)
                    .padding(.horizontal, 14)
                    .padding(.top, 10)
                    .padding(.bottom, 12)
                }
            }
        }
        .onAppear { installKeyMonitor() }
        .onDisappear { removeKeyMonitor() }
    }

    // MARK: - Top Header (570ES PLUS II White/Blue Aesthetic + Pin/Theme/Copy)

    private var headerBar: some View {
        HStack(alignment: .center, spacing: 6) {
            Spacer().frame(width: 56)

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    Text("DAN CAL SIM")
                        .font(.system(size: 12.5, weight: .black, design: .default))
                        .tracking(1.0)
                        .foregroundStyle(pal.brandMain)
                        .layoutPriority(1)
                    Text("dan-001")
                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                        .italic()
                        .foregroundStyle(pal.brandAccent)
                }
                Text(state.t("NATURAL-V.P.A.M · TI-GRAPH"))
                    .font(.system(size: 8, weight: .semibold, design: .monospaced))
                    .foregroundStyle(isLight ? Color.black.opacity(0.45) : .white.opacity(0.45))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)

            Spacer(minLength: 0)

            LanguageAndGuideButtons(state: state, size: 22)

            // Quick Theme Cycle (White/Blue -> White/Red -> Dark -> Custom)
            Button {
                state.cycleTheme()
            } label: {
                Image(systemName: "paintpalette.fill")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(isLight ? pal.brandMain : .white.opacity(0.85))
                    .frame(width: 22, height: 22)
                    .background(isLight ? Color.black.opacity(0.06) : Color.white.opacity(0.12))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .help("\(state.t("Cycle Theme")): \(state.t(state.theme.rawValue))")

            // Quick Pin (Always on Top)
            Button {
                state.alwaysOnTop.toggle()
            } label: {
                Image(systemName: state.alwaysOnTop ? "pin.fill" : "pin")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(state.alwaysOnTop ? Color(red: 0.85, green: 0.48, blue: 0.05) : (isLight ? Color(red: 0.12, green: 0.36, blue: 0.68) : .white.opacity(0.65)))
                    .frame(width: 22, height: 22)
                    .background(isLight ? Color.black.opacity(0.06) : Color.white.opacity(0.08))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .help("\(state.t("Always on Top")) (⇧⌘T)")

            // Quick Copy
            Button {
                let text = state.formattedResult.isEmpty ? state.expression : state.formattedResult
                guard !text.isEmpty else { return }
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(text, forType: .string)
            } label: {
                Image(systemName: "doc.on.doc")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(isLight ? Color(red: 0.12, green: 0.36, blue: 0.68) : .white.opacity(0.65))
                    .frame(width: 22, height: 22)
                    .background(isLight ? Color.black.opacity(0.06) : Color.white.opacity(0.08))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .help("\(state.t("Copy Result")) (⌘C)")
        }
    }

    // MARK: - Hardware Keyboard Support

    private func installKeyMonitor() {
        guard keyHolder.monitor == nil else { return }
        keyHolder.monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            // Let Command shortcuts pass through to menu bar
            if event.modifierFlags.contains(.command) {
                return event
            }

            // Do not hijack keyboard when user is typing in a TextField (Equation/Matrix/Table/Base-N)
            if let responder = NSApp.keyWindow?.firstResponder, responder is NSTextView {
                if event.keyCode == 53 { // Escape exits field / goes back
                    NSApp.keyWindow?.makeFirstResponder(nil)
                    return nil
                }
                return event
            }

            // The guide has its own Esc
            if state.helpOpen { return event }

            switch event.keyCode {
            case 36, 76: // Return / Numpad Enter
                state.pressOKOrEXE()
                return nil
            case 51: // Backspace
                state.backspace()
                return nil
            case 53: // Escape
                state.allClear()
                return nil
            case 123: // Left
                state.moveCursorLeft()
                return nil
            case 124: // Right
                state.moveCursorRight()
                return nil
            case 125: // Down
                state.moveDown()
                return nil
            case 126: // Up
                state.moveUp()
                return nil
            default:
                break
            }

            guard let chars = event.charactersIgnoringModifiers, !chars.isEmpty else {
                return event
            }

            if state.inMenu {
                state.pick(chars == "x" ? chars : chars.uppercased())
                return nil
            }

            switch chars {
            case "0", "1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "(", ")", ",", "!", "%", "x", "i":
                state.insert(chars)
                return nil
            case "^":
                state.insertTemplate(.pow)
                return nil
            case "+":
                state.insert("+")
                return nil
            case "-":
                state.insert("−")
                return nil
            case "*":
                state.insert("×")
                return nil
            case "/":
                state.insertTemplate(.frac)
                return nil
            case "=":
                state.pressOKOrEXE()
                return nil
            case "p":
                state.insert("π")
                return nil
            case "s":
                state.insert("sin(")
                return nil
            case "c":
                state.insert("cos(")
                return nil
            case "t":
                state.insert("tan(")
                return nil
            case "r":
                state.insertTemplate(.sqrt)
                return nil
            case "l":
                state.insert("ln(")
                return nil
            default:
                return event
            }
        }
    }

    private func removeKeyMonitor() {
        if let monitor = keyHolder.monitor {
            NSEvent.removeMonitor(monitor)
            keyHolder.monitor = nil
        }
    }
}

struct WindowAccessor: NSViewRepresentable {
    let alwaysOnTop: Bool

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            applyWindowSettings(view.window)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            applyWindowSettings(nsView.window)
        }
    }

    private func applyWindowSettings(_ window: NSWindow?) {
        guard let window else { return }
        window.level = alwaysOnTop ? .floating : .normal
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
    }
}
