# Web đợt 1 Implementation Plan

> Thực hiện trực tiếp trong phiên (superpowers:executing-plans), theo TDD.

**Goal:** `AC` reset đúng, không còn lưu nhầm / tính sai, thêm tra cứu nguyên tố – hằng số – đơn vị cho bản web.
**Architecture:** Toán ở `src/core/*` (thuần, test bằng tsx). Trạng thái phím ở `src/main.ts`, test bằng cách nạp cả app vào jsdom và bấm phím. Dữ liệu tra cứu ở file riêng `src/core/lookup.ts`.
**Tech Stack:** TypeScript, Vite, tsx, jsdom 26 (devDependency mới, chỉ cho test).
**Spec:** `docs/superpowers/specs/2026-12-25-web-reset-and-lookup-design.md`

## Global Constraints
- Chỉ sửa `windows/` (và một đoạn README). Không đụng Swift. Không có dò đáp án A/B/C/D.
- Không thêm runtime dependency. Hằng số lấy từ NIST CODATA 2022, nguyên tử khối từ CIAAW.

## Review Focus
- Chèn hằng số ngay sau chữ số: `2` rồi chèn 1.008 phải là 2×1.008, không phải 21.008.
- Biểu thức lỗi rồi `STO`: không được ghi đè biến.
- Đang ở CMPLX, mở màn hình biến rồi `AC`: quay lại CMPLX.
- Thiếu `)` bên trong căn / phân số: `√(sin(30)` rồi `+1` không được gom +1 vào trong sin hay căn.
- Hai nghiệm gần nhau (1 và 1.001) không bị gộp thành nghiệm bội.

## Task 1: Lõi số (`mathCore.ts`, `mathInput.ts`; test `tests/regress.test.ts`)
- [x] Test: số lớn không ra π; 6.62607015E-34 × 299792458 ≠ 0; 1÷1E-20 = 1E20; sin(180)=0; 0.1+0.2−0.3=0; `1÷2π`; `πx`, `AB`, `xsin(30)`; thiếu `)`; `Rnd(`, `Pol(3,4)` = 5 và ghi x, y; `Rec(`
- [x] Sửa: bỏ `cleanZero` trong constructor `Complex`, làm sạch tương đối ở cộng/trừ/lượng giác; token nhân ngầm `&`; tách định danh dính nhau; `EvalContext.pair?: { name: "Pol" | "Rec"; a: number; b: number }`; `serialize` tự đóng ngoặc trong từng ô; `insertTemplate(ed, kind, wrapRight = false)` cho INS
## Task 2: Bộ giải (`solvers.ts`)
- [x] Test: (x−1)³, (x−1)⁴, (x²−2)², 1 và 1.001 không gộp; bất PT có nghiệm bội; SOLVE loại điểm không xác định và điểm gián đoạn
- [x] Sửa: gộp cụm nghiệm bằng Newton trên đạo hàm bậc m−1; `accept()` trong `numericalSolve`
## Task 3: Phím (`main.ts`; test `tests/keys.test.ts` + jsdom)
- [x] Test: toàn bộ chuỗi phím lỗi trong spec
- [x] Sửa: `resetCalc()`, `currentValue()`, sửa biểu thức thì `lastVal = null`; CALC nhận phím; Rnd/Pol/Rec/INS; y, z
## Task 4: Tra cứu (`src/core/lookup.ts`, `main.ts`, `styles.css`; test `tests/lookup.test.ts`)
- [x] `ELEMENTS`, `searchElements(q)`, `CONSTANT_GROUPS`, `UNIT_GROUPS`, `convertUnit(v, from, to)`
- [x] Màn hình ELEM / CONST / CONV, ô trong MODE
## Cuối cùng
- [x] `npm test`, `npm run build`, bấm thử trên Chrome thật ở cỡ điện thoại và desktop
