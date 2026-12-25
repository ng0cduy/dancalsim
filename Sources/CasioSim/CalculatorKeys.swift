import CasioMathCore

/// Every key of the keypad. Raw values are the names used by the guide's examples (Help.swift).
public enum CalcKey: String {
    case shift, alpha, calc, intg, mode, on, varx, logb
    case frac, sqrt, sq, pow, log, ln
    case neg, drg, hyp, sin, cos, tan
    case sto, eng, lp, rp, sd, mplus
    case d0 = "0", d1 = "1", d2 = "2", d3 = "3", d4 = "4", d5 = "5", d6 = "6", d7 = "7", d8 = "8", d9 = "9"
    case dot, exp10, ans, eq, add, sub, mul, div, del, ac
    case up, down, left, right

    /// The memory printed on the key, reached with ALPHA or STO.
    public var variable: String? {
        switch self {
        case .neg: return "A"
        case .drg: return "B"
        case .hyp: return "C"
        case .sin: return "D"
        case .cos: return "E"
        case .tan: return "F"
        case .lp: return "x"
        case .rp: return "y"
        case .sd: return "z"
        case .mplus: return "M"
        default: return nil
        }
    }
}

extension CalculatorState {
    public func press(_ key: CalcKey) {
        if let v = key.variable {
            if isSto { storeCurrentValue(to: v); return }
            if isAlpha || inMenu { insert(v); return }
        }
        let shifted = isShift
        switch key {
        case .shift:
            isShift.toggle()
            if isShift { isAlpha = false; isSto = false }
        case .alpha:
            isAlpha.toggle()
            if isAlpha { isShift = false; isSto = false }
        case .calc:
            if shifted { openShiftSolve() } else if isAlpha { insert("=") } else { openCalcSubstitute() }
        case .intg: insert(shifted ? "d/dx(" : "∫(")
        case .mode:
            if shifted { openMode(.settings) } else { openMode(mode == .home ? .calculate : .home) }
        case .on:
            allClear()
            openMode(.calculate)
        case .varx: insert(shifted ? "⁻¹" : isAlpha ? "!" : "x")
        case .logb: insert(shifted ? "Σ(" : "log(")

        case .frac:
            if shifted { cycleFormat(); isShift = false } else { insertTemplate(.frac) }
        case .sqrt:
            if shifted { insert("∛(") } else { insertTemplate(.sqrt) }
        case .sq: insert(shifted ? "³" : "²")
        case .pow:
            if shifted { insert("nthRoot(") } else { insertTemplate(.pow) }
        case .log:
            if shifted { insertTemplate(.pow, before: "10") } else { insert("log(") }
        case .ln:
            if shifted { insertTemplate(.pow, before: "e") } else { insert("ln(") }

        case .neg: insert(shifted ? "abs(" : "-")
        case .drg:
            if shifted { insert("∠") } else { cycleAngleUnit() }
        case .hyp:
            if shifted { insert("i") } else { isHyp.toggle() }
        case .sin, .cos, .tan:
            let name = key.rawValue
            insert(isHyp ? "\(shifted ? "a" : "")\(name)h(" : "\(name)\(shifted ? "⁻¹" : "")(")

        case .sto:
            if shifted || isSto {
                openMode(.varsMenu)
            } else {
                isSto = true
                isAlpha = false
            }
        case .eng:
            if shifted {
                insert("e")
            } else if isAlpha {
                insert("i")
            } else {
                displayFormat = displayFormat == .engineering ? .standard : .engineering
                showResult()
            }
        case .lp: insert(shifted ? "%" : "(")
        case .rp: insert(shifted ? "," : ")")
        case .sd:
            if shifted { cycleFormat(); isShift = false } else { toggleSD() }
        case .mplus:
            addToM(shifted ? -1 : 1)
            isShift = false

        case .d0: insert(shifted ? "Rnd(" : "0")
        case .d1, .d2, .d3, .d4, .d5, .d6, .d7, .d8, .d9:
            let screens: [CalcKey: CalcAppMode] = [
                .d1: .stat, .d2: .complex, .d3: .baseN, .d4: .matrix, .d5: .vector,
                .d6: .equation, .d7: .constMenu, .d8: .convMenu, .d9: .varsMenu
            ]
            if shifted, let screen = screens[key] { openMode(screen) } else { insert(key.rawValue) }
        case .dot: insert(shifted ? "Ran#" : ".")
        case .exp10:
            if shifted { insert("π") } else { insertTemplate(.pow, before: "×10") }
        case .ans: insert(shifted ? "PreAns" : "Ans")
        case .eq: pressOKOrEXE()
        case .add: insert(shifted ? "Pol(" : "+")
        case .sub: insert(shifted ? "Rec(" : "−")
        case .mul: insert(shifted ? "P" : "×")
        case .div: insert(shifted ? "C" : "÷")
        case .del:
            if shifted { armInsert() } else { backspace() }
        case .ac: allClear()

        case .up: moveUp()
        case .down: moveDown()
        case .left: moveCursorLeft()
        case .right: moveCursorRight()
        }
    }
}
