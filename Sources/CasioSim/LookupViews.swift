import SwiftUI
import CasioMathCore

/// Elements, constants and unit conversions. Tapping an item types it into the calculation.
struct LookupHostView: View {
    @Bindable var state: CalculatorState
    let lcdInk: Color
    let lcdMutedInk: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            switch state.mode {
            case .elements: elementsView
            case .constMenu: constantsView
            case .convMenu: conversionsView
            default: EmptyView()
            }
        }
        .padding(7)
    }

    private var elementsView: some View {
        let found = Lookup.searchElements(state.elementQuery)
        return VStack(spacing: 5) {
            field(state.t("Z, symbol or name (79, Au, gold)"), text: $state.elementQuery)
                #if os(iOS)
                .textInputAutocapitalization(.never)
                #endif
                .autocorrectionDisabled()
            ScrollView {
                LazyVStack(spacing: 3) {
                    if found.isEmpty { Text(state.t("Not found")).font(.system(size: 11, design: .monospaced)) }
                    ForEach(found, id: \.z) { e in
                        row("\(e.z) \(e.symbol)", e.name(state.lang), e.unstable ? "[\(e.mass)]" : e.mass) {
                            state.insertLookup("(\(e.mass))")
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var constantsView: some View {
        if let g = state.constGroup {
            let group = Lookup.constantGroups[g]
            backBar(group.name(state.lang))
            ScrollView {
                LazyVStack(spacing: 3) {
                    ForEach(Array(group.items.enumerated()), id: \.offset) { i, c in
                        row("\(CalculatorState.menuKeys[i]) \(c.sym)", c.name(state.lang), "\(c.val.replacingOccurrences(of: "E", with: "×10^")) \(c.unit)") {
                            state.pick(CalculatorState.menuKeys[i])
                        }
                    }
                }
            }
        } else {
            categories(Lookup.constantGroups.map { $0.name(state.lang) })
        }
    }

    @ViewBuilder
    private var conversionsView: some View {
        if let g = state.convGroup {
            let group = Lookup.unitGroups[g]
            backBar(group.name(state.lang))
            ScrollView {
                VStack(spacing: 6) {
                    grid(group.cmds)
                    HStack(spacing: 4) {
                        field("100", text: $state.convInput)
                        unitPicker($state.convFrom, group)
                        Button { swap(&state.convFrom, &state.convTo) } label: { Image(systemName: "arrow.left.arrow.right") }
                            .buttonStyle(.bordered)
                            .controlSize(.mini)
                            .accessibilityLabel(state.t("Swap direction"))
                        unitPicker($state.convTo, group)
                    }
                    HStack {
                        let v = state.convertedValue.map { ComplexNumber($0).formatted(mode: .decimal) }
                        Text(v.map { "= \($0) \(group.units[state.convTo].sym)" } ?? "—")
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .textSelection(.enabled)
                        Spacer()
                        Button(state.t("Insert")) {
                            if let v = state.convertedValue { state.insertLookup("(\(ComplexNumber(v).formatted(mode: .decimal)))", value: "(\(plain(v)))") }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(lcdInk)
                        .controlSize(.mini)
                        .disabled(v == nil)
                    }
                }
            }
        } else {
            categories(Lookup.unitGroups.map { $0.name(state.lang) })
        }
    }

    /// The engine reads exponents as 1E-20, Swift writes 1e-20.
    private func plain(_ v: Double) -> String { "\(v)".uppercased() }

    // MARK: Pieces

    private func categories(_ names: [String]) -> some View { ScrollView { grid(names) } }

    private func grid(_ names: [String]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 4), GridItem(.flexible(), spacing: 4)], spacing: 4) {
            ForEach(Array(names.enumerated()), id: \.offset) { i, name in
                Button { state.pick(CalculatorState.menuKeys[i]) } label: {
                    HStack(spacing: 5) {
                        Text(CalculatorState.menuKeys[i]).foregroundStyle(lcdMutedInk)
                        Text(name).lineLimit(1).minimumScaleFactor(0.7)
                        Spacer(minLength: 0)
                    }
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 6)
                    .background(lcdInk.opacity(0.07))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func backBar(_ title: String) -> some View {
        HStack(spacing: 6) {
            Button("◀") { state.press(.left) }
                .buttonStyle(.bordered)
                .controlSize(.mini)
                .accessibilityLabel(state.t("Back"))
            Text(title).font(.system(size: 11, weight: .bold, design: .monospaced))
        }
    }

    private func row(_ lead: String, _ name: String, _ value: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(lead)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .frame(width: 58, alignment: .leading)
                Text(name)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(lcdMutedInk)
                    .minimumScaleFactor(0.75)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(value)
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .minimumScaleFactor(0.7)
            }
            .lineLimit(1)
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .background(lcdInk.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func field(_ prompt: String, text: Binding<String>) -> some View {
        TextField(prompt, text: text)
            .textFieldStyle(.plain)
            .font(.system(size: 12, weight: .bold, design: .monospaced))
            .padding(4)
            .background(Color.white.opacity(0.5))
            .clipShape(RoundedRectangle(cornerRadius: 4))
    }

    private func unitPicker(_ selection: Binding<Int>, _ group: UnitGroup) -> some View {
        Picker("", selection: selection) {
            ForEach(Array(group.units.enumerated()), id: \.offset) { i, u in Text(u.sym).tag(i) }
        }
        .labelsHidden()
        .controlSize(.mini)
    }
}
