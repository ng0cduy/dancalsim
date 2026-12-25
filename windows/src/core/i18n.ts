// UI text is written in English in the code; this maps it to Vietnamese.
// Keypad labels (SHIFT, STO, sin, ...) stay as printed on real calculators in both languages.
export type Lang = "en" | "vi";

export const VI: Record<string, string> = {
  // Modes
  "COMP": "TÍNH TOÁN", "GRAPH": "ĐỒ THỊ", "EQN": "GIẢI PT", "INEQ": "BẤT PT", "VECTOR": "VECTƠ", "MATRIX": "MA TRẬN",
  "STAT": "THỐNG KÊ", "DIST": "PHÂN PHỐI", "CMPLX": "SỐ PHỨC", "TABLE": "BẢNG GIÁ TRỊ", "BASE-N": "HỆ ĐẾM",
  "LIM": "GIỚI HẠN", "LIMIT": "GIỚI HẠN", "VERIF": "ĐÚNG/SAI", "RATIO": "TỈ LỆ", "M.BOX": "HỘP TOÁN", "MATHBOX": "HỘP TOÁN",
  "SHEET": "BẢNG TÍNH", "TVM": "TÀI CHÍNH", "ELEMENTS": "NGUYÊN TỐ", "ELEM": "NGUYÊN TỐ", "CONST": "HẰNG SỐ",
  "CONVERT": "ĐỔI ĐƠN VỊ", "CONV": "ĐỔI ĐƠN VỊ", "VARS": "BIẾN NHỚ", "HOME": "MENU",
  // Header & theme
  "WINDOWS NATIVE · TI-84 GRAPH": "BẢN WINDOWS · ĐỒ THỊ TI-84",
  "Cycle Theme": "Đổi giao diện", "Always on Top": "Luôn nổi trên cùng", "Copy Result": "Sao chép kết quả",
  "Theme:": "Giao diện:", "Flexio White": "Trắng Flexio", "T1 Red & White": "Đỏ trắng T1", "White & Blue": "Trắng xanh",
  "Dark Charcoal": "Đen than", "Custom...": "Tùy chỉnh...", "Body": "Thân máy", "Keys": "Phím",
  "Decimal": "Thập phân",
  // Buttons & fields
  "Close": "Đóng", "Solve": "Giải", "Calc": "Tính", "Run": "Lập bảng", "Eval": "Tính", "Roll": "Tung", "Plot": "Vẽ", "Insert": "Chèn",
  "STO A..D": "Lưu A..D", "STO": "Lưu", "RCL": "Gọi",
  "SHIFT SOLVE": "GIẢI TÌM X", "CALC X": "TÍNH TẠI X", "SOLVE (=)": "GIẢI (=)", "CALC (=)": "TÍNH (=)",
  "Eq:": "PT:", "Expr:": "BT:", "Init X:": "X đầu:", "Solve:": "Tìm:", "Start": "Đầu", "End": "Cuối", "Step": "Bước",
  "Func (Y=)": "Hàm số (Y=)", "Param (X(t),Y(t))": "Tham số (X(t),Y(t))", "Polar (r(θ))": "Tọa độ cực (r(θ))",
  "Func": "Hàm số", "Param": "Tham số", "Polar": "Tọa độ cực",
  "Tangent": "Tiếp tuyến", "Shade ∫": "Tô ∫", "G-T Split": "Kèm bảng", "Drag: Pan · Wheel: Zoom": "Kéo: di chuyển · Cuộn: thu phóng",
  "TRACE": "DÒ", "undef": "không xác định",
  "SIMUL2": "Hệ 2 ẩn", "SIMUL3": "Hệ 3 ẩn", "SIMUL4": "Hệ 4 ẩn", "POLY2": "PT bậc 2", "POLY3": "PT bậc 3", "POLY4": "PT bậc 4",
  "Deg 2": "Bậc 2", "Deg 3": "Bậc 3", "1-Var": "1 biến", "A+BX Reg": "Hồi quy A+BX",
  "Normal PD": "Mật độ chuẩn", "Normal CD": "Chuẩn tích lũy", "InvNorm": "Chuẩn ngược", "Binom PD": "Nhị thức", "Binom CD": "Nhị thức tích lũy",
  "Poisson PD": "Poisson", "Poisson CD": "Poisson tích lũy", "x/Lo/k/Area": "x / cận dưới / k / diện tích", "Hi/n/λ": "cận trên / n / λ",
  "Dice": "Xúc xắc", "Coin": "Đồng xu", "SHEET (=A1+B1, =SUM, =MEAN)": "BẢNG TÍNH (=A1+B1, =SUM, =MEAN)",
  "Z, symbol or name (79, Au, gold)": "Số Z, ký hiệu hoặc tên (79, Au, vàng)", "Not found": "Không tìm thấy", "Swap direction": "Đổi chiều", "Back": "Quay lại", "Guide": "Hướng dẫn",
  // Results
  "Result": "Kết quả", "Min": "Cực tiểu", "Max": "Cực đại", "Sum": "Tổng", "Heads": "Số mặt ngửa",
  "DNE": "Không tồn tại", "Does Not Exist": "Không tồn tại", "TRUE": "ĐÚNG", "FALSE": "SAI", "No Solution": "Vô nghiệm", "Infinite Solutions": "Vô số nghiệm",
  "All Real Numbers": "Mọi số thực", "Can't Solve": "Không giải được",
  // Errors, with their optional ": detail"
  "Math ERROR": "Lỗi phép tính", "Syntax ERROR": "Lỗi cú pháp",
  "Division by zero": "chia cho 0", "Factorial domain": "giai thừa ngoài miền", "nPr domain": "nPr ngoài miền", "nCr domain": "nCr ngoài miền",
  "0^neg": "0 mũ âm", "requires real args": "cần số thực", "Non-real": "không phải số thực", "missing ')'": "thiếu dấu ')'"
};

const LEADING = /^(Result|Min|Max|Sum|Heads|DNE)(?= )/;

export function translate(lang: Lang, s: string): string {
  if (lang === "en") return s;
  if (VI[s]) return VI[s];
  if (LEADING.test(s)) return s.replace(LEADING, w => VI[w]);
  const err = /^(Math ERROR|Syntax ERROR): (.*)$/.exec(s);
  return err ? `${VI[err[1]]}: ${VI[err[2]] ?? err[2]}` : s;
}
