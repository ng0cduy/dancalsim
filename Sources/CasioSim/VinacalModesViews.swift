import SwiftUI
import CasioMathCore

struct VinacalModeHostView: View {
    @Bindable var state: CalculatorState
    let lcdInk: Color
    let lcdMutedInk: Color

    var body: some View {
        switch state.mode {
        case .vector: vectorView
        case .ineq: ineqView
        case .limit: limitView
        case .stat: statView
        case .verify: verifyView
        case .varsMenu: varsMenuView
        default: EmptyView()
        }
    }

    // MARK: - VECTOR (2D / 3D)

    private var vectorView: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 5) {
                Picker("Dim", selection: $state.vecIs3D) {
                    Text("2D").tag(false)
                    Text("3D").tag(true)
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .controlSize(.mini)
                .frame(width: 72)

                Picker("Op", selection: $state.vecOp) {
                    ForEach(VectorOp.allCases) { op in
                        Text(op.rawValue).tag(op)
                    }
                }
                .labelsHidden()
                .controlSize(.mini)

                Spacer()
                Button(state.t("Calc")) { state.computeVector() }
                    .buttonStyle(.borderedProminent)
                    .tint(lcdInk)
                    .controlSize(.mini)
            }
            .onChange(of: state.vecIs3D) { _, _ in state.computeVector() }
            .onChange(of: state.vecOp) { _, _ in state.computeVector() }

            let dims = state.vecIs3D ? 3 : 2
            let axes = ["x", "y", "z"]
            HStack(spacing: 4) {
                Text("A=").font(.system(size: 10.5, weight: .bold, design: .monospaced))
                ForEach(0..<dims, id: \.self) { i in
                    TextField(axes[i], text: $state.vecA[i])
                        .textFieldStyle(.plain)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .multilineTextAlignment(.center)
                        .padding(3)
                        .background(Color.white.opacity(0.45))
                        .clipShape(RoundedRectangle(cornerRadius: 3))
                        .onSubmit { state.computeVector() }
                }
            }
            if state.vecOp != .magA {
                HStack(spacing: 4) {
                    Text("B=").font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    ForEach(0..<dims, id: \.self) { i in
                        TextField(axes[i], text: $state.vecB[i])
                            .textFieldStyle(.plain)
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .multilineTextAlignment(.center)
                            .padding(3)
                            .background(Color.white.opacity(0.45))
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                            .onSubmit { state.computeVector() }
                    }
                }
            }

            Divider().background(lcdInk.opacity(0.2))
            Text(state.t(state.vecResult.isEmpty ? "Press Calc" : state.vecResult))
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundStyle(lcdInk)
                .textSelection(.enabled)
        }
        .padding(7)
    }

    // MARK: - INEQUALITY (Degree 2 & 3)

    private var ineqView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Picker("Deg", selection: $state.ineqDegree) {
                    Text("ax²+bx+c").tag(2)
                    Text("ax³+bx²+cx+d").tag(3)
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .controlSize(.mini)

                Picker("Sign", selection: $state.ineqSign) {
                    ForEach(InequalitySign.allCases) { s in
                        Text("\(s.rawValue) 0").tag(s)
                    }
                }
                .labelsHidden()
                .controlSize(.mini)
                .frame(width: 64)
            }
            .onChange(of: state.ineqDegree) { _, _ in state.solveInequality() }
            .onChange(of: state.ineqSign) { _, _ in state.solveInequality() }

            let labels = state.ineqDegree == 2 ? ["a(x²)", "b(x)", "c"] : ["a(x³)", "b(x²)", "c(x)", "d"]
            HStack(spacing: 4) {
                ForEach(0...state.ineqDegree, id: \.self) { i in
                    VStack(spacing: 1) {
                        Text(labels[i])
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(lcdMutedInk)
                        TextField("0", text: $state.ineqCoeffs[i])
                            .textFieldStyle(.plain)
                            .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                            .multilineTextAlignment(.center)
                            .padding(3)
                            .background(Color.white.opacity(0.45))
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                            .onSubmit { state.solveInequality() }
                    }
                }
            }

            Divider().background(lcdInk.opacity(0.2))
            HStack {
                Text(state.t(state.ineqResult))
                    .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(lcdInk)
                    .textSelection(.enabled)
                Spacer()
                Button(state.t("Solve")) { state.solveInequality() }
                    .buttonStyle(.borderedProminent)
                    .tint(lcdInk)
                    .controlSize(.mini)
            }
        }
        .padding(7)
    }

    // MARK: - LIMIT (Vinacal Lim)

    private var limitView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Text("lim")
                    .font(.system(size: 12, weight: .black, design: .monospaced))
                Picker("Dir", selection: $state.limitDir) {
                    ForEach(LimitDirection.allCases) { d in
                        Text(d.rawValue).tag(d)
                    }
                }
                .labelsHidden()
                .controlSize(.mini)

                if state.limitDir != .posInf && state.limitDir != .negInf {
                    Text("a=")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                    TextField("0", text: $state.limitTarget)
                        .textFieldStyle(.plain)
                        .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                        .multilineTextAlignment(.center)
                        .frame(width: 48)
                        .padding(3)
                        .background(Color.white.opacity(0.45))
                        .clipShape(RoundedRectangle(cornerRadius: 3))
                        .onSubmit { state.computeLimit() }
                }
                Spacer()
            }

            HStack(spacing: 4) {
                Text("f(x)=")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                TextField("sin(x)/x", text: $state.limitExpr)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .padding(3.5)
                    .background(Color.white.opacity(0.45))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                    .onSubmit { state.computeLimit() }

                Button(state.t("Calc")) { state.computeLimit() }
                    .buttonStyle(.borderedProminent)
                    .tint(lcdInk)
                    .controlSize(.mini)
            }

            Divider().background(lcdInk.opacity(0.2))
            HStack {
                Text(state.t("Limit ="))
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(lcdMutedInk)
                Spacer()
                Text(state.t(state.limitResult))
                    .font(.system(size: 18, weight: .bold, design: .monospaced))
                    .foregroundStyle(lcdInk)
                    .textSelection(.enabled)
            }
        }
        .padding(7)
    }

    // MARK: - STAT (1-Var & 2-Var Linear Regression)

    private var statView: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Picker("Stat", selection: $state.statIs2Var) {
                    Text(state.t("1-Var")).tag(false)
                    Text(state.t("A+BX Reg")).tag(true)
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .controlSize(.mini)
                .onChange(of: state.statIs2Var) { _, _ in state.computeStats() }

                Button(state.t("Calc")) { state.computeStats() }
                    .buttonStyle(.borderedProminent)
                    .tint(lcdInk)
                    .controlSize(.mini)
            }

            HStack(spacing: 4) {
                Text("X:").font(.system(size: 10, weight: .bold, design: .monospaced))
                TextField("2, 4, 6, 8", text: $state.statXInput)
                    .textFieldStyle(.plain)
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .padding(3)
                    .background(Color.white.opacity(0.45))
                    .clipShape(RoundedRectangle(cornerRadius: 3))
                    .onSubmit { state.computeStats() }
            }
            if state.statIs2Var {
                HStack(spacing: 4) {
                    Text("Y:").font(.system(size: 10, weight: .bold, design: .monospaced))
                    TextField("3, 7, 11, 15", text: $state.statYInput)
                        .textFieldStyle(.plain)
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .padding(3)
                        .background(Color.white.opacity(0.45))
                        .clipShape(RoundedRectangle(cornerRadius: 3))
                        .onSubmit { state.computeStats() }
                }
            }

            Divider().background(lcdInk.opacity(0.2))
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(state.statResultLines, id: \.self) { line in
                        Text(state.t(line))
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(lcdInk)
                            .textSelection(.enabled)
                    }
                }
            }
        }
        .padding(7)
    }

    // MARK: - VERIFY (TRUE / FALSE)

    private var verifyView: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(state.t("VERIFY — Check TRUE / FALSE"))
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(lcdMutedInk)

            HStack(spacing: 4) {
                TextField("sin(30)", text: $state.verifyLhs)
                    .textFieldStyle(.plain)
                    .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                    .padding(3.5)
                    .background(Color.white.opacity(0.45))
                    .clipShape(RoundedRectangle(cornerRadius: 3))
                    .onSubmit { state.computeVerify() }

                Picker("", selection: $state.verifyOp) {
                    ForEach(VerifyOperator.allCases) { op in
                        Text(op.rawValue).tag(op)
                    }
                }
                .labelsHidden()
                .controlSize(.mini)
                .frame(width: 48)

                TextField("1/2", text: $state.verifyRhs)
                    .textFieldStyle(.plain)
                    .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                    .padding(3.5)
                    .background(Color.white.opacity(0.45))
                    .clipShape(RoundedRectangle(cornerRadius: 3))
                    .onSubmit { state.computeVerify() }
            }

            HStack {
                Text(state.t(state.verifyResult))
                    .font(.system(size: 18, weight: .black, design: .monospaced))
                    .foregroundStyle(lcdInk)
                Spacer()
                Button(state.t("Verify (=)")) { state.computeVerify() }
                    .buttonStyle(.borderedProminent)
                    .tint(lcdInk)
                    .controlSize(.mini)
            }
        }
        .padding(7)
    }

    // MARK: - STO / RCL Variables Memory (A..F, M, x, y, z)

    private var varsMenuView: some View {
        let names = ["A", "B", "C", "D", "E", "F", "M", "x", "y", "z"]
        return VStack(alignment: .leading, spacing: 4) {
            Text(state.t("MEMORY (STO / RCL)"))
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(lcdMutedInk)
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 4) {
                    ForEach(names, id: \.self) { name in
                        let val = state.variables[name] ?? .zero
                        HStack(spacing: 3) {
                            Text("\(name)=\(val.formatted(mode: .decimal))")
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(lcdInk)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            Spacer(minLength: 2)
                            Button(state.t("STO")) {
                                state.storeCurrentValue(to: name)
                            }
                            .font(.system(size: 8.5, weight: .bold))
                            .buttonStyle(.bordered)
                            .controlSize(.mini)

                            Button(state.t("RCL")) {
                                state.insertLookup(name)
                            }
                            .font(.system(size: 8.5, weight: .bold))
                            .buttonStyle(.borderedProminent)
                            .tint(lcdInk)
                            .controlSize(.mini)
                        }
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                        .background(lcdInk.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                }
            }
        }
        .padding(7)
    }
}
