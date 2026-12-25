import SwiftUI
import CasioMathCore

struct LCDScreenView: View {
    @Bindable var state: CalculatorState

    private var lcdBg: Color {
        state.highContrastLCD
            ? Color(red: 0.87, green: 0.90, blue: 0.85)
            : Color(red: 0.78, green: 0.82, blue: 0.77)
    }

    private var lcdInk: Color {
        Color(red: 0.08, green: 0.11, blue: 0.10)
    }

    private var lcdMutedInk: Color {
        Color(red: 0.28, green: 0.33, blue: 0.30)
    }

    var body: some View {
        VStack(spacing: 0) {
            statusBar
            Divider().background(lcdInk.opacity(0.25))
            ZStack {
                lcdBg
                switch state.mode {
                case .home:
                    homeGridView
                case .calculate, .complex:
                    if state.solvePromptActive || state.calcPromptActive {
                        shiftSolveView
                    } else {
                        calculateView
                    }
                case .graph:
                    GraphView(state: state)
                case .equation:
                    equationView
                case .matrix:
                    matrixView
                case .table:
                    tableView
                case .baseN:
                    baseNView
                case .elements, .constMenu, .convMenu:
                    LookupHostView(state: state, lcdInk: lcdInk, lcdMutedInk: lcdMutedInk)
                case .vector, .ineq, .limit, .stat, .verify, .varsMenu:
                    VinacalModeHostView(state: state, lcdInk: lcdInk, lcdMutedInk: lcdMutedInk)
                case .distribution, .ratio, .mathBox, .spreadsheet, .tvm:
                    AdvancedModesHostView(state: state, lcdInk: lcdInk, lcdMutedInk: lcdMutedInk)
                case .settings:
                    settingsView
                case .catalog:
                    catalogView
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(lcdBg)
        .environment(\.colorScheme, .light)
        .foregroundStyle(lcdInk)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(state.palette.lcdBorder, lineWidth: 2)
        )
        .shadow(color: .black.opacity(0.25), radius: 2, x: 0, y: 1)
    }

    // MARK: - Top Status Bar (4-grayscale fx-880BTG style)

    private var statusBar: some View {
        HStack(spacing: 4) {
            badge("S", inverted: state.isShift).opacity(state.isShift ? 1.0 : 0.18)
            badge("A", inverted: state.isAlpha).opacity(state.isAlpha ? 1.0 : 0.18)
            if state.isSto {
                badge("STO", inverted: true)
            }
            if state.isHyp {
                badge("HYP", inverted: true)
            }
            if state.isIns {
                badge("INS", inverted: true)
            }

            badge(state.angleUnit.rawValue, inverted: true)
                .onTapGesture { state.cycleAngleUnit() }

            if state.mode == .complex {
                badge(state.complexPolarDisplay ? "r∠θ" : "a+bi", inverted: true)
                    .onTapGesture { state.cycleFormat() }
            } else if state.mode == .baseN {
                badge(state.currentBase.rawValue, inverted: true)
            } else {
                badge(state.displayFormat == .standard ? "MATH" : state.t(state.displayFormat.rawValue), inverted: false)
                    .onTapGesture { state.cycleFormat() }
            }

            Spacer()

            Text(state.t(state.mode.rawValue))
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(lcdInk)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(lcdInk.opacity(0.08))
    }

    private func badge(_ text: String, inverted: Bool) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .bold, design: .monospaced))
            .padding(.horizontal, 4)
            .padding(.vertical, 1)
            .background(inverted ? lcdInk : Color.clear)
            .foregroundStyle(inverted ? lcdBg : lcdInk)
            .overlay(
                RoundedRectangle(cornerRadius: 2)
                    .stroke(lcdInk.opacity(0.5), lineWidth: inverted ? 0 : 0.7)
            )
            .clipShape(RoundedRectangle(cornerRadius: 2))
    }

    // MARK: - HOME 2x3 App Grid

    private var homeGridView: some View {
        let apps = CalcAppMode.homeApps
        let cols = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]
        return ScrollView {
            LazyVGrid(columns: cols, spacing: 5) {
                ForEach(Array(apps.enumerated()), id: \.offset) { idx, app in
                    let selected = idx == state.homeSelectionIndex
                    Button {
                        state.homeSelectionIndex = idx
                        state.openMode(app)
                    } label: {
                        VStack(spacing: 2) {
                            Image(systemName: app.symbolName)
                                .font(.system(size: 13, weight: .semibold))
                            Text(state.t(app.title))
                                .font(.system(size: 8.5, weight: .bold, design: .rounded))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                        .background(selected ? lcdInk : lcdInk.opacity(0.07))
                        .foregroundStyle(selected ? lcdBg : lcdInk)
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(7)
        }
    }

    // MARK: - SHIFT+SOLVE & CALC Prompt LCD

    private var shiftSolveView: some View {
        let isSolve = state.solvePromptActive
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(state.t(isSolve ? "SHIFT SOLVE" : "CALC X"))
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(lcdMutedInk)
                Spacer()
                Button(state.t("Close")) {
                    state.solvePromptActive = false
                    state.calcPromptActive = false
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
            }

            HStack(spacing: 4) {
                Text(state.t(isSolve ? "Eq:" : "Expr:"))
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(lcdMutedInk)
                TextField(isSolve ? "2^x + x = 10" : "x^2 + 3x - 1", text: $state.solveEquation)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(lcdInk)
                    .padding(4)
                    .background(Color.white.opacity(0.5))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                    .onSubmit {
                        if isSolve { state.runShiftSolve() } else { state.runCalcSubstitute() }
                    }
            }

            HStack(spacing: 6) {
                Text(state.t(isSolve ? "Init X:" : "X ="))
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(lcdInk)
                TextField("0", text: $state.solveInitialGuess)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(lcdInk)
                    .multilineTextAlignment(.center)
                    .frame(width: 68)
                    .padding(3.5)
                    .background(Color.white.opacity(0.5))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                    .onSubmit {
                        if isSolve { state.runShiftSolve() } else { state.runCalcSubstitute() }
                    }

                Spacer()

                Button(state.t(isSolve ? "SOLVE (=)" : "CALC (=)")) {
                    if isSolve { state.runShiftSolve() } else { state.runCalcSubstitute() }
                }
                .buttonStyle(.borderedProminent)
                .tint(lcdInk)
                .controlSize(.mini)
            }

            Divider().background(lcdInk.opacity(0.2))

            if let err = state.solveError {
                Text(state.t(err))
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(lcdInk)
            } else if !state.solveResultX.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(isSolve ? "X =" : "\(state.t("Result")) =")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(lcdMutedInk)
                        Spacer()
                        Text(state.solveResultX)
                            .font(.system(size: 17, weight: .bold, design: .monospaced))
                            .foregroundStyle(lcdInk)
                            .textSelection(.enabled)
                    }
                    if isSolve {
                        HStack {
                            Text("L − R =")
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(lcdMutedInk)
                            Spacer()
                            Text(state.solveResidual)
                                .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(lcdMutedInk)
                        }
                    }
                }
            } else {
                Text(state.t(isSolve ? "Enter initial X and press = to solve" : "Enter X value and press = to evaluate"))
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(lcdMutedInk)
            }
        }
        .padding(8)
    }

    // MARK: - Calculate & Complex Display

    private var calculateView: some View {
        VStack(alignment: .leading, spacing: 4) {
            // Compact recent history (last 2 entries)
            if !state.history.allSatisfy(\.cleared) {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(state.history.filter { !$0.cleared }.suffix(2)) { item in
                        HStack {
                            MathRowView(row: item.nodes, size: 10.5, ink: lcdMutedInk)
                            Spacer()
                            Text("=")
                            MathRowView(row: MathEditor.resultNodes(item.formatted), size: 10.5, ink: lcdMutedInk)
                        }
                        .font(.system(size: 10.5, design: .monospaced))
                        .foregroundStyle(lcdMutedInk)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            state.loadHistoryItem(item)
                        }
                    }
                }
                .padding(.bottom, 2)
                Divider().background(lcdInk.opacity(0.15))
            }

            // Current editable expression with cursor bar
            ScrollView(.horizontal, showsIndicators: false) {
                MathRowView(row: state.editor.root, size: 17, ink: lcdInk, editor: state.editor)
                    .frame(minHeight: 40, alignment: .leading)
            }

            Spacer(minLength: 4)

            // Output / Error line (right-aligned like ClassWiz)
            HStack {
                if let err = state.errorMessage {
                    Text(state.t(err))
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .foregroundStyle(lcdInk)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(lcdInk.opacity(0.14))
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                    Spacer()
                } else {
                    HStack(spacing: 4) {
                        if state.lastResult != nil || !state.expression.isEmpty {
                            lcdMiniChip("FACT") { state.applyPrimeFactorize() }
                            lcdMiniChip("÷R") { state.applyQuotientRemainder() }
                            lcdMiniChip("0.(x)") { state.showRecurringDecimal() }
                        }
                    }
                    Spacer()
                    MathRowView(
                        row: MathEditor.resultNodes(state.formattedResult.isEmpty ? "0" : state.formattedResult),
                        size: 22, ink: lcdInk, weight: .bold
                    )
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
    }

    private func lcdMiniChip(_ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .foregroundStyle(lcdInk)
                .padding(.horizontal, 4)
                .padding(.vertical, 1.5)
                .background(lcdInk.opacity(0.11))
                .clipShape(RoundedRectangle(cornerRadius: 3))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Equation Mode LCD

    private var equationView: some View {
        VStack(alignment: .leading, spacing: 6) {
            Picker("", selection: $state.eqSubMode) {
                ForEach(EquationSubMode.allCases) { sub in
                    Text(state.t(sub.rawValue)).tag(sub)
                }
            }
            .pickerStyle(.segmented)
            .controlSize(.mini)
            .onChange(of: state.eqSubMode) { _, _ in state.solveCurrentEquation() }

            ScrollView {
                VStack(alignment: .leading, spacing: 5) {
                    if state.eqSubMode == .poly2 || state.eqSubMode == .poly3 || state.eqSubMode == .poly4 {
                        let deg = state.eqSubMode == .poly2 ? 2 : (state.eqSubMode == .poly3 ? 3 : 4)
                        let labels = deg == 2 ? ["a(x²)", "b(x)", "c"] :
                                     deg == 3 ? ["a(x³)", "b(x²)", "c(x)", "d"] :
                                                ["a(x⁴)", "b(x³)", "c(x²)", "d(x)", "e"]
                        HStack(spacing: 4) {
                            ForEach(0...deg, id: \.self) { i in
                                VStack(spacing: 1) {
                                    Text(labels[i])
                                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(lcdMutedInk)
                                    TextField("0", text: $state.polyCoeffs[i])
                                        .textFieldStyle(.plain)
                                        .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                                        .multilineTextAlignment(.center)
                                        .padding(3)
                                        .background(Color.white.opacity(0.45))
                                        .clipShape(RoundedRectangle(cornerRadius: 3))
                                        .onSubmit { state.solveCurrentEquation() }
                                }
                            }
                        }
                    } else {
                        let n = state.eqSubMode == .simul2 ? 2 : (state.eqSubMode == .simul3 ? 3 : 4)
                        let colNames = ["x", "y", "z", "t"]
                        ForEach(0..<n, id: \.self) { r in
                            HStack(spacing: 3) {
                                ForEach(0..<n, id: \.self) { c in
                                    HStack(spacing: 1.5) {
                                        TextField("0", text: $state.simulCoeffs[r][c])
                                            .textFieldStyle(.plain)
                                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                            .multilineTextAlignment(.center)
                                            .padding(2)
                                            .background(Color.white.opacity(0.45))
                                            .clipShape(RoundedRectangle(cornerRadius: 3))
                                            .onSubmit { state.solveCurrentEquation() }
                                        Text(colNames[c])
                                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                                            .foregroundStyle(lcdMutedInk)
                                    }
                                }
                                Text("=")
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                TextField("0", text: $state.simulCoeffs[r][4])
                                    .textFieldStyle(.plain)
                                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                    .multilineTextAlignment(.center)
                                    .padding(2)
                                    .background(Color.white.opacity(0.45))
                                    .clipShape(RoundedRectangle(cornerRadius: 3))
                                    .onSubmit { state.solveCurrentEquation() }
                            }
                        }
                    }

                    Divider().background(lcdInk.opacity(0.2))

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            ForEach(state.eqResultLines, id: \.self) { line in
                                Text(state.t(line))
                                    .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(lcdInk)
                                    .textSelection(.enabled)
                            }
                        }
                        Spacer()
                        VStack(spacing: 4) {
                            Button(state.t("Solve")) { state.solveCurrentEquation() }
                                .buttonStyle(.borderedProminent)
                                .tint(lcdInk)
                                .controlSize(.mini)
                            if !state.eqLastNumericRoots.isEmpty {
                                Button(state.t("STO A..D")) { state.saveEquationRootsToVars() }
                                    .buttonStyle(.bordered)
                                    .controlSize(.mini)
                            }
                        }
                    }
                }
            }
        }
        .padding(7)
    }

    // MARK: - Matrix Mode LCD

    private var matrixView: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Picker("Size", selection: $state.matSize) {
                    Text("2×2").tag(2)
                    Text("3×3").tag(3)
                    Text("4×4").tag(4)
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .controlSize(.mini)
                .frame(width: 120)

                Picker("Op", selection: $state.matOp) {
                    ForEach(MatrixOp.allCases) { op in
                        Text(op.rawValue).tag(op)
                    }
                }
                .labelsHidden()
                .controlSize(.mini)

                Spacer()
                Button(state.t("Calc")) { state.computeMatrix() }
                    .buttonStyle(.borderedProminent)
                    .tint(lcdInk)
                    .controlSize(.mini)
            }
            .onChange(of: state.matSize) { _, _ in state.computeMatrix() }
            .onChange(of: state.matOp) { _, _ in state.computeMatrix() }

            ScrollView {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .top, spacing: 8) {
                        matrixEditor(title: "MatA", grid: $state.matA)
                        if state.matOp == .add || state.matOp == .sub || state.matOp == .mul {
                            matrixEditor(title: "MatB", grid: $state.matB)
                        }
                    }
                    Divider().background(lcdInk.opacity(0.2))
                    ForEach(state.matResultLines, id: \.self) { line in
                        Text(state.t(line))
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(lcdInk)
                            .textSelection(.enabled)
                    }
                }
            }
        }
        .padding(7)
    }

    private func matrixEditor(title: String, grid: Binding<[[String]]>) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(lcdMutedInk)
            ForEach(0..<state.matSize, id: \.self) { r in
                HStack(spacing: 3) {
                    ForEach(0..<state.matSize, id: \.self) { c in
                        TextField("0", text: grid[r][c])
                            .textFieldStyle(.plain)
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .multilineTextAlignment(.center)
                            .frame(width: 34)
                            .padding(2)
                            .background(Color.white.opacity(0.45))
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                            .onSubmit { state.computeMatrix() }
                    }
                }
            }
        }
    }

    // MARK: - Table Mode LCD

    private var tableView: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Text("f(x)=")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                TextField("x^2", text: $state.tableFx)
                    .textFieldStyle(.plain)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .padding(2.5)
                    .background(Color.white.opacity(0.45))
                    .clipShape(RoundedRectangle(cornerRadius: 3))
                    .onSubmit { state.generateTable() }

                Button(state.t("Run")) { state.generateTable() }
                    .buttonStyle(.borderedProminent)
                    .tint(lcdInk)
                    .controlSize(.mini)
            }

            HStack(spacing: 4) {
                miniField(state.t("Start"), text: $state.tableStart)
                miniField(state.t("End"), text: $state.tableEnd)
                miniField(state.t("Step"), text: $state.tableStep)
            }

            if let err = state.tableError {
                Text(state.t(err))
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(lcdInk)
            } else {
                ScrollView {
                    VStack(spacing: 1) {
                        HStack {
                            Text("x").frame(maxWidth: .infinity, alignment: .leading)
                            Text("f(x)").frame(maxWidth: .infinity, alignment: .trailing)
                        }
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(lcdMutedInk)
                        .padding(.horizontal, 4)
                        Divider().background(lcdInk.opacity(0.2))
                        ForEach(state.tableRows) { row in
                            HStack {
                                Text(NumberFormatterHelper.formatDecimal(row.x))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                Text(row.fx.map { NumberFormatterHelper.format($0, mode: state.displayFormat) } ?? "ERR")
                                    .frame(maxWidth: .infinity, alignment: .trailing)
                            }
                            .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(lcdInk)
                            .padding(.horizontal, 4)
                        }
                    }
                }
            }
        }
        .padding(7)
    }

    private func miniField(_ label: String, text: Binding<String>) -> some View {
        HStack(spacing: 2) {
            Text(label)
                .font(.system(size: 9, design: .monospaced))
                .foregroundStyle(lcdMutedInk)
            TextField("", text: text)
                .textFieldStyle(.plain)
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .multilineTextAlignment(.center)
                .padding(2)
                .background(Color.white.opacity(0.45))
                .clipShape(RoundedRectangle(cornerRadius: 3))
                .onSubmit { state.generateTable() }
        }
    }

    // MARK: - Base-N Mode LCD

    private var baseNView: some View {
        VStack(alignment: .leading, spacing: 5) {
            Picker("", selection: Binding(
                get: { state.currentBase },
                set: { state.switchBase(to: $0) }
            )) {
                ForEach(NumberBase.allCases, id: \.self) { b in
                    Text(b.rawValue).tag(b)
                }
            }
            .pickerStyle(.segmented)
            .controlSize(.mini)

            HStack {
                TextField("0", text: $state.baseInput)
                    .textFieldStyle(.plain)
                    .font(.system(size: 16, weight: .bold, design: .monospaced))
                    .foregroundStyle(lcdInk)
                    .padding(4)
                    .background(Color.white.opacity(0.4))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                    .onChange(of: state.baseInput) { _, _ in state.updateBaseValue() }

                Button("NOT") { state.applyBitwiseNot() }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
            }

            VStack(alignment: .leading, spacing: 2) {
                ForEach(NumberBase.allCases, id: \.self) { b in
                    HStack {
                        Text(b.rawValue)
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(lcdMutedInk)
                            .frame(width: 30, alignment: .leading)
                        Text(BaseNHelper.format(state.baseValue, base: b))
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(lcdInk)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .textSelection(.enabled)
                        Spacer()
                    }
                }
            }
        }
        .padding(7)
    }

    // MARK: - Settings & Catalog LCD

    private var settingsView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(state.t("Calc Settings"))
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(lcdInk)

            HStack {
                Text(state.t("Angle Unit"))
                    .font(.system(size: 11, design: .monospaced))
                Spacer()
                Picker("", selection: $state.angleUnit) {
                    ForEach(AngleUnit.allCases, id: \.self) { u in
                        Text(state.t(u.label)).tag(u)
                    }
                }
                .labelsHidden()
                .controlSize(.mini)
            }

            HStack {
                Text(state.t("Number Format"))
                    .font(.system(size: 11, design: .monospaced))
                Spacer()
                Picker("", selection: $state.displayFormat) {
                    ForEach(ResultDisplayFormat.allCases, id: \.self) { f in
                        Text(state.t(f.rawValue)).tag(f)
                    }
                }
                .labelsHidden()
                .controlSize(.mini)
            }

            HStack {
                Text(state.t("Theme"))
                    .font(.system(size: 11, design: .monospaced))
                Spacer()
                Picker("", selection: $state.theme) {
                    ForEach(CalculatorTheme.allCases) { t in
                        Text(state.t(t.rawValue)).tag(t)
                    }
                }
                .labelsHidden()
                .controlSize(.mini)
            }

            if state.theme == .custom {
                HStack(spacing: 8) {
                    ColorPicker(state.t("Body"), selection: $state.customBodyColor, supportsOpacity: false)
                    ColorPicker(state.t("Keys"), selection: $state.customKeyColor, supportsOpacity: false)
                    ColorPicker("DEL/AC", selection: $state.customAccentColor, supportsOpacity: false)
                }
                .font(.system(size: 10, design: .monospaced))
                Toggle(state.t("Light Body Text"), isOn: $state.customIsLight)
                    .font(.system(size: 10, design: .monospaced))
                    .controlSize(.mini)
            }

            Toggle(state.t("High Contrast LCD"), isOn: $state.highContrastLCD)
                .font(.system(size: 11, design: .monospaced))
                .controlSize(.mini)

            Toggle(state.t("Always on Top"), isOn: $state.alwaysOnTop)
                .font(.system(size: 11, design: .monospaced))
                .controlSize(.mini)
        }
        .foregroundStyle(lcdInk)
        .padding(8)
    }

    private var catalogView: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(state.t("CATALOG — Tap to Insert"))
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(lcdMutedInk)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 3) {
                    ForEach(state.catalogItems, id: \.label) { item in
                        Button {
                            state.insertLookup(item.insert)
                        } label: {
                            HStack {
                                Text(item.label)
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundStyle(lcdInk)
                                Spacer()
                                Text(state.t(item.desc))
                                    .font(.system(size: 9.5, design: .monospaced))
                                    .foregroundStyle(lcdMutedInk)
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(lcdInk.opacity(0.06))
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(7)
    }
}

// MARK: - Natural display rendering

/// Draws an expression row with stacked fractions, radicals, exponents and empty input slots.
/// Pass `editor` to draw its cursor; `path` locates this row inside the editor's tree.
struct MathRowView: View {
    let row: [MathNode]
    let size: CGFloat
    let ink: Color
    var weight: Font.Weight = .medium
    var editor: MathEditor? = nil
    var path: [MathEditor.Step] = []

    private var cursorHere: Bool { editor?.path == path }

    var body: some View {
        HStack(alignment: .center, spacing: 0) {
            if row.isEmpty && !path.isEmpty {
                RoundedRectangle(cornerRadius: 1)
                    .stroke(ink.opacity(0.6), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
                    .frame(width: size * 0.55, height: size * 0.85)
                    .overlay { if cursorHere { cursor } }
            } else {
                ForEach(Array(0...row.count), id: \.self) { i in
                    if cursorHere && editor?.index == i { cursor }
                    if i < row.count { node(row[i], at: i) }
                }
            }
        }
        .fixedSize()
    }

    private var cursor: some View {
        Rectangle().fill(ink).frame(width: 1.6, height: size * 1.05)
    }

    private func slot(_ n: MathNode, at i: Int, _ s: Int, scale: CGFloat = 1) -> MathRowView {
        MathRowView(row: n.slots[s], size: size * scale, ink: ink, weight: weight, editor: editor,
                    path: path + [MathEditor.Step(node: i, slot: s)])
    }

    @ViewBuilder
    private func node(_ n: MathNode, at i: Int) -> some View {
        switch n.kind {
        case .token:
            Text(n.text)
                .font(.system(size: size, weight: weight, design: .monospaced))
                .foregroundStyle(ink)
        case .frac:
            VStack(spacing: 1) {
                AnyView(slot(n, at: i, 0, scale: 0.85))
                Rectangle().fill(ink).frame(height: 1.3)
                AnyView(slot(n, at: i, 1, scale: 0.85))
            }
            .fixedSize()
            .padding(.horizontal, 2)
        case .sqrt:
            HStack(spacing: 0) {
                Text("√")
                    .font(.system(size: size, weight: weight, design: .monospaced))
                    .foregroundStyle(ink)
                AnyView(slot(n, at: i, 0))
                    .padding(.top, 2)
                    .overlay(alignment: .top) { Rectangle().fill(ink).frame(height: 1.3) }
            }
        case .pow:
            AnyView(slot(n, at: i, 0, scale: 0.68))
                .padding(.bottom, size * 0.7)
        }
    }
}
