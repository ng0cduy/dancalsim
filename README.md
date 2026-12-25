# Dan Cal Sim (`dan-001`) — Native Scientific & Graphing Calculator

**Dan Cal Sim** (model **`dan-001`**) là ứng dụng máy tính khoa học & vẽ đồ thị **native trên macOS, Windows và iOS** (chạy mượt không cần ROM, không cần Wine).

Ứng dụng kết hợp những tính năng mạnh nhất của **3 dòng máy tính kinh điển**:
* **Vinacal 570ES PLUS II:** Bố cục phím trắng–xanh quen tay, `SHIFT + SOLVE`, `CALC`, `Lim` (giới hạn), `INEQ`, `VECTOR`, `MATRIX 4×4`, `EQN` (hệ 4 ẩn, PT bậc 4), `FACT`, `÷R`, `0.(x)`, `VERIFY`, `CONST`, `CONV`, `STO/RCL`.
* **Casio fx-880BTG:** `DIST` (Normal/Binomial/Poisson/InvNorm), `RATIO`, `MATH BOX` (mô phỏng tung xúc xắc & đồng xu), `SPREADSHEET` (bảng tính mini `=SUM`, `=MEAN`).
* **Texas Instruments TI-84 Plus:** Đồ thị tương tác đa hàm (`Func Y=`, `Parametric`, `Polar`), `TRACE`, `ZOOM`, tự tìm nghiệm & giao điểm, vẽ tiếp tuyến (`Tangent`), tô màu tích phân (`Shade ∫`), chia đôi Đồ thị–Bảng (`G-T Split`), `TVM Solver` (tài chính), `rref(A)` & `rank(A)`.

---

## Cài đặt & Sử dụng ngay

1. Mở file ứng dụng đã đóng gói sẵn tại:
   ```text
   dist/CasioSim.app
   ```
2. Bạn có thể **kéo `dist/CasioSim.app` vào thư mục `/Applications`** để mở từ Spotlight / Launchpad bất cứ lúc nào (lần sau chỉ cần double-click là chạy, không cần terminal).
3. Mở hướng dẫn sử dụng chi tiết dạng web tương tác tại:
   ```text
   docs/instruction.html
   ```

---

## 17 Chế độ tính toán (Menu `MODE`)

| # | Chế độ | Tính năng chính |
|---|---|---|
| 1 | **COMP** | Tính khoa học, kết quả chính xác dạng phân số / `π` / `√`, `∫`, `d/dx`, `Σ`, `Π`, `FACT`, `÷R`, `0.(x)`, `SHIFT+SOLVE`, `CALC` |
| 2 | **GRAPH** | Vẽ đồ thị TI-84: Hàm số `Y₁..Y₄`, Tham số `(X(t), Y(t))`, Tọa độ cực `r(θ)`, Pan/Zoom, Trace, Tiếp tuyến, Tô màu tích phân `∫`, G-T Split |
| 3 | **EQN** | Hệ phương trình 2–4 ẩn (`Infinite / No solution`), PT bậc 2–4 (nghiệm phức + Min/Max bậc 2), lưu nghiệm vào biến `A..D` |
| 4 | **INEQ** | Giải bất phương trình bậc 2 & bậc 3 (`>`, `<`, `≥`, `≤`) |
| 5 | **VECTOR** | Véc-tơ 2D/3D: `A+B`, `A−B`, tích vô hướng `A·B`, tích có hướng `A×B`, độ dài `|A|`, góc `∠(A,B)` |
| 6 | **MATRIX** | Ma trận `2×2`, `3×3`, `4×4`: `+`, `−`, `×`, `det(A)`, `A⁻¹`, `Aᵀ`, `rref(A)`, `rank(A)` |
| 7 | **STAT** | Thống kê 1 biến (`n, x̄, Σx, Σx², σx, sx`) & hồi quy tuyến tính `y = a + bx` (`a, b, r, r²`) |
| 8 | **DIST** | Phân phối Chuẩn (`Normal PD/CD`, `InvNorm`), Nhị thức (`Binom PD/CD`), Poisson (`Poisson PD/CD`) |
| 9 | **CMPLX** | Số phức `a + bi` ↔ `r∠θ`, `Arg`, `Conjg`, `ReP`, `ImP` |
| 10 | **TABLE** | Lập bảng giá trị `f(x)` theo `Start / End / Step` |
| 11 | **BASE-N** | Hệ đếm `DEC / HEX / BIN / OCT` (32-bit) & toán tử `NOT` |
| 12 | **LIM** | Tính giới hạn `x → a`, `a⁺`, `a⁻`, `+∞`, `−∞` |
| 13 | **VERIF** | Kiểm tra Đúng / Sai (`TRUE / FALSE`) với `= ≠ > < ≥ ≤` |
| 14 | **RATIO** | Giải tỉ lệ thức `A : B = X : D` và `A : B = C : X` |
| 15 | **M.BOX** | Hộp mô phỏng tung 1–3 xúc xắc / đồng xu (tới 10.000 lần) kèm biểu đồ tần suất |
| 16 | **SHEET** | Bảng tính mini `A1..C6` hỗ trợ công thức `=A1+B1`, `=SUM(...)`, `=MEAN(...)` |
| 17 | **TVM** | Tài chính TI-84: giải `N`, `I%`, `PV`, `PMT`, `FV` (lãi kép, vay trả góp) |

---

## Phím tắt macOS

* **Nhập nhanh:** `0–9`, `+ - * / ^ ( ) . ,`, `x`, `i`, `p` (`π`), `s/c/t` (`sin/cos/tan`), `r` (`√`), `l` (`ln`)
* **Tính toán:** `Enter` / `=` (`EXE`), `Backspace` (`DEL`), `Esc` (`AC`), phím mũi tên (`REPLAY`)
* **Tiện ích macOS:**
  * `⌘C` / `⌘V`: Copy kết quả / Paste biểu thức
  * `⇧⌘T`: Ghim luôn nổi trên màn hình (*Always on Top*)
  * `⇧⌘H`: Mở menu `MODE`
  * `⌘D`: Đổi định dạng `S⇔D`

---

## Build từ mã nguồn (Developer)

Yêu cầu: macOS 14+ với Xcode Command Line Tools (Swift 6+).

```bash
# Chạy toàn bộ 67 bài kiểm thử lõi toán học
swift run CasioMathVerify
swift run CasioStateVerify

# Build bản Release + tạo AppIcon.icns + đóng gói dist/CasioSim.app
./scripts/bundle_app.sh

# Mở ứng dụng
open dist/CasioSim.app
```

### Cấu trúc mã nguồn
* `Sources/CasioMathCore/` — Lõi tính toán macOS thuần Swift (`MathEngine`, `ComplexNumber`, `Solvers`, `GraphEngine`, `VinacalExtras`, `AdvancedFeatures`)
* `Sources/CasioSim/` — Giao diện macOS native SwiftUI + AppKit
* `Sources/CasioMathVerify/` — Bộ test kiểm chứng độ chính xác toán học
* `Sources/CasioStateVerify/` — Bấm phím thật trên `CalculatorState`: AC, STO, SOLVE, mọi ví dụ trong hướng dẫn
* `windows/` — **Phiên bản Native Windows riêng (Tauri v2 + Rust + TypeScript)** với đầy đủ 17 chế độ & giao diện thích ứng khi phóng to
* `scripts/` — Script tạo icon `.icns` và đóng gói `.app` cho macOS
* `docs/instruction.html` — Tài liệu hướng dẫn sử dụng dạng web tương tác

---

## Phiên bản Windows Native (`windows/`)

Dự án Windows nằm độc lập hoàn toàn trong thư mục `windows/` (Tauri v2 + WebView2 sẵn có của Windows 10/11, xuất ra file `.exe` / `.msi` siêu nhẹ ~6–10 MB).

Mọi bản (web, Windows, macOS, iOS) có ba màn hình tra cứu trong `MODE`: **NGUYÊN TỐ** (118 nguyên tố, tìm theo số Z / ký hiệu / tên), **HẰNG SỐ** và **ĐỔI ĐƠN VỊ**. Hằng số xếp menu như fx-580VN X (`SHIFT 7`, giá trị CODATA 2022): `SHIFT 7 1 3` gõ c₀ vào phép tính. Đổi đơn vị dùng lệnh như fx-880BTG (`SHIFT 8`): `5 SHIFT 8 1 2 =` tính `5cm▸in`. Nút **?** ở góc trên mở hướng dẫn của màn hình đang dùng (EN/VI). Chạy test: `npm test` trong `windows/`.

### Build trực tiếp trên máy Windows 10/11
Cài sẵn **Node.js 20+** và **Rust (`rustup`)**, sau đó mở PowerShell trong thư mục `windows`:
```powershell
.\build-windows.ps1
```
Hoặc đẩy repo lên GitHub — workflow `.github/workflows/build-windows.yml` sẽ tự động build bản `.exe` (portable) và `.msi` / `NSIS setup.exe` trên runner `windows-latest`.

---

## Phiên bản iOS Native cho iPhone (`ios/`)

Dự án iOS native SwiftUI nằm trong thư mục `ios/` (dùng chung lõi `CasioMathCore`, tối ưu cho iPhone 14, có rung Haptics khi bấm phím, hỗ trợ cả xoay ngang Split Studio và theme **T1 Red & White**).

### Cách lấy file `CasioSim.ipa` cài vào iPhone (Sideloadly / AltStore / SideStore)
1. Đẩy repo này lên GitHub (hoặc vào tab **Actions → Build iOS Native IPA (iPhone) → Run workflow**).
2. GitHub Actions (`macos-15`) sẽ tự động chạy `xcodegen` + `xcodebuild` và xuất ra Artifact **`CasioSim-iOS-IPA`** chứa file **`CasioSim.ipa`**.
3. Tải `CasioSim.ipa` về máy, rồi cài lên iPhone 14 bằng **Sideloadly**, **AltStore**, hoặc **SideStore** (không cần cài Xcode 15 GB trên máy Mac!).
