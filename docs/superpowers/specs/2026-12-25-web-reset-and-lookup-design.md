# Web đợt 1: sửa reset, sửa phép tính sai, tra cứu

Trạng thái: đã duyệt 2026-12-25. Phạm vi: chỉ `windows/` (web + Windows). Swift (macOS/iOS) làm sau.

## Vì sao
`AC` sau `STO` không reset; rà lại thì thấy thêm lỗi lưu nhầm số cũ và vài phép tính sai.
Đồng thời casiosim thiếu bảng nguyên tố, và hằng số / đổi đơn vị còn sơ sài.

## Cách làm đã cân nhắc
- **Gom reset về một hàm (chọn):** `AC`, `ON`, `Esc` gọi chung, không sót cờ nào.
- Sửa lẻ từng phím: nhanh hơn nhưng dễ sót, đây chính là nguyên nhân lỗi hiện tại.

## Hành vi
**Reset (`AC` / `ON` / `Esc`)**: về COMP (đang ở CMPLX thì giữ CMPLX); xoá biểu thức, kết quả, lỗi,
SHIFT/ALPHA/STO/hyp, khung CALC/SOLVE; ẩn các dòng lịch sử. Giữ A–F, x, y, z, M, Ans, PreAns,
đơn vị góc, định dạng số, dữ liệu đã nhập trong các mode. `▲` vẫn gọi lại phép cũ.

**Giá trị hiện tại**: `STO`, `M+`, `M−`, `FACT`, `0.(x)` và nút STO ở màn hình biến dùng biểu thức
đang gõ; chỉ dùng kết quả cũ khi vừa bấm `=`. Biểu thức lỗi thì không lưu gì.

**CALC / SOLVE**: gõ được giá trị bằng bàn phím máy tính.

**Phép tính**
- `999999999999+1` = 10^12, không ra bội của π. Số lớn không bị ép về dạng π / √.
- Đa thức nghiệm bội ra nghiệm đúng: (x−1)³ → 1.
- SOLVE không nhận điểm làm biểu thức không xác định: (x²−9)/(x−3)=6 → vô nghiệm.
- Nhân ngầm ưu tiên hơn chia: `1÷2π` = 1÷(2π).

**Phím có nhãn nhưng chưa chạy**: `Rnd`, `Pol`, `Rec`, `INS`. Màn hình biến có thêm y, z.

**Tra cứu** (ô trong `MODE`; `SHIFT 7` / `SHIFT 8` giữ nguyên)
- Nguyên tố: 118 nguyên tố; tìm theo Z, ký hiệu, tên Việt/Anh; chạm để chèn nguyên tử khối.
- Hằng số: chia nhóm, có giá trị + đơn vị, chạm để chèn. Nguồn: CODATA.
- Đổi đơn vị: chia nhóm (dài, diện tích, thể tích, khối lượng, vận tốc, áp suất, năng lượng,
  công suất, nhiệt độ), đổi hai chiều.

## Không làm
Dò đáp án A/B/C/D; giải PT siêu nhanh và căn chính xác (đợt 2); Toán 8–9–10 (đợt 3);
chép code, logo hay vỏ máy của Radixis.

## Kiểm chứng
Mỗi lỗi có một test thất bại trước khi sửa; bấm lại toàn bộ chuỗi phím lỗi trên trình duyệt thật.

## Bổ sung khi đọc code (cùng loại "tính sai", phát hiện lúc lập kế hoạch)
- Số nhỏ hơn 1e-13 bị ép về 0, nên h, mₑ, e… tính ra 0; chia cho số nhỏ báo lỗi chia 0. Bảng hằng số cần sửa chỗ này.
- `πx`, `AB`, `xsin(30)` báo lỗi cú pháp; thiếu `)` cuối biểu thức báo lỗi (máy Casio cho phép).
- SOLVE `1/(x-1)=0` trả về x = 1 (điểm gián đoạn, không phải nghiệm).
- FACT số không nguyên ra kết quả sai (2.5 → 3).

## Ngôn ngữ (người dùng yêu cầu thêm)
Nút EN / VI ở góc trên; mỗi chế độ chỉ hiện một ngôn ngữ, lựa chọn được nhớ, lần đầu theo ngôn ngữ trình duyệt.
Chữ trong code viết tiếng Anh, `src/core/i18n.ts` dịch sang tiếng Việt lúc hiển thị. Nhãn phím giữ như in trên máy thật.

## Hằng số và đổi đơn vị theo máy Casio (người dùng yêu cầu thêm)
Nguồn: trang "Hằng số khoa học" fx-580VN X và "Chuyển đổi đơn vị" fx-880BTG của Casio.
- Menu, thứ tự, phím chọn (1–9, A–F, M, x) như fx-580VN X; hằng số là một ký hiệu trong phép tính. Giá trị giữ CODATA 2022 (máy dùng 2014).
- Lệnh đổi (`5cm▸in`) gõ sau số, ưu tiên thấp hơn dấu âm và cao hơn phép nhân. Kết quả hiện số thập phân.
- Phần Casio không có vẫn giữ: Vm ở 1 atm và 25 °C, hằng số Wien (nhóm Khác), ô đổi tự chọn đơn vị.
