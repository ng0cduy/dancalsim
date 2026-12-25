import Foundation

// Natural-display expression editor: a tree of rows with template slots,
// serialized to the linear syntax MathEngine already parses.

public struct MathNode: Equatable, Sendable {
    public enum Kind: Sendable { case token, frac, sqrt, pow }
    public var kind: Kind
    public var text: String
    /// What the engine reads when it differs from the shown symbol (constants).
    public var value: String? = nil
    /// frac: [numerator, denominator]; sqrt: [radicand]; pow: [exponent]; token: [].
    public var slots: [[MathNode]]

    public static func token(_ s: String, value: String? = nil) -> MathNode { MathNode(kind: .token, text: s, value: value, slots: []) }
    public static func frac(_ num: [MathNode], _ den: [MathNode]) -> MathNode { MathNode(kind: .frac, text: "", slots: [num, den]) }
    static func template(_ kind: Kind) -> MathNode {
        MathNode(kind: kind, text: "", slots: kind == .frac ? [[], []] : [[]])
    }
}

public struct MathEditor: Equatable, Sendable {
    public struct Step: Equatable, Sendable {
        public var node: Int
        public var slot: Int
        public init(node: Int, slot: Int) { self.node = node; self.slot = slot }
    }

    public private(set) var root: [MathNode]
    public private(set) var path: [Step] = []
    public private(set) var index: Int

    public init(_ root: [MathNode] = []) {
        self.root = root
        self.index = root.count
    }

    /// Linear text (from a history entry, solver prompt or paste) becomes one token per character.
    public init(text: String) {
        self.init(text.map { MathNode.token(String($0)) })
    }

    public var isEmpty: Bool { root.isEmpty }
    public var text: String { MathEditor.serialize(root) }

    // MARK: Row access

    public static func row(_ root: [MathNode], _ path: ArraySlice<Step>) -> [MathNode] {
        guard let s = path.first else { return root }
        return row(root[s.node].slots[s.slot], path.dropFirst())
    }

    private static func mutate<R>(_ row: inout [MathNode], _ path: ArraySlice<Step>, _ f: (inout [MathNode]) -> R) -> R {
        guard let s = path.first else { return f(&row) }
        return mutate(&row[s.node].slots[s.slot], path.dropFirst(), f)
    }

    private var current: [MathNode] { MathEditor.row(root, path[...]) }
    private mutating func editCurrent<R>(_ f: (inout [MathNode]) -> R) -> R {
        let p = path
        return MathEditor.mutate(&root, p[...], f)
    }

    private mutating func enter(_ at: Int, slot: Int, atEnd: Bool) {
        let node = current[at]
        path.append(Step(node: at, slot: slot))
        index = atEnd ? node.slots[slot].count : 0
    }

    // MARK: Editing

    public mutating func insertToken(_ s: String, value: String? = nil) {
        let i = index
        editCurrent { $0.insert(.token(s, value: value), at: i) }
        index += 1
    }

    private static let pullable: Set<String> = [
        "0", "1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "π", "e", "x", "y", "z",
        "Ans", "PreAns", "A", "B", "C", "D", "E", "F", "M"
    ]

    /// How many nodes right of position i form one value: a number, a parenthesised call, or a single node.
    private static func valueLength(_ row: [MathNode], from i: Int) -> Int {
        let digits: Set<String> = ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "."]
        var j = i
        while j < row.count, digits.contains(row[j].text) { j += 1 }
        if j > i { return j - i }
        var depth = 0
        while j < row.count {
            if row[j].text.hasSuffix("(") { depth += 1 } else if row[j].text == ")" { depth -= 1 }
            j += 1
            if depth <= 0 { break }
        }
        return j - i
    }

    /// Inserts an empty template. A fraction pulls the number typed just before it into its numerator.
    /// `wrapRight` is Casio's INS: the template takes the value to the right of the cursor instead.
    public mutating func insertTemplate(_ kind: MathNode.Kind, wrapRight: Bool = false) {
        var node = MathNode.template(kind)
        let row = current
        var start = index
        var end = index
        if wrapRight {
            end += MathEditor.valueLength(row, from: start)
        } else if kind == .frac {
            while start > 0, row[start - 1].kind == .token,
                  row[start - 1].value != nil || MathEditor.pullable.contains(row[start - 1].text) { start -= 1 }
        }
        node.slots[0] = Array(row[start..<end])
        let pulled = end - start
        editCurrent { row in
            row.removeSubrange(start..<end)
            row.insert(node, at: start)
        }
        index = start
        enter(start, slot: kind == .frac && pulled > 0 ? 1 : 0, atEnd: false)
    }

    public mutating func moveLeft() {
        let row = current
        if index > 0 {
            let prev = row[index - 1]
            if prev.kind == .token { index -= 1 } else { enter(index - 1, slot: prev.slots.count - 1, atEnd: true) }
            return
        }
        guard let st = path.popLast() else { return }
        if st.slot > 0 {
            path.append(Step(node: st.node, slot: st.slot - 1))
            index = current.count
        } else {
            index = st.node
        }
    }

    public mutating func moveRight() {
        let row = current
        if index < row.count {
            if row[index].kind == .token { index += 1 } else { enter(index, slot: 0, atEnd: false) }
            return
        }
        guard let st = path.popLast() else { return }
        let slotCount = current[st.node].slots.count
        if st.slot < slotCount - 1 {
            path.append(Step(node: st.node, slot: st.slot + 1))
            index = 0
        } else {
            index = st.node + 1
        }
    }

    /// Moves between numerator and denominator of the innermost fraction. Returns false when there is none.
    @discardableResult
    public mutating func moveVertical(up: Bool) -> Bool {
        let from = up ? 1 : 0
        for d in stride(from: path.count - 1, through: 0, by: -1) {
            let parent = MathEditor.row(root, path[..<d])
            guard parent[path[d].node].kind == .frac, path[d].slot == from else { continue }
            path = Array(path[..<d]) + [Step(node: path[d].node, slot: 1 - from)]
            index = min(index, current.count)
            return true
        }
        return false
    }

    /// DEL removes the token left of the cursor. At the start of a slot it removes the
    /// enclosing template and keeps its contents in place, as Casio's natural display does.
    public mutating func deleteBack() {
        let row = current
        if index > 0 {
            if row[index - 1].kind == .token {
                let i = index - 1
                editCurrent { $0.remove(at: i) }
                index -= 1
            } else {
                moveLeft()
            }
            return
        }
        guard let st = path.popLast() else { return }
        let node = current[st.node]
        let before = node.slots[..<st.slot].reduce(0) { $0 + $1.count }
        editCurrent { $0.replaceSubrange(st.node...st.node, with: node.slots.flatMap { $0 }) }
        index = st.node + before
    }

    // MARK: Serialization

    public static func serialize(_ row: [MathNode]) -> String {
        // A parenthesis left open inside a slot closes at the end of that slot.
        func slot(_ r: [MathNode]) -> String {
            let s = serialize(r)
            return s + String(repeating: ")", count: max(0, s.filter { $0 == "(" }.count - s.filter { $0 == ")" }.count))
        }
        return row.map { n in
            switch n.kind {
            case .token: return n.value ?? n.text
            case .frac: return "((\(slot(n.slots[0])))/(\(slot(n.slots[1]))))"
            case .sqrt: return "√(\(slot(n.slots[0])))"
            case .pow: return "^(\(slot(n.slots[0])))"
            }
        }.joined()
    }

    /// A formatted result ("3/4", "-√2/2", "1 1/2", "2π/3") as nodes with stacked fractions.
    public static func resultNodes(_ text: String) -> [MathNode] {
        var out: [MathNode] = []
        var plain = ""
        let chars = Array(text)
        let numChars: Set<Character> = ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "√", "π"]
        var i = 0
        while i < chars.count {
            if chars[i] == "/", !plain.isEmpty, i + 1 < chars.count, chars[i + 1].isASCII, chars[i + 1].isNumber {
                var numStart = plain.endIndex
                while numStart > plain.startIndex, numChars.contains(plain[plain.index(before: numStart)]) {
                    numStart = plain.index(before: numStart)
                }
                if numStart < plain.endIndex {
                    var j = i + 1
                    while j < chars.count, chars[j].isASCII, chars[j].isNumber { j += 1 }
                    let num = String(plain[numStart...])
                    plain.removeSubrange(numStart...)
                    if !plain.isEmpty { out.append(.token(plain)); plain = "" }
                    out.append(.frac([.token(num)], [.token(String(chars[(i + 1)..<j]))]))
                    i = j
                    continue
                }
            }
            plain.append(chars[i])
            i += 1
        }
        if !plain.isEmpty { out.append(.token(plain)) }
        return out
    }
}
