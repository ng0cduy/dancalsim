import Foundation
import CasioMathCore

// Presses real keys, as windows/tests/keys.test.ts does for the web version.
// Keys: CalcKey raw values, "FACT", "÷R", "0.(x)" for the buttons on the screen, "store:A" for the memory screen.
@MainActor
func press(_ keys: String, on state: CalculatorState = CalculatorState()) -> CalculatorState {
    for k in keys.split(separator: " ").map(String.init) {
        switch k {
        case "FACT": state.applyPrimeFactorize()
        case "÷R": state.applyQuotientRemainder()
        case "0.(x)": state.showRecurringDecimal()
        case _ where k.hasPrefix("store:"): state.storeCurrentValue(to: String(k.dropFirst(6)))
        default:
            guard let key = CalcKey(rawValue: k) else { fatalError("no key \(k)") }
            state.press(key)
        }
    }
    return state
}

extension CalculatorState {
    var shown: String { editor.root.map { $0.kind == .token ? $0.text : "[\($0.kind)]" }.joined() }
    var answer: String { errorMessage ?? (formattedResult.isEmpty ? "0" : formattedResult) }
    var prompt: String {
        if let solveError { return solveError }
        return solvePromptActive ? "X = \(solveResultX)" : calcPromptActive ? "Result = \(solveResultX)" : ""
    }
}

var passed = 0
var failed = 0
@MainActor func eq<T: Equatable>(_ name: String, _ got: T, _ want: T) {
    if got == want { passed += 1; print("  [PASS] \(name)") } else { failed += 1; print("  [FAIL] \(name)  (got \(got), want \(want))") }
}
/// Recall: STO and ALPHA share the variable keys (neg = A, drg = B, mplus = M, lp = x, rp = y).
@MainActor func recall(_ keys: String, _ v: String) -> String { press("\(keys) ac alpha \(v) eq").answer }

@MainActor func run() {
    print("Key sequence tests...")
    // AC and ON leave every screen and clear everything pending
    for (name, keys) in [
        ("STO STO", "5 eq sto sto"), ("SHIFT STO", "5 eq shift sto"), ("CONST", "shift 7"), ("CONV", "shift 8 1"),
        ("MATRIX", "shift 4"), ("STO armed", "5 eq sto"), ("hyp", "hyp"), ("SHIFT", "shift"), ("ALPHA", "alpha"), ("INS", "shift del"),
        ("SOLVE", "varx sq sub 4 shift calc eq"), ("CALC", "varx calc"), ("error", "5 div 0 eq"), ("MODE", "mode"), ("SETUP", "shift mode")
    ] {
        for key in ["ac", "on"] {
            let s = press("\(keys) \(key)")
            eq("\(name) → \(key)", [s.mode.rawValue, s.shown, s.answer, s.prompt, "\(s.history.filter { !$0.cleared }.count)",
                                    "\([s.isShift, s.isAlpha, s.isSto, s.isHyp, s.isIns].contains(true))"], ["COMP", "", "0", "", "0", "false"])
            eq("\(name) → \(key) → sin", press("sin", on: s).shown, "sin(")
        }
    }
    let base = press("shift 3 ac 7 sto ac")
    eq("AC in BASE-N clears the number and STO", [base.mode.rawValue, base.baseInput, "\(base.isSto)"], ["BASE-N", "0", "false"])
    eq("AC keeps variables", recall("5 eq sto neg", "neg"), "5")
    eq("AC keeps Ans", press("5 eq ac ans eq").answer, "5")
    eq("▲ after AC recalls the last expression", press("1 add 2 eq ac up").shown, "1+2")
    eq("S⇔D after AC does not bring back the old result", press("5 eq ac sd").answer, "0")
    eq("+ after AC does not type Ans", press("5 eq ac add").shown, "+")
    eq("+ after = types Ans", press("5 eq add").shown, "Ans+")
    eq("AC from the variable screen returns to CMPLX", press("shift 2 1 eq shift sto ac").mode, .complex)
    eq("history reappears for new results only", press("1 eq ac 2 eq").history.filter { !$0.cleared }.count, 1)

    // STO, M+ and FACT use what is on screen, not an older result
    for (keys, v, want) in [
        ("5 eq ac 7 sto drg", "drg", "7"), ("5 eq 7 sto drg", "drg", "7"), ("4 eq sto neg 3 sto neg", "neg", "3"),
        ("5 eq ac 7 mplus", "mplus", "7"), ("5 mplus 2 shift mplus", "mplus", "3"), ("5 eq sto neg", "neg", "5"),
        ("5 eq del 8 sto neg", "neg", "8"), ("5 eq left sto neg", "neg", "5"), ("5 eq ac sto neg", "neg", "5"),
        ("8 eq sto neg 1 div 0 eq sto neg", "neg", "8"), ("8 eq sto neg 1 div 0 sto neg", "neg", "8"), ("5 eq 7 shift sto store:A", "neg", "7")
    ] { eq("\(keys) → \(v)", recall(keys, v), want) }
    eq("12= AC 7 FACT", press("1 2 eq ac 7 FACT").answer, "7")
    eq("FACT of a non-integer", press("2 dot 5 eq FACT").answer, "FACT needs integer")
    eq("typing clears the old result", press("5 eq 7").answer, "0")
    let other = press("5 eq")
    [CalcAppMode.distribution, .ratio, .tvm].forEach(other.openMode)
    eq("opening DIST, RATIO, TVM keeps Ans", press("on ans eq", on: other).answer, "5")
    eq("numbers too large for an integer", press("1 exp10 3 0 right div 7 ÷R").errorMessage != nil, true)

    // CALC and SOLVE accept the keypad
    let calc = press("varx sq calc 1 2")
    eq("CALC keypad entry", calc.solveInitialGuess, "12")
    eq("CALC DEL", press("del", on: calc).solveInitialGuess, "1")
    eq("CALC x=1.5 → x²", press("dot 5 eq", on: calc).prompt, "Result = 9/4")
    eq("CALC fraction key", press("varx calc 1 frac 2 eq").prompt, "Result = 1/2")
    eq("CALC keeps the natural expression", press("1 frac varx calc 2 eq ac up").history.count, 0)
    eq("reopening SOLVE clears the old answer", press("varx sub 2 shift calc eq ac varx shift calc").solveResultX, "")
    eq("SOLVE without a root", press("varx sq add 1 shift calc 0 eq").prompt, "Can't Solve")

    // Keys whose labels did nothing
    eq("Pol(3,4)", press("shift add 3 shift rp 4 rp eq").answer, "r=5, θ=53.13010235")
    eq("Pol stores y", recall("shift add 3 shift rp 4 rp eq", "rp"), "53.13010235")
    eq("Rec(2,30)", press("shift sub 2 shift rp 3 0 rp eq sd").answer, "x=1.732050808, y=1")
    eq("Rnd", press("shift 0").shown, "Rnd(")
    eq("INS then √", press("9 left shift del sqrt right eq").answer, "3")

    // Constants and conversions
    eq("h × c", press("shift 7 1 1 mul shift 7 1 3 eq").answer, "1.986445857×10^-25")
    eq("constant is one symbol", press("2 shift 7 1 3").shown, "2c₀")
    eq("DEL removes the whole constant", press("2 shift 7 1 1 del").shown, "2")
    eq("1 ÷ √(ε₀μ₀)", press("1 frac sqrt shift 7 1 4 shift 7 1 5 eq sd").answer, "299792458")
    eq("picked by letter key (D = μₚ)", press("shift 7 3 sin").shown, "μₚ")
    eq("picked by M and x", press("shift 7 3 mplus shift 7 3 varx").shown, "μμmτ")
    eq("a fraction takes the constant as numerator", press("shift 7 5 1 frac 2 eq sd").answer, "4.903325")
    eq("◀ goes back to the categories", press("shift 7 1 left 5 1").shown, "g")
    eq("no item under that key", press("shift 7 6 9").mode, .constMenu)
    eq("constants return to CMPLX", press("shift 2 shift 7 1 3").mode, .complex)
    eq("5cm▸in", press("5 shift 8 1 2 eq").answer, "1.968503937")
    eq("S⇔D gives the exact fraction", press("5 shift 8 1 2 eq sd sd").answer, "250/127")
    eq("a command after a result uses Ans", press("5 eq shift 8 1 1").shown, "Ansin▸cm")
    let conv = press("shift 8 1")
    eq("converter starts with the first pair", conv.convertedValue, 254)
    conv.convInput = "abc)"
    eq("converter bad input", conv.convertedValue, nil)
    conv.openMode(.elements)
    conv.insertLookup("(196.97)")
    eq("element mass goes into the calculation", [conv.mode.rawValue, conv.shown], ["COMP", "(196.97)"])

    let triple = press("shift 6")
    triple.eqSubMode = .poly3
    triple.polyCoeffs = ["1", "-3", "3", "-1", "0"]
    triple.solveCurrentEquation()
    eq("triple root is grouped", triple.eqResultLines, ["x₁ = x₂ = x₃ = 1"])

    // Guide: every example is pressed and must give the printed result
    func flat(_ s: String) -> String { s.replacingOccurrences(of: " ", with: "") }
    for topic in Guide.topics {
        for ex in topic.examples {
            let s = press(ex.keys)
            eq("guide \(topic.id): \(ex.keys)", flat(s.prompt.isEmpty ? s.answer : s.prompt), flat(ex.out))
        }
    }
    eq("every mode has a topic", CalcAppMode.homeApps.map(\.rawValue).filter { id in !Guide.topics.contains { $0.id == id } }, [])
    eq("a fresh calculator opens Start here", press("").guideTopic, "HOME")
    eq("SOLVE opens its topic", press("varx shift calc").guideTopic, "SOLVE")

    // Languages
    let accents = CharacterSet(charactersIn: "ăâđêôơưàáảãạằắẳẵặầấẩẫậèéẻẽẹềếểễệìíỉĩịòóỏõọồốổỗộờớởỡợùúủũụừứửữựỳýỷỹỵ")
    func vietnamese(_ s: String) -> Bool { s.lowercased().rangeOfCharacter(from: accents) != nil }
    let texts = Guide.topics.flatMap { [$0.title] + $0.notes + $0.examples.map(\.about) }
    eq("guide: English has no Vietnamese", texts.filter { vietnamese($0.en) || $0.en == $0.vi }.map(\.en), [])
    eq("modes are translated", CalcAppMode.allCases.flatMap { [$0.title, $0.rawValue] }.filter { !["MODE", "TVM"].contains($0) && translate($0, to: .vi) == $0 }, [])
    let lists = AngleUnit.allCases.map(\.label) + CalculatorTheme.allCases.map(\.rawValue) + EquationSubMode.allCases.map(\.rawValue)
        + DistributionType.allCases.map(\.rawValue) + TVMTarget.allCases.map(\.rawValue) + GraphPlotMode.allCases.map(\.rawValue)
        + press("").catalogItems.map(\.desc)
    eq("menus are translated", lists.filter { vietnameseWords[$0] == nil }, [])
    eq("result words", ["Min x = 2", "DNE (L=0, R=1)", "Math ERROR", "TRUE"].map { translate($0, to: .vi) }, ["Cực tiểu x = 2", "Không tồn tại (L=0, R=1)", "Lỗi phép tính", "ĐÚNG"])

    // Every state.t("…") in the views has a translation
    let views = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("CasioSim")
    let source = ((try? FileManager.default.contentsOfDirectory(at: views, includingPropertiesForKeys: nil)) ?? [])
        .compactMap { try? String(contentsOf: $0, encoding: .utf8) }.joined()
    let used = source.matches(of: /state\.t\("((?:[^"\\]|\\.)*)"\)/).map { String($0.1) }
    eq("views were read", used.count > 60, true)
    eq("every text in the views is translated", used.filter { vietnameseWords[$0] == nil }, [])

    print("\nKeys: \(passed) passed, \(failed) failed.")
    if failed > 0 { exit(1) }
}

run()
