/// The in-app guide. `id` is the mode whose screen the topic explains.
/// Every example is pressed for real in CasioStateVerify, so `out` cannot drift from the calculator.
public struct GuideText: Sendable {
    public let en: String
    public let vi: String
    public func text(_ lang: Lang) -> String { lang == .vi ? vi : en }
}

public struct GuideExample: Sendable {
    public let keys: String
    public let out: String
    public let about: GuideText
    init(_ keys: String, _ out: String, en: String, vi: String) { self.keys = keys; self.out = out; about = GuideText(en: en, vi: vi) }
}

public struct GuideTopic: Sendable {
    public let id: String
    public let title: GuideText
    public let examples: [GuideExample]
    public let notes: [GuideText]
    init(_ id: String, en: String, vi: String, examples: [GuideExample] = [], notes: [GuideText] = []) {
        self.id = id; title = GuideText(en: en, vi: vi); self.examples = examples; self.notes = notes
    }
}

public enum Guide {
    /// Captions of the keys used in examples (digits show as themselves).
    public static let captions: [String: String] = [
        "shift": "SHIFT",
        "alpha": "ALPHA",
        "eq": "=",
        "add": "+",
        "sub": "−",
        "mul": "×",
        "div": "÷",
        "dot": ".",
        "lp": "(",
        "rp": ")",
        "neg": "(−)",
        "frac": "□/□",
        "sqrt": "√□",
        "sq": "x²",
        "pow": "x□",
        "varx": "x",
        "sin": "sin",
        "log": "log",
        "logb": "log□",
        "intg": "∫□",
        "hyp": "hyp",
        "drg": "D/R/G",
        "sd": "S⇔D",
        "sto": "STO",
        "mplus": "M+",
        "calc": "CALC",
        "exp10": "×10ˣ",
        "right": "►",
        "left": "◄",
        "up": "▲",
        "del": "DEL",
        "ac": "AC"
    ]

    public static let topics: [GuideTopic] = [
        .init("HOME", en: "Start here", vi: "Bắt đầu", notes: [
            .init(en: "The small labels above a key are its other functions. Left label, or the only one: press SHIFT, then the key. Right label: press ALPHA, then the key.", vi: "Chữ nhỏ phía trên phím là chức năng khác của phím đó. Chữ bên trái, hoặc chữ duy nhất: bấm SHIFT rồi bấm phím. Chữ bên phải: bấm ALPHA rồi bấm phím."),
            .init(en: "MODE lists every screen. AC clears and returns to calculating. DEL removes one item.", vi: "MODE mở danh sách mọi màn hình. AC xóa hết và quay về tính toán. DEL xóa từng mục."),
            .init(en: "D at the top of the screen is degrees. Tap it to change to R (radians) or G (gradians). MATH next to it changes how results are shown.", vi: "Chữ D ở đầu màn hình là đang tính bằng độ. Chạm vào để đổi sang R (radian) hoặc G (grad). Ô MATH bên cạnh đổi cách hiện kết quả."),
            .init(en: "In screens with white boxes (EQN, MATRIX…): tap a box, type with your device keyboard, then press the black button. The numbers already there are samples.", vi: "Màn hình có ô trắng (GIẢI PT, MA TRẬN…): chạm vào ô, gõ bằng bàn phím của máy bạn, rồi bấm nút đen. Số có sẵn trong ô chỉ là ví dụ."),
            .init(en: "In those boxes write x^2 for x², sqrt(x) for √x and 1/2 for a fraction.", vi: "Trong các ô đó, gõ x^2 cho x², sqrt(x) cho √x và 1/2 cho phân số.")
        ]),
        .init("COMP", en: "Calculating", vi: "Tính toán", examples: [
            .init("1 frac 2 right add 1 frac 3 eq", "5/6", en: "Fractions; ► leaves the fraction", vi: "Phân số; bấm ► để ra khỏi phân số"),
            .init("1 frac 4 eq sd", "0.25", en: "S⇔D: fraction ↔ decimal", vi: "S⇔D: đổi phân số ↔ số thập phân"),
            .init("sqrt 8 eq", "2√2", en: "Square root", vi: "Căn bậc hai"),
            .init("2 pow 1 0 eq", "1024", en: "Power", vi: "Lũy thừa"),
            .init("shift sin 0 dot 5 rp eq", "30", en: "Find the angle from its sine", vi: "Tìm góc khi biết sin"),
            .init("log 2 shift rp 8 rp eq", "3", en: "log₂8: the base goes first, SHIFT ) types the comma", vi: "log₂8: cơ số gõ trước, SHIFT ) là dấu phẩy"),
            .init("5 alpha varx eq", "120", en: "Factorial 5!", vi: "Giai thừa 5!"),
            .init("5 shift div 2 eq", "10", en: "5C2; SHIFT × gives nPr", vi: "Tổ hợp 5C2; SHIFT × là chỉnh hợp nPr"),
            .init("intg varx sq shift rp 0 shift rp 3 rp eq", "9", en: "Integral of x² from 0 to 3", vi: "Tích phân của x² từ 0 đến 3"),
            .init("shift intg varx sq shift rp 3 rp eq", "6", en: "Derivative of x² at x = 3", vi: "Đạo hàm của x² tại x = 3"),
            .init("shift logb varx shift rp 1 shift rp 1 0 rp eq", "55", en: "Sum of x from 1 to 10", vi: "Tổng của x từ 1 đến 10"),
            .init("6 0 FACT", "2² × 3 × 5", en: "Prime factors (button on the screen)", vi: "Phân tích ra thừa số nguyên tố (nút trên màn hình)"),
            .init("1 7 div 5 ÷R", "Q=3, R=2", en: "Division with remainder", vi: "Chia lấy thương và số dư"),
            .init("1 div 3 0.(x)", "0.(3)", en: "Repeating decimal", vi: "Số thập phân tuần hoàn")
        ], notes: [
            .init(en: "▲ brings back the previous calculation to edit.", vi: "▲ gọi lại phép tính trước để sửa.")
        ]),
        .init("VARS", en: "Saving numbers (STO, M+)", vi: "Lưu số (STO, M+)", examples: [
            .init("5 sto neg", "5 → A", en: "Save 5 to A (A is on the (−) key)", vi: "Lưu 5 vào A (A nằm ở phím (−))"),
            .init("5 sto neg ac alpha neg mul 2 eq", "10", en: "Use A in a calculation", vi: "Dùng A trong phép tính"),
            .init("5 mplus ac 3 mplus ac alpha mplus eq", "8", en: "M+ adds to M, SHIFT M+ subtracts", vi: "M+ cộng dồn vào M, SHIFT M+ là trừ")
        ], notes: [
            .init(en: "STO twice lists every saved number. AC does not erase them.", vi: "Bấm STO hai lần để xem mọi số đã lưu. AC không xóa các số này.")
        ]),
        .init("SOLVE", en: "SOLVE and CALC", vi: "Tìm x (SOLVE) và thay số (CALC)", examples: [
            .init("2 varx add 1 alpha calc 7 shift calc eq", "X = 3", en: "Solve 2x + 1 = 7 (ALPHA CALC types =)", vi: "Giải 2x + 1 = 7 (ALPHA CALC là dấu =)"),
            .init("varx sq add 1 calc 3 eq", "Result = 10", en: "Value of x² + 1 at x = 3", vi: "Giá trị của x² + 1 tại x = 3")
        ], notes: [
            .init(en: "SOLVE finds one root near “Init X”. Change that number to look for another root.", vi: "SOLVE tìm một nghiệm gần số ở ô “X đầu”. Đổi số đó để tìm nghiệm khác.")
        ]),
        .init("CONST", en: "Constants", vi: "Hằng số", examples: [
            .init("2 mul shift 7 1 3 eq sd", "599584916", en: "2 × c₀: SHIFT 7, group 1, item 3", vi: "2 × c₀: SHIFT 7, nhóm 1, mục 3")
        ], notes: [
            .init(en: "You can also tap a row. ◀ returns to the groups.", vi: "Chạm vào dòng cũng được. ◀ để quay lại các nhóm.")
        ]),
        .init("CONV", en: "Unit conversion", vi: "Đổi đơn vị", examples: [
            .init("5 shift 8 1 2 eq", "1.968503937", en: "5 cm to inches: type the number first, then pick the command", vi: "5 cm ra inch: gõ số trước, rồi chọn lệnh"),
            .init("neg 4 0 shift 8 9 1 eq", "-40", en: "−40 °F to °C", vi: "−40 °F ra °C")
        ], notes: [
            .init(en: "For other units (mm, ha, K…) open a group and use the converter under the commands.", vi: "Đơn vị khác (mm, ha, K…): mở nhóm rồi dùng ô đổi nằm dưới các lệnh.")
        ]),
        .init("ELEM", en: "Chemical elements", vi: "Nguyên tố hóa học", notes: [
            .init(en: "Search by number, symbol or name: 79, Au, gold. Tap a row to put its atomic mass in the calculation.", vi: "Tìm theo số Z, ký hiệu hoặc tên: 79, Au, vàng. Chạm một dòng để đưa nguyên tử khối vào phép tính."),
            .init(en: "A mass in [ ] is the mass number of a radioactive element.", vi: "Số trong [ ] là số khối của nguyên tố phóng xạ.")
        ]),
        .init("EQN", en: "Equations", vi: "Phương trình, hệ phương trình", notes: [
            .init(en: "POLY2–4: equations of degree 2 to 4. Enter coefficients from the highest power; x² − 5x + 6 = 0 is 1, −5, 6. Press Solve.", vi: "PT bậc 2–4: nhập hệ số từ bậc cao nhất; x² − 5x + 6 = 0 là 1, −5, 6. Bấm Giải."),
            .init(en: "SIMUL2–4: systems with 2 to 4 unknowns, one equation per row, the right-hand side after =.", vi: "Hệ 2–4 ẩn: mỗi hàng một phương trình, vế phải nằm sau dấu =."),
            .init(en: "STO A..D saves the roots to A, B, C, D.", vi: "Lưu A..D cất các nghiệm vào A, B, C, D.")
        ]),
        .init("INEQ", en: "Inequalities", vi: "Bất phương trình", notes: [
            .init(en: "Choose the degree and the sign, enter coefficients from the highest power, press Solve.", vi: "Chọn bậc và dấu, nhập hệ số từ bậc cao nhất, bấm Giải.")
        ]),
        .init("GRAPH", en: "Graphs", vi: "Đồ thị", notes: [
            .init(en: "Y= opens the function list: type a function, tick its box, press Plot. Angles are in radians.", vi: "Y= mở danh sách hàm số: gõ hàm, đánh dấu ô bên trái, bấm Vẽ. Góc tính bằng radian."),
            .init(en: "On the graph: drag to move, pinch or scroll to zoom. TRACE reads points (◄ ►), ZOOM resets the view.", vi: "Trên đồ thị: kéo để di chuyển, chụm hai ngón hoặc cuộn để phóng to. TRACE đọc tọa độ (◄ ►), ZOOM đưa khung nhìn về mặc định.")
        ]),
        .init("TABLE", en: "Table of values", vi: "Bảng giá trị", notes: [
            .init(en: "Enter f(x), Start, End and Step, then press Run.", vi: "Nhập f(x), Đầu, Cuối và Bước, rồi bấm Lập bảng.")
        ]),
        .init("LIMIT", en: "Limits", vi: "Giới hạn", notes: [
            .init(en: "Choose the direction (x→a, one side, or infinity), enter a and f(x), press Calc.", vi: "Chọn hướng (x→a, một bên, hoặc vô cực), nhập a và f(x), bấm Tính.")
        ]),
        .init("MATRIX", en: "Matrices", vi: "Ma trận", notes: [
            .init(en: "Choose the size and the operation, fill in A (and B), press Calc.", vi: "Chọn cỡ và phép tính, điền A (và B), bấm Tính.")
        ]),
        .init("VECTOR", en: "Vectors", vi: "Vectơ", notes: [
            .init(en: "A·B is the dot product, A×B the cross product, ∠(A,B) the angle between them.", vi: "A·B là tích vô hướng, A×B là tích có hướng, ∠(A,B) là góc giữa hai vectơ.")
        ]),
        .init("CMPLX", en: "Complex numbers", vi: "Số phức", examples: [
            .init("shift 2 lp 3 add 4 shift hyp rp mul 2 eq", "6 + 8i", en: "SHIFT 2 opens it, SHIFT hyp types i", vi: "SHIFT 2 để vào, SHIFT hyp là i"),
            .init("shift 2 shift neg 3 add 4 shift hyp rp eq", "5", en: "Modulus of 3 + 4i", vi: "Môđun của 3 + 4i")
        ]),
        .init("STAT", en: "Statistics", vi: "Thống kê", notes: [
            .init(en: "Separate the data with commas. 1-Var gives the mean and deviations; A+BX Reg fits a line and gives r.", vi: "Các số cách nhau bằng dấu phẩy. 1 biến: trung bình, độ lệch chuẩn. Hồi quy A+BX: đường thẳng hồi quy và hệ số r.")
        ]),
        .init("DIST", en: "Distributions", vi: "Phân phối xác suất", notes: [
            .init(en: "Normal CD: probability between Lo and Hi. InvNorm: the x that has this area on its left.", vi: "Chuẩn tích lũy: xác suất giữa cận dưới và cận trên. Chuẩn ngược: tìm x khi biết diện tích bên trái."),
            .init(en: "Binom and Poisson: PD is exactly k, CD is at most k.", vi: "Nhị thức và Poisson: bản thường là đúng k lần, bản tích lũy là nhiều nhất k lần.")
        ]),
        .init("BASE-N", en: "Number bases", vi: "Hệ đếm", notes: [
            .init(en: "Choose the base you are typing in; the number appears in all four bases.", vi: "Chọn hệ của số bạn nhập; số đó hiện ra ở cả bốn hệ."),
            .init(en: "AC clears the number. ON goes back to calculating.", vi: "AC xóa số đang nhập. ON quay về tính toán.")
        ]),
        .init("VERIF", en: "True or false", vi: "Kiểm tra đúng/sai", notes: [
            .init(en: "Enter both sides, choose the sign, press =.", vi: "Nhập hai vế, chọn dấu, bấm =.")
        ]),
        .init("RATIO", en: "Ratios", vi: "Tỉ lệ thức", notes: [
            .init(en: "Choose where X is, enter the three known numbers, press Solve.", vi: "Chọn vị trí của X, nhập ba số đã biết, bấm Giải.")
        ]),
        .init("MATHBOX", en: "Dice and coins", vi: "Xúc xắc, đồng xu", notes: [
            .init(en: "Choose dice or coins, how many, and the number of throws, then press Roll.", vi: "Chọn xúc xắc hoặc đồng xu, số lượng, số lần tung, rồi bấm Tung.")
        ]),
        .init("SHEET", en: "Spreadsheet", vi: "Bảng tính", notes: [
            .init(en: "Columns are A, B, C. Start a formula with =, such as =A1+B1 or =SUM(A1:A3). Press Eval.", vi: "Các cột là A, B, C. Công thức bắt đầu bằng =, ví dụ =A1+B1 hoặc =SUM(A1:A3). Bấm Tính.")
        ]),
        .init("TVM", en: "Loans and savings", vi: "Vay và tiết kiệm", notes: [
            .init(en: "N: number of payments, I%: yearly rate, P/Y: payments per year, PV: amount now, PMT: each payment, FV: amount at the end.", vi: "N: số kỳ, I%: lãi suất năm, P/Y: số kỳ mỗi năm, PV: số tiền hiện tại, PMT: tiền mỗi kỳ, FV: số tiền cuối kỳ."),
            .init(en: "Choose what to find. Money you receive is positive, money you pay is negative.", vi: "Chọn đại lượng cần tìm. Tiền nhận vào là số dương, tiền trả ra là số âm.")
        ])
    ]
}
