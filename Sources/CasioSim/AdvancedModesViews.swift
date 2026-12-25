import SwiftUI
import CasioMathCore

struct AdvancedModesHostView: View {
    @Bindable var state: CalculatorState
    let lcdInk: Color
    let lcdMutedInk: Color

    var body: some View {
        switch state.mode {
        case .distribution: distView
        case .ratio: ratioView
        case .mathBox: mathBoxView
        case .spreadsheet: spreadsheetView
        case .tvm: tvmView
        default: EmptyView()
        }
    }

    // MARK: - DIST (Normal, Binomial, Poisson)

    private var distView: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Picker("Dist", selection: $state.distType) {
                    ForEach(DistributionType.allCases) { d in
                        Text(state.t(d.rawValue)).tag(d)
                    }
                }
                .labelsHidden()
                .controlSize(.mini)
                .onChange(of: state.distType) { _, _ in state.computeDistribution() }

                Spacer()
                Button(state.t("Calc")) { state.computeDistribution() }
                    .buttonStyle(.borderedProminent)
                    .tint(lcdInk)
                    .controlSize(.mini)
            }

            HStack(spacing: 5) {
                switch state.distType {
                case .normalPD:
                    paramBox("x", text: $state.distP1)
                    paramBox("μ", text: $state.distP3)
                    paramBox("σ", text: $state.distP4)
                case .normalCD:
                    paramBox(state.t("Lo"), text: $state.distP1)
                    paramBox(state.t("Hi"), text: $state.distP2)
                    paramBox("μ", text: $state.distP3)
                    paramBox("σ", text: $state.distP4)
                case .invNorm:
                    paramBox(state.t("Area"), text: $state.distP1)
                    paramBox("μ", text: $state.distP3)
                    paramBox("σ", text: $state.distP4)
                case .binomialPD, .binomialCD:
                    paramBox("k", text: $state.distP1)
                    paramBox("n", text: $state.distP2)
                    paramBox("p", text: $state.distP3)
                case .poissonPD, .poissonCD:
                    paramBox("k", text: $state.distP1)
                    paramBox("λ", text: $state.distP2)
                }
            }

            Divider().background(lcdInk.opacity(0.2))
            HStack {
                Text(state.distType == .invNorm ? "x =" : "P =")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(lcdMutedInk)
                Spacer()
                Text(state.t(state.distResult))
                    .font(.system(size: 17, weight: .bold, design: .monospaced))
                    .foregroundStyle(lcdInk)
                    .textSelection(.enabled)
            }
        }
        .padding(7)
    }

    private func paramBox(_ label: String, text: Binding<String>) -> some View {
        VStack(spacing: 1) {
            Text(label)
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .foregroundStyle(lcdMutedInk)
            TextField("0", text: text)
                .textFieldStyle(.plain)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .multilineTextAlignment(.center)
                .padding(3)
                .background(Color.white.opacity(0.45))
                .clipShape(RoundedRectangle(cornerRadius: 3))
                .onSubmit { state.computeDistribution() }
        }
    }

    // MARK: - RATIO (A : B = C : X or X : D)

    private var ratioView: some View {
        VStack(alignment: .leading, spacing: 6) {
            Picker("Ratio", selection: $state.ratioSolveRight) {
                Text("A : B = X : D").tag(false)
                Text("A : B = C : X").tag(true)
            }
            .labelsHidden()
            .pickerStyle(.segmented)
            .controlSize(.mini)
            .onChange(of: state.ratioSolveRight) { _, _ in state.computeRatio() }

            HStack(spacing: 5) {
                ratioBox("A", text: $state.ratioA)
                Text(":").font(.system(size: 12, weight: .bold))
                ratioBox("B", text: $state.ratioB)
                Text("=").font(.system(size: 12, weight: .bold))
                if state.ratioSolveRight {
                    ratioBox("C", text: $state.ratioCD)
                    Text(": X").font(.system(size: 11, weight: .bold, design: .monospaced))
                } else {
                    Text("X :").font(.system(size: 11, weight: .bold, design: .monospaced))
                    ratioBox("D", text: $state.ratioCD)
                }
            }

            Divider().background(lcdInk.opacity(0.2))
            HStack {
                Text(state.t(state.ratioResult))
                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                    .foregroundStyle(lcdInk)
                    .textSelection(.enabled)
                Spacer()
                Button(state.t("Solve")) { state.computeRatio() }
                    .buttonStyle(.borderedProminent)
                    .tint(lcdInk)
                    .controlSize(.mini)
            }
        }
        .padding(7)
    }

    private func ratioBox(_ label: String, text: Binding<String>) -> some View {
        VStack(spacing: 1) {
            Text(label).font(.system(size: 8.5, weight: .bold, design: .monospaced)).foregroundStyle(lcdMutedInk)
            TextField("1", text: text)
                .textFieldStyle(.plain)
                .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                .multilineTextAlignment(.center)
                .padding(3)
                .background(Color.white.opacity(0.45))
                .clipShape(RoundedRectangle(cornerRadius: 3))
                .onSubmit { state.computeRatio() }
        }
    }

    // MARK: - MATH BOX (fx-880BTG Dice Roll & Coin Toss)

    private var mathBoxView: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 5) {
                Picker("Sim", selection: $state.mathBoxIsDice) {
                    Text(state.t("Dice")).tag(true)
                    Text(state.t("Coin")).tag(false)
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .controlSize(.mini)
                .frame(width: 95)

                Picker("Qty", selection: $state.mathBoxCount) {
                    Text("1").tag(1); Text("2").tag(2); Text("3").tag(3)
                }
                .labelsHidden()
                .controlSize(.mini)
                .frame(width: 44)

                Text("N=")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                TextField("100", text: $state.mathBoxTrials)
                    .textFieldStyle(.plain)
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .multilineTextAlignment(.center)
                    .frame(width: 44)
                    .padding(2)
                    .background(Color.white.opacity(0.45))
                    .clipShape(RoundedRectangle(cornerRadius: 3))

                Spacer()
                Button(state.t("Roll")) { state.runMathBox() }
                    .buttonStyle(.borderedProminent)
                    .tint(lcdInk)
                    .controlSize(.mini)
            }

            if let sum = state.mathBoxSummary {
                Text("\(state.t("Last:")) \(words(sum.lastSample))  (\(sum.trials) \(state.t("trials")))")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(lcdMutedInk)
                ScrollView {
                    VStack(spacing: 2) {
                        ForEach(sum.counts, id: \.label) { item in
                            HStack(spacing: 4) {
                                Text(words(item.label))
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .frame(width: 56, alignment: .leading)
                                GeometryReader { g in
                                    Rectangle()
                                        .fill(lcdInk.opacity(0.75))
                                        .frame(width: max(2, g.size.width * CGFloat(item.percent / 100.0)), height: 8)
                                        .clipShape(RoundedRectangle(cornerRadius: 2))
                                }
                                .frame(height: 8)
                                Text(String(format: "%d (%.1f%%)", item.count, item.percent))
                                    .font(.system(size: 9, design: .monospaced))
                                    .frame(width: 72, alignment: .trailing)
                            }
                            .foregroundStyle(lcdInk)
                        }
                    }
                }
            }
        }
        .padding(7)
    }

    /// "3 Heads", "H T H": numbers and words mixed
    private func words(_ s: String) -> String {
        s.split(separator: " ").map { state.t(String($0)) }.joined(separator: " ")
    }

    // MARK: - SPREADSHEET (fx-880BTG Mini Sheet A1..C6)

    private var spreadsheetView: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(state.t("SHEET (use =A1+B1, =SUM(A1:A3), =MEAN(...))"))
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(lcdMutedInk)
                    .lineLimit(1)
                Spacer()
                Button(state.t("Eval")) { state.recalcSheet() }
                    .buttonStyle(.borderedProminent)
                    .tint(lcdInk)
                    .controlSize(.mini)
            }

            ScrollView {
                VStack(spacing: 2) {
                    HStack(spacing: 3) {
                        Text("#").frame(width: 16)
                        Text("A").frame(maxWidth: .infinity)
                        Text("B").frame(maxWidth: .infinity)
                        Text("C").frame(maxWidth: .infinity)
                    }
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(lcdMutedInk)

                    ForEach(0..<state.sheetGrid.count, id: \.self) { r in
                        HStack(spacing: 3) {
                            Text("\(r + 1)")
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .foregroundStyle(lcdMutedInk)
                                .frame(width: 16)
                            ForEach(0..<3, id: \.self) { c in
                                VStack(spacing: 0) {
                                    TextField("", text: $state.sheetGrid[r][c])
                                        .textFieldStyle(.plain)
                                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                        .padding(.horizontal, 3)
                                        .padding(.vertical, 1.5)
                                        .background(Color.white.opacity(0.45))
                                        .clipShape(RoundedRectangle(cornerRadius: 2))
                                        .onSubmit { state.recalcSheet() }
                                    if r < state.sheetEvaluated.count, c < state.sheetEvaluated[r].count,
                                       let v = state.sheetEvaluated[r][c],
                                       state.sheetGrid[r][c].trimmingCharacters(in: .whitespaces).hasPrefix("=") {
                                        Text("→ \(NumberFormatterHelper.formatDecimal(v, maxDigits: 5))")
                                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                                            .foregroundStyle(lcdInk)
                                            .frame(maxWidth: .infinity, alignment: .trailing)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding(6)
    }

    // MARK: - TVM FINANCIAL SOLVER (TI-84 Plus Chapter 14)

    private var tvmView: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(state.t("TVM Solve:"))
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                Picker("Target", selection: $state.tvmTarget) {
                    ForEach(TVMTarget.allCases) { t in
                        Text(state.t(t.rawValue)).tag(t)
                    }
                }
                .labelsHidden()
                .controlSize(.mini)
                Spacer()
                Button(state.t("Solve")) { state.computeTVM() }
                    .buttonStyle(.borderedProminent)
                    .tint(lcdInk)
                    .controlSize(.mini)
            }

            HStack(spacing: 4) {
                tvmField("N", text: $state.tvmN)
                tvmField("I%", text: $state.tvmI)
                tvmField("P/Y", text: $state.tvmPY)
            }
            HStack(spacing: 4) {
                tvmField("PV", text: $state.tvmPV)
                tvmField("PMT", text: $state.tvmPMT)
                tvmField("FV", text: $state.tvmFV)
            }

            Divider().background(lcdInk.opacity(0.2))
            Text(state.t(state.tvmResult.isEmpty ? "Enter 4 values & press Solve" : state.tvmResult))
                .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                .foregroundStyle(lcdInk)
                .textSelection(.enabled)
        }
        .padding(7)
    }

    private func tvmField(_ label: String, text: Binding<String>) -> some View {
        VStack(spacing: 1) {
            Text(label).font(.system(size: 8.5, weight: .bold, design: .monospaced)).foregroundStyle(lcdMutedInk)
            TextField("0", text: text)
                .textFieldStyle(.plain)
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .multilineTextAlignment(.center)
                .padding(2.5)
                .background(Color.white.opacity(0.45))
                .clipShape(RoundedRectangle(cornerRadius: 3))
                .onSubmit { state.computeTVM() }
        }
    }
}
