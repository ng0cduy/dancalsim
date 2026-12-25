import Foundation
import SwiftUI
import CasioMathCore

public enum CalcAppMode: String, CaseIterable, Identifiable, Sendable {
    case home = "HOME"
    case calculate = "COMP"
    case graph = "GRAPH"
    case complex = "CMPLX"
    case stat = "STAT"
    case baseN = "BASE-N"
    case equation = "EQN"
    case matrix = "MATRIX"
    case table = "TABLE"
    case vector = "VECTOR"
    case ineq = "INEQ"
    case limit = "LIMIT"
    case verify = "VERIF"
    case distribution = "DIST"
    case ratio = "RATIO"
    case mathBox = "MATHBOX"
    case spreadsheet = "SHEET"
    case tvm = "TVM"
    case constMenu = "CONST"
    case convMenu = "CONV"
    case elements = "ELEM"
    case varsMenu = "VARS"
    case settings = "SETUP"
    case catalog = "CATALOG"

    public var id: String { rawValue }

    public static var homeApps: [CalcAppMode] {
        [
            .calculate, .graph, .equation, .ineq,
            .vector, .matrix, .stat, .distribution,
            .complex, .table, .baseN, .limit,
            .verify, .ratio, .mathBox, .spreadsheet, .tvm,
            .elements, .constMenu, .convMenu
        ]
    }

    /// Screens opened on top of the calculator; AC returns from them to COMP or CMPLX.
    static let overlays: Set<CalcAppMode> = [.home, .settings, .catalog, .constMenu, .convMenu, .varsMenu, .elements]

    public var title: String {
        switch self {
        case .home: return "MODE"
        case .calculate: return "COMP"
        case .graph: return "GRAPH"
        case .equation: return "EQN"
        case .ineq: return "INEQ"
        case .vector: return "VECTOR"
        case .matrix: return "MATRIX"
        case .stat: return "STAT"
        case .distribution: return "DIST"
        case .complex: return "CMPLX"
        case .table: return "TABLE"
        case .baseN: return "BASE-N"
        case .limit: return "LIM"
        case .verify: return "VERIF"
        case .ratio: return "RATIO"
        case .mathBox: return "M.BOX"
        case .spreadsheet: return "SHEET"
        case .tvm: return "TVM"
        case .constMenu: return "CONST"
        case .convMenu: return "CONVERT"
        case .elements: return "ELEMENTS"
        case .varsMenu: return "VARS"
        case .settings: return "SETUP"
        case .catalog: return "CATALOG"
        }
    }

    public var symbolName: String {
        switch self {
        case .calculate: return "plus.forwardslash.minus"
        case .graph: return "chart.xyaxis.line"
        case .complex: return "italic"
        case .stat: return "chart.bar.xaxis"
        case .distribution: return "bell.fill"
        case .baseN: return "01.square"
        case .matrix: return "square.grid.3x3"
        case .equation: return "x.squareroot"
        case .ineq: return "lessthan"
        case .vector: return "arrow.up.right"
        case .table: return "tablecells"
        case .limit: return "arrow.right.to.line"
        case .verify: return "checkmark.seal"
        case .ratio: return "divide.circle"
        case .mathBox: return "dice"
        case .spreadsheet: return "tablecells.badge.ellipsis"
        case .tvm: return "dollarsign.circle"
        case .elements: return "atom"
        case .constMenu: return "function"
        case .convMenu: return "arrow.left.arrow.right"
        default: return "square.grid.2x2"
        }
    }
}

public enum CalculatorTheme: String, CaseIterable, Identifiable {
    case flexio = "Flexio White"
    case whiteRed = "T1 Red & White"
    case whiteBlue = "White & Blue"
    case darkCW = "Dark Charcoal"
    case custom = "Custom"
    public var id: String { rawValue }
}

public struct ThemePalette {
    public let isLight: Bool
    public let bodyTop: Color
    public let bodyBottom: Color
    public let topKey: Color
    public let topKeyInk: Color
    public let primaryKey: Color
    public let primaryKeyInk: Color
    public let deepKey: Color
    public let deepKeyInk: Color
    public let opKey: Color
    public let opKeyInk: Color
    public let eqKey: Color
    public let eqKeyInk: Color
    public let accentClear: Color
    public let accentClearInk: Color
    public let dpadBg: Color
    public let dpadOkBg: Color
    public let dpadInk: Color
    public let keyBorder: Color
    public let lcdBorder: Color
    public let shiftLabel: Color
    public let alphaLabel: Color
    public let onLabel: Color
    public let brandMain: Color
    public let brandAccent: Color
    public let tiStripBg: Color
    public let tiStripInk: Color
    public let tiActiveBg: Color

    public init(
        isLight: Bool,
        bodyTop: Color,
        bodyBottom: Color,
        primaryKey: Color,
        deepKey: Color,
        accentClear: Color,
        shiftLabel: Color,
        alphaLabel: Color,
        brandMain: Color,
        brandAccent: Color,
        tiStripBg: Color,
        tiStripInk: Color,
        tiActiveBg: Color,
        topKey: Color? = nil,
        topKeyInk: Color = .white,
        primaryKeyInk: Color = .white,
        deepKeyInk: Color = .white,
        opKey: Color? = nil,
        opKeyInk: Color = .white,
        eqKey: Color? = nil,
        eqKeyInk: Color = .white,
        accentClearInk: Color = .white,
        dpadBg: Color? = nil,
        dpadOkBg: Color? = nil,
        dpadInk: Color = .white,
        keyBorder: Color = .clear,
        lcdBorder: Color = Color.black.opacity(0.55),
        onLabel: Color? = nil
    ) {
        self.isLight = isLight
        self.bodyTop = bodyTop
        self.bodyBottom = bodyBottom
        self.topKey = topKey ?? primaryKey
        self.topKeyInk = topKeyInk
        self.primaryKey = primaryKey
        self.primaryKeyInk = primaryKeyInk
        self.deepKey = deepKey
        self.deepKeyInk = deepKeyInk
        self.opKey = opKey ?? primaryKey.opacity(0.92)
        self.opKeyInk = opKeyInk
        self.eqKey = eqKey ?? deepKey
        self.eqKeyInk = eqKeyInk
        self.accentClear = accentClear
        self.accentClearInk = accentClearInk
        self.dpadBg = dpadBg ?? primaryKey
        self.dpadOkBg = dpadOkBg ?? deepKey
        self.dpadInk = dpadInk
        self.keyBorder = keyBorder
        self.lcdBorder = lcdBorder
        self.shiftLabel = shiftLabel
        self.alphaLabel = alphaLabel
        self.onLabel = onLabel ?? shiftLabel
        self.brandMain = brandMain
        self.brandAccent = brandAccent
        self.tiStripBg = tiStripBg
        self.tiStripInk = tiStripInk
        self.tiActiveBg = tiActiveBg
    }
}

public struct GraphFunctionItem: Identifiable, Equatable {
    public let id: Int
    public let name: String
    public var expression: String
    public var isEnabled: Bool
    public let colorHex: UInt32

    public var swiftUIColor: Color {
        Color(
            red: Double((colorHex >> 16) & 0xFF) / 255.0,
            green: Double((colorHex >> 8) & 0xFF) / 255.0,
            blue: Double(colorHex & 0xFF) / 255.0
        )
    }
}

public struct CalcHistoryEntry: Identifiable, Equatable {
    public let id = UUID()
    public let nodes: [MathNode]
    public var expression: String { MathEditor.serialize(nodes) }
    public let value: ComplexNumber
    public let pair: CoordinatePair?
    public let formatted: String
    /// Hidden by AC; ▲ still recalls it.
    public var cleared = false
}

public enum EquationSubMode: String, CaseIterable, Identifiable {
    case simul2 = "SIMUL2"
    case simul3 = "SIMUL3"
    case simul4 = "SIMUL4"
    case poly2 = "POLY2"
    case poly3 = "POLY3"
    case poly4 = "POLY4"

    public var id: String { rawValue }
}

public enum VectorOp: String, CaseIterable, Identifiable {
    case add = "A + B"
    case sub = "A − B"
    case dot = "A · B"
    case cross = "A × B"
    case magA = "|A|"
    case angle = "∠(A,B)"
    public var id: String { rawValue }
}

public enum MatrixOp: String, CaseIterable, Identifiable {
    case add = "A + B"
    case sub = "A − B"
    case mul = "A × B"
    case detA = "det(A)"
    case invA = "A⁻¹"
    case transA = "Aᵀ"
    case rrefA = "rref(A)"
    case rankA = "rank(A)"

    public var id: String { rawValue }
}

public enum GraphPlotMode: String, CaseIterable, Identifiable {
    case function = "Func"
    case parametric = "Param"
    case polar = "Polar"
    public var id: String { rawValue }
}

@MainActor
@Observable
public final class CalculatorState {
    public let engine = MathEngine()

    // Navigation & Mode
    public var mode: CalcAppMode = .calculate
    public var previousMode: CalcAppMode = .calculate
    public var homeSelectionIndex: Int = 0

    // Modifiers & Settings
    public var isShift: Bool = false
    public var isAlpha: Bool = false
    public var isSto: Bool = false
    public var isHyp: Bool = false
    /// SHIFT DEL: the next template key takes the value to the right of the cursor.
    public var isIns: Bool = false
    public var lang: Lang = {
        if let saved = UserDefaults.standard.string(forKey: "CasioSim.lang"), let l = Lang(rawValue: saved) { return l }
        return Locale.preferredLanguages.first?.hasPrefix("vi") == true ? .vi : .en
    }() {
        didSet { UserDefaults.standard.set(lang.rawValue, forKey: "CasioSim.lang") }
    }
    public func t(_ s: String) -> String { translate(s, to: lang) }
    public var helpOpen: Bool = false
    public var helpTopicsOpen: Set<String> = []
    public var theme: CalculatorTheme = {
        if let saved = UserDefaults.standard.string(forKey: "CasioSim.theme.v2"),
           let t = CalculatorTheme(rawValue: saved) { return t }
        return .flexio
    }() {
        didSet { UserDefaults.standard.set(theme.rawValue, forKey: "CasioSim.theme.v2") }
    }
    public var customIsLight: Bool = true
    public var customBodyColor: Color = Color(red: 0.96, green: 0.94, blue: 0.95)
    public var customKeyColor: Color = Color(red: 0.78, green: 0.16, blue: 0.24)
    public var customAccentColor: Color = Color(red: 0.90, green: 0.34, blue: 0.30)

    public var palette: ThemePalette {
        switch theme {
        case .flexio:
            // FLEXIO Fx799VN Matte White, Silver-Gray & Golden Amber Palette
            return ThemePalette(
                isLight: true,
                bodyTop: Color(red: 0.969, green: 0.973, blue: 0.980),      // #F7F8FA
                bodyBottom: Color(red: 0.922, green: 0.933, blue: 0.949),   // #EBEEF2
                primaryKey: Color(red: 0.875, green: 0.890, blue: 0.910),   // #DFE3E8 pearl-gray numbers
                deepKey: Color(red: 0.765, green: 0.784, blue: 0.808),      // #C3C8CE silver-gray sci keys
                accentClear: Color(red: 0.957, green: 0.718, blue: 0.169),  // #F4B72B golden-amber DEL/AC
                shiftLabel: Color(red: 0.235, green: 0.259, blue: 0.290),   // #3C424A charcoal SHIFT
                alphaLabel: Color(red: 0.769, green: 0.518, blue: 0.176),   // #C4842D ochre ALPHA
                brandMain: Color(red: 0.290, green: 0.314, blue: 0.345),    // #4A5058 graphite brand
                brandAccent: Color(red: 0.431, green: 0.459, blue: 0.490),  // #6E757D silver model
                tiStripBg: Color(red: 0.906, green: 0.918, blue: 0.937),    // #E7EAEF
                tiStripInk: Color(red: 0.204, green: 0.227, blue: 0.251),   // #343A40
                tiActiveBg: Color(red: 0.957, green: 0.718, blue: 0.169),   // #F4B72B
                topKey: Color(red: 0.706, green: 0.725, blue: 0.749),       // #B4B9BF silver top pills
                topKeyInk: Color(red: 0.145, green: 0.165, blue: 0.188),
                primaryKeyInk: Color(red: 0.137, green: 0.157, blue: 0.180),
                deepKeyInk: Color(red: 0.145, green: 0.165, blue: 0.188),
                opKey: Color(red: 0.980, green: 0.984, blue: 0.988),        // #FAFBFC crisp white operators
                opKeyInk: Color(red: 0.137, green: 0.157, blue: 0.180),
                eqKey: Color(red: 0.980, green: 0.984, blue: 0.988),        // #FAFBFC crisp white =
                eqKeyInk: Color(red: 0.137, green: 0.157, blue: 0.180),
                accentClearInk: .white,
                dpadBg: Color(red: 0.698, green: 0.718, blue: 0.741),       // #B2B7BD silver D-pad
                dpadOkBg: Color(red: 0.612, green: 0.635, blue: 0.663),     // #9CA2A9
                dpadInk: Color(red: 0.149, green: 0.169, blue: 0.192),
                keyBorder: Color(red: 0.157, green: 0.188, blue: 0.220).opacity(0.16),
                lcdBorder: Color(red: 0.553, green: 0.576, blue: 0.608),    // #8D939B matte gray bezel
                onLabel: Color(red: 0.851, green: 0.325, blue: 0.310)       // #D9534F coral ON
            )
        case .whiteBlue:
            return ThemePalette(
                isLight: true,
                bodyTop: Color(red: 0.95, green: 0.96, blue: 0.98),
                bodyBottom: Color(red: 0.88, green: 0.91, blue: 0.95),
                primaryKey: Color(red: 0.13, green: 0.44, blue: 0.78),
                deepKey: Color(red: 0.09, green: 0.35, blue: 0.66),
                accentClear: Color(red: 0.10, green: 0.56, blue: 0.85),
                shiftLabel: Color(red: 0.72, green: 0.45, blue: 0.05),
                alphaLabel: Color(red: 0.78, green: 0.16, blue: 0.22),
                brandMain: Color(red: 0.80, green: 0.14, blue: 0.22),
                brandAccent: Color(red: 0.12, green: 0.36, blue: 0.68),
                tiStripBg: Color(red: 0.84, green: 0.89, blue: 0.95),
                tiStripInk: Color(red: 0.14, green: 0.30, blue: 0.52),
                tiActiveBg: Color(red: 0.08, green: 0.42, blue: 0.80)
            )
        case .whiteRed:
            // T1 Worlds White Jersey Palette: Pure White (#FAFAFC), T1 Crimson (#E2012D), Jet Black (#14151A), Champion Gold (#C89B3C)
            return ThemePalette(
                isLight: true,
                bodyTop: Color(red: 0.985, green: 0.985, blue: 0.99),
                bodyBottom: Color(red: 0.935, green: 0.935, blue: 0.95),
                primaryKey: Color(red: 0.886, green: 0.004, blue: 0.176), // #E2012D T1 Crimson
                deepKey: Color(red: 0.09, green: 0.095, blue: 0.115),     // #17181D Jet Black trim
                accentClear: Color(red: 0.784, green: 0.608, blue: 0.235), // #C89B3C Champion Gold
                shiftLabel: Color(red: 0.72, green: 0.52, blue: 0.10),     // Gold SHIFT
                alphaLabel: Color(red: 0.886, green: 0.004, blue: 0.176),  // T1 Red ALPHA
                brandMain: Color(red: 0.886, green: 0.004, blue: 0.176),
                brandAccent: Color(red: 0.10, green: 0.10, blue: 0.13),
                tiStripBg: Color(red: 0.95, green: 0.95, blue: 0.96),
                tiStripInk: Color(red: 0.12, green: 0.12, blue: 0.15),
                tiActiveBg: Color(red: 0.886, green: 0.004, blue: 0.176)
            )
        case .darkCW:
            return ThemePalette(
                isLight: false,
                bodyTop: Color(red: 0.14, green: 0.15, blue: 0.17),
                bodyBottom: Color(red: 0.10, green: 0.11, blue: 0.13),
                primaryKey: Color(red: 0.22, green: 0.25, blue: 0.30),
                deepKey: Color(red: 0.16, green: 0.18, blue: 0.22),
                accentClear: Color(red: 0.16, green: 0.45, blue: 0.72),
                shiftLabel: Color(red: 0.90, green: 0.72, blue: 0.30),
                alphaLabel: Color(red: 0.95, green: 0.42, blue: 0.48),
                brandMain: Color.white.opacity(0.92),
                brandAccent: Color(red: 0.65, green: 0.78, blue: 0.92),
                tiStripBg: Color(red: 0.22, green: 0.24, blue: 0.28),
                tiStripInk: Color.white.opacity(0.85),
                tiActiveBg: Color(red: 0.14, green: 0.46, blue: 0.80)
            )
        case .custom:
            return ThemePalette(
                isLight: customIsLight,
                bodyTop: customBodyColor,
                bodyBottom: customBodyColor.opacity(0.88),
                primaryKey: customKeyColor,
                deepKey: customKeyColor.opacity(0.82),
                accentClear: customAccentColor,
                shiftLabel: customIsLight ? Color(red: 0.72, green: 0.45, blue: 0.05) : Color(red: 0.92, green: 0.74, blue: 0.30),
                alphaLabel: customIsLight ? Color(red: 0.18, green: 0.42, blue: 0.75) : Color(red: 0.95, green: 0.45, blue: 0.50),
                brandMain: customKeyColor,
                brandAccent: customIsLight ? Color.black.opacity(0.65) : Color.white.opacity(0.8),
                tiStripBg: customKeyColor.opacity(0.16),
                tiStripInk: customIsLight ? customKeyColor : .white,
                tiActiveBg: customKeyColor
            )
        }
    }

    public func cycleTheme() {
        let all = CalculatorTheme.allCases
        if let idx = all.firstIndex(of: theme) {
            theme = all[(idx + 1) % all.count]
        }
    }
    public var angleUnit: AngleUnit = .deg
    public var displayFormat: ResultDisplayFormat = .standard
    public var complexPolarDisplay: Bool = false
    public var alwaysOnTop: Bool = false
    public var highContrastLCD: Bool = false

    // SHIFT+SOLVE & CALC State
    public var solvePromptActive: Bool = false
    public var calcPromptActive: Bool = false
    public var solveEquation: String = ""
    public var solveInitialGuess: String = "0"
    /// False until a value is typed, so the first key replaces the suggested one.
    private var solveTyped = false
    public var solveResultX: String = ""
    public var solveResidual: String = ""
    public var solveError: String? = nil

    // TI-Style Graph State
    public var graphFunctions: [GraphFunctionItem] = [
        GraphFunctionItem(id: 0, name: "Y₁", expression: "sin(x)", isEnabled: true, colorHex: 0x1A62C6),
        GraphFunctionItem(id: 1, name: "Y₂", expression: "0.25x^2 - 1", isEnabled: true, colorHex: 0xD13636),
        GraphFunctionItem(id: 2, name: "Y₃", expression: "", isEnabled: false, colorHex: 0x1E8E4B),
        GraphFunctionItem(id: 3, name: "Y₄", expression: "", isEnabled: false, colorHex: 0x8A3AB9)
    ]
    public var graphXMin: Double = -8.0
    public var graphXMax: Double = 8.0
    public var graphYMin: Double = -5.0
    public var graphYMax: Double = 5.0
    public var graphTraceEnabled: Bool = false
    public var graphTraceX: Double = 0.0
    public var graphTraceFuncIndex: Int = 0
    public var graphShowFeatures: Bool = true
    public var graphShowEditor: Bool = false
    public var graphUseRadians: Bool = true
    public var graphPlotMode: GraphPlotMode = .function
    public var paramXExpr: String = "3cos(t)"
    public var paramYExpr: String = "3sin(t)"
    public var paramTMin: String = "0"
    public var paramTMax: String = "2pi"
    public var polarRExpr: String = "3cos(3t)"
    public var polarTMax: String = "2pi"
    public var graphShowTangent: Bool = false
    public var graphShowShade: Bool = false
    public var graphShadeA: String = "0"
    public var graphShadeB: String = "3.14159"
    public var graphSplitTable: Bool = false

    // Calculate / Complex State
    public var editor = MathEditor()
    /// Linear form of the input. Setting it replaces the input with one token per character.
    public var expression: String {
        get { editor.text }
        set { editor = MathEditor(text: newValue) }
    }
    /// True right after "=": the next key starts a new expression, as on a real calculator.
    public var startsFresh = false
    /// Value of the expression on screen; nil as soon as the expression is edited.
    public var lastResult: ComplexNumber? = nil
    private var pair: CoordinatePair? = nil
    public var formattedResult: String = ""
    public var errorMessage: String? = nil
    public var history: [CalcHistoryEntry] = []
    public var historyCursor: Int? = nil

    // Memory Variables (Ans, PreAns, M, A..F, x, y, z)
    public var variables: [String: ComplexNumber] = [
        "Ans": .zero,
        "PreAns": .zero,
        "M": .zero,
        "A": .zero, "B": .zero, "C": .zero, "D": .zero, "E": .zero, "F": .zero,
        "x": .zero, "y": .zero, "z": .zero
    ]

    // Equation Mode State (up to 4 unknowns & deg 4)
    public var eqSubMode: EquationSubMode = .poly2
    public var polyCoeffs: [String] = ["1", "-5", "6", "0", "0"]
    public var simulCoeffs: [[String]] = [
        ["2", "1", "0", "0", "5"],
        ["1", "-1", "0", "0", "1"],
        ["0", "0", "1", "0", "3"],
        ["0", "0", "0", "1", "4"]
    ]
    public var eqResultLines: [String] = []
    public var eqLastNumericRoots: [ComplexNumber] = []

    // Matrix Mode State (2x2, 3x3, 4x4)
    public var matSize: Int = 2
    public var matA: [[String]] = [
        ["1", "2", "0", "0"],
        ["3", "4", "0", "0"],
        ["0", "0", "1", "0"],
        ["0", "0", "0", "1"]
    ]
    public var matB: [[String]] = [
        ["2", "0", "0", "0"],
        ["1", "2", "0", "0"],
        ["0", "0", "1", "0"],
        ["0", "0", "0", "1"]
    ]
    public var matOp: MatrixOp = .mul
    public var matResultLines: [String] = []

    // Vector Mode State (2D / 3D)
    public var vecIs3D: Bool = true
    public var vecA: [String] = ["1", "2", "3"]
    public var vecB: [String] = ["4", "5", "6"]
    public var vecOp: VectorOp = .cross
    public var vecResult: String = ""

    // Inequality Mode State (Degree 2 & 3)
    public var ineqDegree: Int = 2
    public var ineqSign: InequalitySign = .gt
    public var ineqCoeffs: [String] = ["1", "-5", "6", "0"]
    public var ineqResult: String = ""

    // Limit Mode State (Vinacal Lim)
    public var limitExpr: String = "sin(x)/x"
    public var limitTarget: String = "0"
    public var limitDir: LimitDirection = .both
    public var limitResult: String = ""

    // Statistics Mode State (1-Var & 2-Var Linear Reg)
    public var statIs2Var: Bool = false
    public var statXInput: String = "2, 4, 6, 8, 10"
    public var statYInput: String = "3, 7, 11, 15, 19"
    public var statResultLines: [String] = []

    // VERIFY Mode State
    public var verifyLhs: String = "sin(30)"
    public var verifyOp: VerifyOperator = .eq
    public var verifyRhs: String = "1/2"
    public var verifyResult: String = ""

    // Lookup screens (nil group: the category menu)
    public var elementQuery: String = ""
    public var constGroup: Int? = nil
    public var convGroup: Int? = nil
    public var convInput: String = "100"
    public var convFrom: Int = 0
    public var convTo: Int = 0

    // Distribution State (fx-880BTG DIST)
    public var distType: DistributionType = .normalCD
    public var distP1: String = "-1"   // x / lower / area / k
    public var distP2: String = "1"    // upper / n / lambda
    public var distP3: String = "0"    // mean / p
    public var distP4: String = "1"    // sd
    public var distResult: String = ""

    // Ratio State (fx-880BTG RATIO)
    public var ratioSolveRight: Bool = true // false: A:B = X:D, true: A:B = C:X
    public var ratioA: String = "3"
    public var ratioB: String = "4"
    public var ratioCD: String = "9"
    public var ratioResult: String = ""

    // Math Box State (fx-880BTG Dice / Coin)
    public var mathBoxIsDice: Bool = true
    public var mathBoxCount: Int = 2
    public var mathBoxTrials: String = "100"
    public var mathBoxSummary: MathBoxSummary? = nil

    // Spreadsheet State (fx-880BTG Mini Sheet A1..C6)
    public var sheetGrid: [[String]] = [
        ["10", "20", "=A1+B1"],
        ["15", "25", "=A2+B2"],
        ["30", "40", "=A3+B3"],
        ["=SUM(A1:A3)", "=SUM(B1:B3)", "=MEAN(C1:C3)"],
        ["", "", ""],
        ["", "", ""]
    ]
    public var sheetEvaluated: [[Double?]] = []

    // TVM Financial Solver State (TI-84 Chapter 14)
    public var tvmTarget: TVMTarget = .pmt
    public var tvmN: String = "60"      // 60 months
    public var tvmI: String = "6"       // 6% annual
    public var tvmPV: String = "20000"  // $20,000 loan
    public var tvmPMT: String = "0"
    public var tvmFV: String = "0"
    public var tvmPY: String = "12"
    public var tvmResult: String = ""

    // Table Mode State
    public var tableFx: String = "x^2 - 2x"
    public var tableGx: String = ""
    public var tableStart: String = "0"
    public var tableEnd: String = "5"
    public var tableStep: String = "1"
    public var tableRows: [CasioMathCore.TableRow] = []
    public var tableError: String? = nil

    // Base-N Mode State
    public var currentBase: NumberBase = .dec
    public var baseInput: String = "255"
    public var baseValue: Int32 = 255
    public var baseError: String? = nil

    // Catalog Items
    public let catalogItems: [(label: String, insert: String, desc: String)] = [
        ("∫(f(x),a,b)", "∫(x^2,0,1)", "Definite Integral"),
        ("d/dx(f(x),a)", "d/dx(x^3,2)", "Derivative at x=a"),
        ("Σ(f(x),a,b)", "Σ(x,1,10)", "Summation"),
        ("Π(f(x),a,b)", "Π(x,1,5)", "Product"),
        ("logₐ(b)", "log(2,8)", "Logarithm base a"),
        ("∛(x)", "∛(", "Cube root"),
        ("ⁿ√(x)", "nthRoot(3,27)", "Nth root"),
        ("nCr", "C", "Combination"),
        ("nPr", "P", "Permutation"),
        ("abs(x)", "abs(", "Absolute value"),
        ("gcd(a,b)", "gcd(", "Greatest common divisor"),
        ("lcm(a,b)", "lcm(", "Least common multiple"),
        ("Ran#", "Ran#", "Random [0,1)"),
        ("RanInt(a,b)", "RanInt(1,6)", "Random integer"),
        ("Arg(z)", "Arg(", "Complex argument"),
        ("Conjg(z)", "Conjg(", "Complex conjugate")
    ]

    public init() {}

    /// The guide topic that explains the current screen.
    public var guideTopic: String {
        if solvePromptActive || calcPromptActive { return "SOLVE" }
        if mode == .calculate && editor.isEmpty { return "HOME" }
        return Guide.topics.contains { $0.id == mode.rawValue } ? mode.rawValue : "HOME"
    }

    public func openHelp() {
        helpTopicsOpen = [guideTopic]
        helpOpen = true
    }

    // MARK: - Expression Editing

    public enum InputTemplate { case frac, sqrt, pow }

    /// `value` is what the engine reads when it differs from the shown symbol (constants).
    public func insert(_ text: String, value: String? = nil) {
        if inMenu { pick(text); return }
        if promptActive { typeInPrompt(text); return }
        typeKey(lead: text) { $0.insertToken(text, value: value) }
    }

    /// Fraction, root and power keys open a template with input slots; `before` is typed first (10^x, e^x, ×10^x).
    public func insertTemplate(_ template: InputTemplate, before: String? = nil) {
        guard mode != .baseN, !inMenu else { return }
        if promptActive {
            typeInPrompt((before ?? "") + (template == .frac ? "/" : template == .sqrt ? "√(" : "^"))
            return
        }
        let ins = isIns
        let kind: MathNode.Kind = template == .frac ? .frac : template == .sqrt ? .sqrt : .pow
        typeKey(lead: template == .pow && before == nil ? "^" : "") { ed in
            if let before { ed.insertToken(before) }
            ed.insertTemplate(kind, wrapRight: ins)
        }
    }

    private func typeKey(lead: String, _ edit: (inout MathEditor) -> Void) {
        if mode != .calculate && mode != .complex {
            if mode == .baseN {
                appendBaseInput(lead)
                return
            }
            if mode == .home {
                mode = calcMode
            } else {
                return
            }
        }

        if startsFresh { editor = MathEditor() }

        let isOperatorStart = ["+", "−", "-", "×", "÷", "^", "²", "³", "⁻¹", "!", "%", "C", "P"].contains(lead) || lead.contains("▸")
        if lastResult != nil && editor.isEmpty && isOperatorStart {
            editor.insertToken("Ans")
        }

        edit(&editor)
        clearResult()
        clearFlags()
    }

    private var promptActive: Bool { solvePromptActive || calcPromptActive }

    private func typeInPrompt(_ text: String) {
        solveInitialGuess = (solveTyped ? solveInitialGuess : "") + text
        solveTyped = true
        clearFlags()
    }

    /// COMP or CMPLX: where the calculator returns from a screen opened on top of it.
    var calcMode: CalcAppMode {
        mode == .complex || (CalcAppMode.overlays.contains(mode) && previousMode == .complex) ? .complex : .calculate
    }

    private func clearFlags() {
        isShift = false; isAlpha = false; isSto = false; isHyp = false; isIns = false
    }

    /// The expression changed, so the previous result no longer belongs to it.
    private func clearResult() {
        lastResult = nil
        pair = nil
        formattedResult = ""
        errorMessage = nil
        startsFresh = false
    }

    // MARK: - CONST and CONV menus: a category, then an item, each picked by its key

    static let menuKeys = Array("123456789ABCDEFMx").map(String.init)
    public var inMenu: Bool { mode == .constMenu || mode == .convMenu }

    public func pick(_ key: String) {
        guard let i = Self.menuKeys.firstIndex(of: key) else { return }
        clearFlags()
        if mode == .constMenu {
            if let g = constGroup {
                guard Lookup.constantGroups[g].items.indices.contains(i) else { return }
                let item = Lookup.constantGroups[g].items[i]
                insertLookup(item.sym, value: "(\(item.val))")
            } else if Lookup.constantGroups.indices.contains(i) {
                constGroup = i
            }
        } else if let g = convGroup {
            if Lookup.unitGroups[g].cmds.indices.contains(i) { insertLookup(Lookup.unitGroups[g].cmds[i]) }
        } else if Lookup.unitGroups.indices.contains(i) {
            let group = Lookup.unitGroups[i]
            convGroup = i
            let first = group.cmds[0].components(separatedBy: "▸")
            convFrom = group.units.firstIndex { $0.sym == first[0] } ?? 0
            convTo = group.units.firstIndex { $0.sym == first[1] } ?? 0
        }
    }

    /// Leaves the lookup screen and types the item into the calculation.
    public func insertLookup(_ text: String, value: String? = nil) {
        mode = calcMode
        insert(text, value: value)
    }

    public var convertedValue: Double? {
        guard let g = convGroup, let v = try? engine.evaluateReal(convInput) else { return nil }
        let units = Lookup.unitGroups[g].units
        return Lookup.convert(v, from: units[convFrom], to: units[convTo])
    }

    /// SHIFT DEL (INS)
    func armInsert() {
        clearFlags()
        startsFresh = false
        isIns = true
    }

    public func backspace() {
        if mode == .baseN {
            if !baseInput.isEmpty {
                baseInput.removeLast()
                updateBaseValue()
            }
            return
        }
        guard mode == .calculate || mode == .complex else { return }
        if promptActive {
            solveTyped = true
            let token = solveInitialGuess.range(of: "([a-zA-Z⁻¹]+\\(|PreAns|Ans|.)$", options: .regularExpression)
            if let token { solveInitialGuess.removeSubrange(token) }
        } else {
            editor.deleteBack()
            clearResult()
        }
        clearFlags()
    }

    /// AC / ON / Esc. Variables, Ans, settings and data typed into the other modes are kept.
    public func allClear() {
        clearFlags()
        solvePromptActive = false
        calcPromptActive = false
        solveResultX = ""
        solveResidual = ""
        solveError = nil
        if mode == .baseN {
            baseInput = "0"
            baseValue = 0
            baseError = nil
            return
        }
        mode = calcMode
        editor = MathEditor()
        clearResult()
        historyCursor = nil
        for i in history.indices { history[i].cleared = true }
    }

    public func moveCursorLeft() {
        if inMenu {
            constGroup = nil
            convGroup = nil
            return
        }
        if mode == .home {
            homeSelectionIndex = (homeSelectionIndex + CalcAppMode.homeApps.count - 1) % CalcAppMode.homeApps.count
            return
        }
        if mode == .graph {
            if graphTraceEnabled {
                graphTraceX -= (graphXMax - graphXMin) / 40.0
            } else {
                graphPan(dx: -(graphXMax - graphXMin) * 0.15, dy: 0)
            }
            return
        }
        startsFresh = false
        editor.moveLeft()
    }

    public func moveCursorRight() {
        if mode == .home {
            homeSelectionIndex = (homeSelectionIndex + 1) % CalcAppMode.homeApps.count
            return
        }
        if mode == .graph {
            if graphTraceEnabled {
                graphTraceX += (graphXMax - graphXMin) / 40.0
            } else {
                graphPan(dx: (graphXMax - graphXMin) * 0.15, dy: 0)
            }
            return
        }
        startsFresh = false
        editor.moveRight()
    }

    public func moveUp() {
        if mode == .home {
            let count = CalcAppMode.homeApps.count
            homeSelectionIndex = (homeSelectionIndex + count - 1) % count
            return
        }
        if mode == .graph {
            if graphTraceEnabled {
                graphTraceFuncIndex = (graphTraceFuncIndex + 1) % graphFunctions.count
            } else {
                graphPan(dx: 0, dy: (graphYMax - graphYMin) * 0.15)
            }
            return
        }
        if !startsFresh && editor.moveVertical(up: true) { return }
        guard !history.isEmpty else { return }
        if let cur = historyCursor {
            let next = max(0, cur - 1)
            historyCursor = next
            loadHistoryItem(history[next])
        } else {
            let last = history.count - 1
            historyCursor = last
            loadHistoryItem(history[last])
        }
    }

    public func moveDown() {
        if mode == .home {
            let count = CalcAppMode.homeApps.count
            homeSelectionIndex = (homeSelectionIndex + 1) % count
            return
        }
        if mode == .graph {
            if graphTraceEnabled {
                graphTraceFuncIndex = (graphTraceFuncIndex + graphFunctions.count - 1) % graphFunctions.count
            } else {
                graphPan(dx: 0, dy: -(graphYMax - graphYMin) * 0.15)
            }
            return
        }
        if !startsFresh && editor.moveVertical(up: false) { return }
        guard let cur = historyCursor else { return }
        if cur + 1 < history.count {
            historyCursor = cur + 1
            loadHistoryItem(history[cur + 1])
        } else {
            historyCursor = nil
            editor = MathEditor()
            clearResult()
        }
    }

    public func loadHistoryItem(_ item: CalcHistoryEntry) {
        editor = MathEditor(item.nodes)
        clearResult()
        lastResult = item.value
        pair = item.pair
        formattedResult = item.formatted
    }

    public func pressOKOrEXE() {
        isShift = false
        switch mode {
        case .home:
            let target = CalcAppMode.homeApps[homeSelectionIndex]
            openMode(target)
        case .calculate, .complex:
            if solvePromptActive {
                runShiftSolve()
            } else if calcPromptActive {
                runCalcSubstitute()
            } else {
                evaluateCurrentExpression()
            }
        case .equation:
            solveCurrentEquation()
        case .matrix:
            computeMatrix()
        case .table:
            generateTable()
        case .baseN:
            updateBaseValue()
        case .graph:
            graphShowEditor = false
        case .vector:
            computeVector()
        case .ineq:
            solveInequality()
        case .limit:
            computeLimit()
        case .stat:
            computeStats()
        case .verify:
            computeVerify()
        case .distribution:
            computeDistribution()
        case .ratio:
            computeRatio()
        case .mathBox:
            runMathBox()
        case .spreadsheet:
            recalcSheet()
        case .tvm:
            computeTVM()
        case .settings, .catalog, .constMenu, .convMenu, .varsMenu, .elements:
            goBack()
        }
    }

    // MARK: - SHIFT+SOLVE & CALC

    public func openShiftSolve() {
        if mode != .calculate {
            openMode(.calculate)
        }
        clearFlags()
        calcPromptActive = false
        solveTyped = false
        solveEquation = expression.trimmingCharacters(in: .whitespaces).isEmpty ? "2^x + x = 10" : expression
        solveResultX = ""
        solveResidual = ""
        solveError = nil
        solvePromptActive = true
    }

    public func runShiftSolve() {
        solveError = nil
        let guess = (try? engine.evaluateReal(solveInitialGuess.isEmpty ? "0" : solveInitialGuess)) ?? 0.0
        do {
            let res = try NumericalSolver.solve(
                equation: solveEquation,
                initialGuess: guess,
                angleUnit: angleUnit,
                variables: variables,
                engine: engine
            )
            let val = ComplexNumber(res.x, 0)
            variables["x"] = val
            variables["Ans"] = val
            if solveEquation != expression { expression = solveEquation }
            lastResult = val
            pair = nil
            solveResultX = NumberFormatterHelper.format(res.x, mode: displayFormat)
            solveResidual = NumberFormatterHelper.formatDecimal(res.residual, maxDigits: 6)
            formattedResult = "X = \(solveResultX)"
        } catch let err as CalcError {
            clearResult()
            solveError = err == .mathError("Can't Solve") ? "Can't Solve" : err.shortTitle
            solveResultX = ""
            solveResidual = ""
        } catch {
            solveError = "Can't Solve"
            solveResultX = ""
            solveResidual = ""
        }
    }

    public func openCalcSubstitute() {
        if mode != .calculate {
            openMode(.calculate)
        }
        clearFlags()
        solvePromptActive = false
        solveTyped = false
        solveEquation = expression.trimmingCharacters(in: .whitespaces).isEmpty ? "x^2 + 3x - 1" : expression
        solveResultX = ""
        solveError = nil
        calcPromptActive = true
    }

    public func runCalcSubstitute() {
        solveError = nil
        do {
            let xVal = try engine.evaluateReal(solveInitialGuess.isEmpty ? "0" : solveInitialGuess)
            var vars = variables
            vars["x"] = ComplexNumber(xVal, 0)
            let ctx = EvalContext(angleUnit: angleUnit, complexMode: false, variables: vars)
            let val = try engine.evaluate(solveEquation, context: ctx)
            variables["x"] = ComplexNumber(xVal, 0)
            variables["Ans"] = val
            if solveEquation != expression { expression = solveEquation }
            lastResult = val
            pair = nil
            solveResultX = formatValue(val)
            formattedResult = solveResultX
        } catch let err as CalcError {
            clearResult()
            solveError = err.shortTitle
            solveResultX = ""
        } catch {
            solveError = "Math ERROR"
            solveResultX = ""
        }
    }

    // MARK: - Graph Helpers

    public func graphZoom(factor: Double) {
        let cx = 0.5 * (graphXMin + graphXMax)
        let cy = 0.5 * (graphYMin + graphYMax)
        let hx = max(0.05, min(1000.0, 0.5 * (graphXMax - graphXMin) * factor))
        let hy = max(0.05, min(1000.0, 0.5 * (graphYMax - graphYMin) * factor))
        graphXMin = cx - hx
        graphXMax = cx + hx
        graphYMin = cy - hy
        graphYMax = cy + hy
    }

    public func graphZoomStandard() {
        graphXMin = -10.0; graphXMax = 10.0
        graphYMin = -6.5; graphYMax = 6.5
    }

    public func graphZoomTrig() {
        graphUseRadians = true
        graphXMin = -2.0 * .pi; graphXMax = 2.0 * .pi
        graphYMin = -3.5; graphYMax = 3.5
    }

    public func graphPan(dx: Double, dy: Double) {
        graphXMin += dx; graphXMax += dx
        graphYMin += dy; graphYMax += dy
    }

    public func openMode(_ target: CalcAppMode) {
        if !CalcAppMode.overlays.contains(mode) { previousMode = mode }
        mode = target
        clearFlags()
        solvePromptActive = false
        calcPromptActive = false
        constGroup = nil
        convGroup = nil
        // The samples computed below must not replace the user's Ans.
        let ans = variables["Ans"]
        defer { variables["Ans"] = ans }
        if target == .equation && eqResultLines.isEmpty {
            solveCurrentEquation()
        } else if target == .matrix && matResultLines.isEmpty {
            computeMatrix()
        } else if target == .table && tableRows.isEmpty {
            generateTable()
        } else if target == .vector && vecResult.isEmpty {
            computeVector()
        } else if target == .ineq && ineqResult.isEmpty {
            solveInequality()
        } else if target == .limit && limitResult.isEmpty {
            computeLimit()
        } else if target == .stat && statResultLines.isEmpty {
            computeStats()
        } else if target == .verify && verifyResult.isEmpty {
            computeVerify()
        } else if target == .distribution && distResult.isEmpty {
            computeDistribution()
        } else if target == .ratio && ratioResult.isEmpty {
            computeRatio()
        } else if target == .mathBox && mathBoxSummary == nil {
            runMathBox()
        } else if target == .spreadsheet && sheetEvaluated.isEmpty {
            recalcSheet()
        } else if target == .tvm && tvmResult.isEmpty {
            computeTVM()
        }
    }

    public func goBack() {
        clearFlags()
        if mode != .home && CalcAppMode.overlays.contains(mode) {
            mode = previousMode
        } else if mode != .home {
            mode = .home
        }
    }

    public func evaluateCurrentExpression() {
        let trimmed = expression.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        errorMessage = nil
        historyCursor = nil

        let ctx = EvalContext(
            angleUnit: angleUnit,
            complexMode: calcMode == .complex,
            variables: variables
        )

        do {
            let (val, coords) = try engine.evaluateWithPair(trimmed, context: ctx)
            if let coords {
                variables["x"] = ComplexNumber(coords.a)
                variables["y"] = ComplexNumber(coords.b)
            }
            pair = (trimmed.hasPrefix("Pol(") || trimmed.hasPrefix("Rec(")) && coords?.a == val.re ? coords : nil
            variables["PreAns"] = variables["Ans"] ?? .zero
            variables["Ans"] = val
            lastResult = val
            showResult()
            // 5cm▸in reads 1.968503937, not 250/127; S⇔D still gives the fraction
            if trimmed.contains("▸") && displayFormat == .standard { formattedResult = val.formatted(mode: .decimal) }
            history.append(CalcHistoryEntry(nodes: editor.root, value: val, pair: pair, formatted: formattedResult))
            startsFresh = true
            if history.count > 50 { history.removeFirst() }
        } catch {
            clearResult()
            errorMessage = (error as? CalcError)?.shortTitle ?? "Math ERROR"
        }
    }

    public func cycleFormat() {
        if mode == .complex {
            complexPolarDisplay.toggle()
        } else {
            let all = ResultDisplayFormat.allCases
            if let idx = all.firstIndex(of: displayFormat) {
                displayFormat = all[(idx + 1) % all.count]
            }
        }
        showResult()
    }

    public func toggleSD() {
        if displayFormat == .standard {
            displayFormat = .decimal
        } else {
            displayFormat = .standard
        }
        showResult()
    }

    public func cycleAngleUnit() {
        let all = AngleUnit.allCases
        if let idx = all.firstIndex(of: angleUnit) {
            angleUnit = all[(idx + 1) % all.count]
        }
    }

    public func formatValue(_ val: ComplexNumber) -> String {
        val.formatted(mode: displayFormat, polar: calcMode == .complex && complexPolarDisplay, angleUnit: angleUnit)
    }

    func showResult() {
        if let p = pair {
            let (a, b) = p.name == "Pol" ? ("r", "θ") : ("x", "y")
            formattedResult = "\(a)=\(formatValue(ComplexNumber(p.a))), \(b)=\(formatValue(ComplexNumber(p.b)))"
        } else if let val = lastResult {
            formattedResult = formatValue(val)
        }
    }

    /// What STO, M+ and FACT act on: the expression on screen, or Ans when it is empty. Nil on error.
    private func currentValue() -> ComplexNumber? {
        if lastResult == nil && !editor.isEmpty { evaluateCurrentExpression() }
        return errorMessage == nil ? lastResult ?? variables["Ans"] : nil
    }

    // MARK: - Equation Solver

    public func solveCurrentEquation() {
        eqResultLines = []
        do {
            switch eqSubMode {
            case .poly2, .poly3, .poly4:
                let deg = eqSubMode == .poly2 ? 2 : (eqSubMode == .poly3 ? 3 : 4)
                let coeffs = try (0...deg).map { i -> Double in
                    try engine.evaluateReal(polyCoeffs[i].isEmpty ? "0" : polyCoeffs[i])
                }
                let sol = try EquationSolver.solvePolynomial(coefficients: coeffs)
                eqLastNumericRoots = sol.roots
                // Repeated roots share a line: x₁ = x₂ = 1
                var names: [String] = []
                for (i, r) in sol.roots.enumerated() {
                    let shown = r.formatted(mode: displayFormat)
                    names.append("x\(subscriptDigit(i + 1))")
                    if i + 1 < sol.roots.count && sol.roots[i + 1].formatted(mode: displayFormat) == shown { continue }
                    eqResultLines.append("\(names.joined(separator: " = ")) = \(shown)")
                    names = []
                }
                if let v = sol.vertex {
                    let kind = v.isMinimum ? "Min" : "Max"
                    eqResultLines.append("\(kind) x = \(NumberFormatterHelper.format(v.x, mode: displayFormat))")
                    eqResultLines.append("\(kind) y = \(NumberFormatterHelper.format(v.y, mode: displayFormat))")
                }
            case .simul2, .simul3, .simul4:
                let n = eqSubMode == .simul2 ? 2 : (eqSubMode == .simul3 ? 3 : 4)
                var a: [[Double]] = []
                var b: [Double] = []
                for r in 0..<n {
                    var row: [Double] = []
                    for c in 0..<n {
                        row.append(try engine.evaluateReal(simulCoeffs[r][c].isEmpty ? "0" : simulCoeffs[r][c]))
                    }
                    a.append(row)
                    b.append(try engine.evaluateReal(simulCoeffs[r][4].isEmpty ? "0" : simulCoeffs[r][4]))
                }
                let res = try EquationSolver.solveLinearSystem(a: a, b: b)
                let names = ["x", "y", "z", "t"]
                switch res {
                case .unique(let vals):
                    eqLastNumericRoots = vals.map { ComplexNumber($0, 0) }
                    for (i, v) in vals.enumerated() {
                        eqResultLines.append("\(names[i]) = \(NumberFormatterHelper.format(v, mode: displayFormat))")
                    }
                case .noSolution:
                    eqLastNumericRoots = []
                    eqResultLines = ["No Solution"]
                case .infiniteSolutions:
                    eqLastNumericRoots = []
                    eqResultLines = ["Infinite Solutions"]
                }
            }
        } catch let err as CalcError {
            eqResultLines = [err.shortTitle]
        } catch {
            eqResultLines = ["Math ERROR"]
        }
    }

    private func subscriptDigit(_ n: Int) -> String {
        switch n {
        case 1: return "₁"
        case 2: return "₂"
        case 3: return "₃"
        case 4: return "₄"
        default: return "\(n)"
        }
    }

    // MARK: - Matrix Solver

    public func computeMatrix() {
        matResultLines = []
        do {
            let aData = try (0..<matSize).map { r in
                try (0..<matSize).map { c in
                    try engine.evaluateReal(matA[r][c].isEmpty ? "0" : matA[r][c])
                }
            }
            let bData = try (0..<matSize).map { r in
                try (0..<matSize).map { c in
                    try engine.evaluateReal(matB[r][c].isEmpty ? "0" : matB[r][c])
                }
            }
            let mA = try MatrixValue(aData)
            let mB = try MatrixValue(bData)

            switch matOp {
            case .add:
                matResultLines = formatMatrix(try mA + mB)
            case .sub:
                matResultLines = formatMatrix(try mA - mB)
            case .mul:
                matResultLines = formatMatrix(try mA * mB)
            case .detA:
                let d = try mA.determinant()
                matResultLines = ["det(A) = \(NumberFormatterHelper.format(d, mode: displayFormat))"]
            case .invA:
                matResultLines = formatMatrix(try mA.inverted())
            case .transA:
                matResultLines = formatMatrix(mA.transposed())
            case .rrefA:
                let (rm, rk) = mA.rref()
                matResultLines = formatMatrix(rm) + ["rank(A) = \(rk)"]
            case .rankA:
                let (_, rk) = mA.rref()
                matResultLines = ["rank(A) = \(rk)"]
            }
        } catch let err as CalcError {
            matResultLines = [err.shortTitle]
        } catch {
            matResultLines = ["Math ERROR"]
        }
    }

    private func formatMatrix(_ m: MatrixValue) -> [String] {
        m.data.map { row in
            "[ " + row.map { NumberFormatterHelper.format($0, mode: displayFormat) }.joined(separator: "   ") + " ]"
        }
    }

    // MARK: - Table Generator

    public func generateTable() {
        tableError = nil
        do {
            let s = try engine.evaluateReal(tableStart)
            let e = try engine.evaluateReal(tableEnd)
            let st = try engine.evaluateReal(tableStep)
            tableRows = try TableGenerator.generate(
                fxExpr: tableFx,
                gxExpr: tableGx.isEmpty ? nil : tableGx,
                start: s,
                end: e,
                step: st,
                angleUnit: angleUnit,
                engine: engine
            )
        } catch let err as CalcError {
            tableError = err.shortTitle
            tableRows = []
        } catch {
            tableError = "Math ERROR"
            tableRows = []
        }
    }

    // MARK: - Base-N

    public func appendBaseInput(_ text: String) {
        let valid: Set<Character>
        switch currentBase {
        case .bin: valid = ["0", "1"]
        case .oct: valid = Set("01234567")
        case .dec: valid = Set("0123456789-")
        case .hex: valid = Set("0123456789ABCDEFabcdef")
        }
        let filtered = text.filter { valid.contains($0) }.uppercased()
        guard !filtered.isEmpty else { return }
        if baseInput == "0" { baseInput = "" }
        baseInput += filtered
        updateBaseValue()
    }

    public func updateBaseValue() {
        if let v = BaseNHelper.parse(baseInput, base: currentBase) {
            baseValue = v
            baseError = nil
        } else {
            baseError = "Overflow / Invalid"
        }
    }

    public func switchBase(to newBase: NumberBase) {
        currentBase = newBase
        baseInput = BaseNHelper.format(baseValue, base: newBase)
        baseError = nil
    }

    public func applyBitwiseNot() {
        baseValue = ~baseValue
        baseInput = BaseNHelper.format(baseValue, base: currentBase)
    }

    // MARK: - Vinacal Extras: Vector, INEQ, Lim, STAT, VERIF, FACT, ÷R, STO/RCL

    public func saveEquationRootsToVars() {
        let names = ["A", "B", "C", "D"]
        for (i, val) in eqLastNumericRoots.prefix(4).enumerated() {
            variables[names[i]] = val
        }
    }

    public func computeVector() {
        do {
            let ax = try engine.evaluateReal(vecA[0].isEmpty ? "0" : vecA[0])
            let ay = try engine.evaluateReal(vecA[1].isEmpty ? "0" : vecA[1])
            let az = vecIs3D ? (try engine.evaluateReal(vecA[2].isEmpty ? "0" : vecA[2])) : 0
            let bx = try engine.evaluateReal(vecB[0].isEmpty ? "0" : vecB[0])
            let by = try engine.evaluateReal(vecB[1].isEmpty ? "0" : vecB[1])
            let bz = vecIs3D ? (try engine.evaluateReal(vecB[2].isEmpty ? "0" : vecB[2])) : 0

            let vA = VectorValue(x: ax, y: ay, z: az, is3D: vecIs3D)
            let vB = VectorValue(x: bx, y: by, z: bz, is3D: vecIs3D)

            switch vecOp {
            case .add: vecResult = (vA + vB).formatted(mode: displayFormat)
            case .sub: vecResult = (vA - vB).formatted(mode: displayFormat)
            case .dot: vecResult = "A·B = \(NumberFormatterHelper.format(VectorValue.dot(vA, vB), mode: displayFormat))"
            case .cross: vecResult = VectorValue.cross(vA, vB).formatted(mode: displayFormat)
            case .magA: vecResult = "|A| = \(NumberFormatterHelper.format(vA.magnitude, mode: displayFormat))"
            case .angle:
                let ang = try VectorValue.angle(vA, vB, unit: angleUnit)
                vecResult = "θ = \(NumberFormatterHelper.format(ang, mode: displayFormat)) \(angleUnit.rawValue)"
            }
        } catch let err as CalcError {
            vecResult = err.shortTitle
        } catch {
            vecResult = "Math ERROR"
        }
    }

    public func solveInequality() {
        do {
            let coeffs = try (0...ineqDegree).map { i -> Double in
                try engine.evaluateReal(ineqCoeffs[i].isEmpty ? "0" : ineqCoeffs[i])
            }
            ineqResult = try InequalitySolver.solve(coefficients: coeffs, sign: ineqSign, format: displayFormat)
        } catch let err as CalcError {
            ineqResult = err.shortTitle
        } catch {
            ineqResult = "Math ERROR"
        }
    }

    public func computeLimit() {
        do {
            let t = (limitDir == .posInf || limitDir == .negInf) ? 0.0 : (try engine.evaluateReal(limitTarget.isEmpty ? "0" : limitTarget))
            limitResult = try LimitSolver.evaluate(
                expression: limitExpr,
                target: t,
                direction: limitDir,
                angleUnit: .rad,
                format: displayFormat,
                engine: engine
            )
        } catch let err as CalcError {
            limitResult = err.shortTitle
        } catch {
            limitResult = "Math ERROR"
        }
    }

    public func computeStats() {
        statResultLines = []
        let xTokens = statXInput.split(whereSeparator: { $0 == "," || $0 == " " || $0 == ";" }).map(String.init)
        do {
            let xs = try xTokens.map { try engine.evaluateReal($0) }
            let one = try StatisticsEngine.oneVar(xs)
            statResultLines = [
                "n = \(one.n)    x̄ = \(NumberFormatterHelper.format(one.mean, mode: displayFormat))",
                "Σx = \(NumberFormatterHelper.format(one.sumX, mode: displayFormat))    Σx² = \(NumberFormatterHelper.format(one.sumX2, mode: displayFormat))",
                "σx = \(NumberFormatterHelper.format(one.popStdDev, mode: displayFormat))    sx = \(NumberFormatterHelper.format(one.sampleStdDev, mode: displayFormat))"
            ]
            if statIs2Var {
                let yTokens = statYInput.split(whereSeparator: { $0 == "," || $0 == " " || $0 == ";" }).map(String.init)
                let ys = try yTokens.map { try engine.evaluateReal($0) }
                let reg = try StatisticsEngine.linearRegression(xs: xs, ys: ys)
                statResultLines.append("y = a + bx:  a = \(NumberFormatterHelper.format(reg.a, mode: displayFormat)),  b = \(NumberFormatterHelper.format(reg.b, mode: displayFormat))")
                statResultLines.append("r = \(NumberFormatterHelper.format(reg.r, mode: displayFormat))    r² = \(NumberFormatterHelper.format(reg.r2, mode: displayFormat))")
            }
        } catch let err as CalcError {
            statResultLines = [err.shortTitle]
        } catch {
            statResultLines = ["Syntax / Data ERROR"]
        }
    }

    public func computeVerify() {
        do {
            let ok = try VerifyEngine.evaluate(
                lhs: verifyLhs,
                op: verifyOp,
                rhs: verifyRhs,
                angleUnit: angleUnit,
                variables: variables,
                engine: engine
            )
            verifyResult = ok ? "TRUE" : "FALSE"
        } catch let err as CalcError {
            verifyResult = err.shortTitle
        } catch {
            verifyResult = "Syntax ERROR"
        }
    }

    public func applyPrimeFactorize() {
        guard let val = currentValue() else { return }
        guard val.isReal, abs(val.re - val.re.rounded()) < 1e-9, abs(val.re) < 1e14 else {
            errorMessage = "FACT needs integer"
            return
        }
        formattedResult = NumberTheoryHelper.primeFactorize(Int64(val.re.rounded()))
    }

    public func applyQuotientRemainder() {
        let root = editor.root
        let parts: [String] = root.count == 1 && root[0].kind == .frac
            ? root[0].slots.map { MathEditor.serialize($0) }
            : expression.split(separator: "÷", maxSplits: 1).map(String.init)
        guard parts.count == 2,
              let a = try? MathEngine.integer(engine.evaluateReal(parts[0], context: EvalContext(angleUnit: angleUnit, variables: variables))),
              let b = try? MathEngine.integer(engine.evaluateReal(parts[1], context: EvalContext(angleUnit: angleUnit, variables: variables))) else {
            errorMessage = "Enter a ÷ b then ÷R"
            return
        }
        do {
            let qr = try NumberTheoryHelper.quotientRemainder(Int64(a), Int64(b))
            formattedResult = "Q = \(qr.q),  R = \(qr.r)"
            errorMessage = nil
        } catch let err as CalcError {
            errorMessage = err.shortTitle
        } catch {
            errorMessage = "Math ERROR"
        }
    }

    public func showRecurringDecimal() {
        guard let val = currentValue(), val.isReal else { return }
        if let rec = NumberTheoryHelper.recurringDecimal(val.re) {
            formattedResult = rec
        }
    }

    public func storeCurrentValue(to name: String) {
        if let val = currentValue() {
            variables[name] = val
            formattedResult = "\(formatValue(val)) → \(name)"
        }
        clearFlags()
    }

    public func addToM(_ sign: Double) {
        guard let val = currentValue() else { return }
        let cur = variables["M"] ?? .zero
        variables["M"] = sign >= 0 ? (cur + val) : (cur - val)
    }

    // MARK: - fx-880BTG & TI-84 Advanced Mode Solvers

    public func computeDistribution() {
        do {
            let p1 = try engine.evaluateReal(distP1.isEmpty ? "0" : distP1)
            let p2 = try engine.evaluateReal(distP2.isEmpty ? "1" : distP2)
            let p3 = try engine.evaluateReal(distP3.isEmpty ? "0" : distP3)
            let p4 = try engine.evaluateReal(distP4.isEmpty ? "1" : distP4)
            let val: Double
            switch distType {
            case .normalPD:
                val = try DistributionEngine.normalPD(x: p1, mean: p3, sd: p4)
            case .normalCD:
                val = try DistributionEngine.normalCD(lower: p1, upper: p2, mean: p3, sd: p4)
            case .invNorm:
                val = try DistributionEngine.invNormal(area: p1, mean: p3, sd: p4)
            case .binomialPD:
                val = try DistributionEngine.binomialPD(k: MathEngine.integer(p1), n: MathEngine.integer(p2), p: p3)
            case .binomialCD:
                val = try DistributionEngine.binomialCD(k: MathEngine.integer(p1), n: MathEngine.integer(p2), p: p3)
            case .poissonPD:
                val = try DistributionEngine.poissonPD(k: MathEngine.integer(p1), lambda: p2)
            case .poissonCD:
                val = try DistributionEngine.poissonCD(k: MathEngine.integer(p1), lambda: p2)
            }
            distResult = NumberFormatterHelper.formatDecimal(val, maxDigits: 8)
            variables["Ans"] = ComplexNumber(val, 0)
        } catch let err as CalcError {
            distResult = err.shortTitle
        } catch {
            distResult = "Math ERROR"
        }
    }

    public func computeRatio() {
        do {
            let a = try engine.evaluateReal(ratioA.isEmpty ? "1" : ratioA)
            let b = try engine.evaluateReal(ratioB.isEmpty ? "1" : ratioB)
            let cd = try engine.evaluateReal(ratioCD.isEmpty ? "1" : ratioCD)
            let x = ratioSolveRight
                ? (try RatioSolver.solveRight(a: a, b: b, c: cd))
                : (try RatioSolver.solveLeft(a: a, b: b, d: cd))
            ratioResult = "X = \(NumberFormatterHelper.format(x, mode: displayFormat))"
            variables["Ans"] = ComplexNumber(x, 0)
        } catch let err as CalcError {
            ratioResult = err.shortTitle
        } catch {
            ratioResult = "Math ERROR"
        }
    }

    public func runMathBox() {
        let trials = (try? MathEngine.integer(engine.evaluateReal(mathBoxTrials))) ?? 100
        if mathBoxIsDice {
            mathBoxSummary = MathBoxSimulator.rollDice(numDice: mathBoxCount, trials: trials)
        } else {
            mathBoxSummary = MathBoxSimulator.tossCoins(numCoins: mathBoxCount, trials: trials)
        }
    }

    public func recalcSheet() {
        sheetEvaluated = SpreadsheetEngine.evaluate(grid: sheetGrid, engine: engine)
    }

    public func computeTVM() {
        do {
            let n = try engine.evaluateReal(tvmN.isEmpty ? "0" : tvmN)
            let i = try engine.evaluateReal(tvmI.isEmpty ? "0" : tvmI)
            let pv = try engine.evaluateReal(tvmPV.isEmpty ? "0" : tvmPV)
            let pmt = try engine.evaluateReal(tvmPMT.isEmpty ? "0" : tvmPMT)
            let fv = try engine.evaluateReal(tvmFV.isEmpty ? "0" : tvmFV)
            let py = try engine.evaluateReal(tvmPY.isEmpty ? "12" : tvmPY)
            let ans = try TVMSolver.solve(target: tvmTarget, n: n, annualRatePercent: i, pv: pv, pmt: pmt, fv: fv, paymentsPerYear: py)
            tvmResult = "\(tvmTarget.rawValue.prefix { $0 != " " }) = \(NumberFormatterHelper.formatDecimal(ans, maxDigits: 8))"
            variables["Ans"] = ComplexNumber(ans, 0)
        } catch let err as CalcError {
            tvmResult = err.shortTitle
        } catch {
            tvmResult = "Math ERROR"
        }
    }
}
