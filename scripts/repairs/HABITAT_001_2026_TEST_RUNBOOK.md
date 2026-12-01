# HABITAT `001/HABITAT HOME DECOR-26` — khôi phục phần thiếu qua TEST

Ngày đối chiếu SQL chỉ đọc: **01/12/2026**. Không sửa dữ liệu production từ workflow kiểm tra.

## Kết luận dữ liệu

- PO `001/HABITAT HOME DECOR-26` (DSDH/2867/26), trạng thái HIEULUC, **43 dòng**.
- LSX production `LSX/00385/26` đã có trước đây và có phụ thuộc chứng từ kho: **3 PVC HIEULUC**, **6 PNKNB** (5 HIEULUC, 1 DANHAN); không xóa hoặc hiệu lực lại toàn bộ.
- Mã thành phẩm `42-04600-CW-16` số lượng **20**, cột nhà cung ứng trỏ ID không có đối tác; plan/LSX không chứa BOM id. BOM hiện tại `42-04600-CW-16_Ver2.0` (hiệu lực 20/11, nhập 30/11) có **18 vật tư trực tiếp + 1 BTP thô** `42-04600-CW` theo tỷ lệ 1:1.
- BOM `42-04600-CW_Ver2.0` (hiệu lực 20/11, nhập 28/11) có **6 vật tư**. LSX cũ thiếu dòng hàng thô lẫn **18 + 6 vật tư** thuộc hai tầng BOM.
- Yêu cầu vật tư nguồn `c_nhucauvattu_id=4f4bf1332fd44dd2911ee10324138240`; phiếu `YCM/00110/26` **SOANTHAO**, chưa gắn kế hoạch mua. **17/24 mã vật tư** đã có dòng nhu cầu và dòng YCM, **7 mã** chưa có.
- Trong DB đang kết nối không thấy `LSX/00838/26` trên screenshot: đó có thể là dữ liệu test khác. Không dùng ID/số chứng từ test để đối chiếu với production.

## Nhu cầu theo BOM cho số lượng 20 (chưa trừ tồn kho)

| Nhóm | Mã vật tư | SL tăng thêm |
| --- | --- | ---: |
| Trực tiếp | 001-022 | 16.36800 |
| Trực tiếp | 001-103 | 297.92400 |
| Trực tiếp | 003-002 | 546.48000 |
| Trực tiếp | 003-003 | 1639.44000 |
| Trực tiếp | 003-006 | 2176.24000 |
| Trực tiếp | 003-015 | 49.65840 |
| Trực tiếp | 003-016 | 56.43440 |
| Trực tiếp | 003-017 | 7.35680 |
| Trực tiếp | 003-018 | 12.87440 |
| Trực tiếp | 003-043 | 1973.70800 |
| Trực tiếp | 011-089 | 120.00000 |
| Trực tiếp | 011-092 | 120.00000 |
| Trực tiếp | 011-259 | 200.00000 |
| Trực tiếp | 011-279 | 80.00000 |
| Trực tiếp | 011-326 | 80.00000 |
| Trực tiếp | 011-427 | 80.00000 |
| Trực tiếp | 011-446 | 80.00000 |
| Trực tiếp | 013-112 | 20.00000 |
| BTP thô | 001-116 | 0.54720 |
| BTP thô | 001-153 | 1.66000 |
| BTP thô | 001-157 | 1.34500 |
| BTP thô | 001-178 | 1.66000 |
| BTP thô | 003-048 | 2.19300 |
| BTP thô | 003-365 | 2.19300 |

**7 mã chưa có trong YCM:** `001-022`, `003-015`, `003-016`, `003-017`, `003-018`, `011-446`, `013-112`.

## Quy trình TEST

1. **Clone DB production/restored sang một TEST database trên một SQL Server khác**, đảm bảo kết nối độc lập và có backup. **Không dùng production connection string**. Xác nhận DB TEST giống snapshot kiểm tra.
2. Trên giao diện TEST, dùng case có sẵn `CA01CopyDonHang_MD01LenhSanXuatKHDH` (nếu cần bản so sánh): sao chép PO thành **SOANTHAO**, kiểm tra đúng 43 dòng, số lượng; bản sao có mã PO mới. Không hiệu lực bản sao trên production.
3. Trên TEST, chạy `HABITAT_001_2026_TEST_VERIFY.sql` với `@ExpectApplied=0` và **lưu kết quả PVC, PNKNB, giao dịch kho trước sửa**. Sau đó mở script `HABITAT_001_2026_recover_missing_raw_TEST.sql`. Giữ `@Apply=0` để xem 24 dòng delta, 7 dòng sẽ tạo mới. Nếu preflight fail, **dừng, không sửa tay để qua guard**.
4. Muốn áp dụng trên TEST, đặt `@Apply=1`, `@ConfirmTestOnly=1`, `@ExpectedTestDatabase` và `@ExpectedTestSqlServer` bằng đúng tên TEST. Script tự chặn DB/server khác, kiểm tra snapshot, chạy transaction, rollback khi không đạt guard/postcondition.
5. **Kiểm chứng TEST**: số dòng LSX BTP thô tăng **1**, VT ToSX thêm **18 trực tiếp + 6 từ thô**, backup tăng tương ứng; dòng cũ không thay số lượng. `YCM/00110/26` từ **135 lên 142 dòng**, 17 mã cập nhật, 7 mã thêm. `c_nhucauvattu_ycmvt` thêm 7 dòng; 24 lượng yêu cầu đúng BOM và làm tròn ở cuối.
6. Chạy `HABITAT_001_2026_TEST_VERIFY.sql` với `@ExpectApplied=1` trên **cùng TEST DB**: các phép đếm và đối chiếu 24 dòng phải PASS. **Đối chiếu kho và chứng từ trước/sau**: ba PVC, sáu PNKNB, `md_kho_giaodich` phải hoàn toàn không thay đổi. Xuất và so sánh cả ID, trạng thái, số lượng; không suy ra an toàn chỉ từ số dòng bằng nhau. In lại LSX, bảng nhu cầu/yêu cầu mua trên TEST; đối chiếu mục tiêu nghiệp vụ khách.
7. **Sau khi nghiệm thu TEST**, mới lập phương án triển khai production có backup, cửa sổ bảo trì, ghi log trước/sau, kèm kịch bản rollback; chạy lại preflight vì dữ liệu production có thể đã thay đổi.


## Kiểm soát bổ sung trước khi APPLY TEST

- Script cố định đúng **24 mã vật tư và số lượng đã xác minh ngày 01/12/2026**. Chỉ cần BOM khác danh sách/số lượng này là từ chối để tính lại, dù BOM ID và số dòng chưa đổi.
- Chặn khi một trong 17 dòng nhu cầu đã có `sl_duyetmua` khác 0; hoặc dòng YCM đã liên kết `sapxep`, hoặc phiếu mua đã có kế hoạch mua.
- Chặn nếu số lượng 17 dòng YCM hiện hữu không khớp nhu cầu trước sửa, khác đơn vị tính, hoặc phiếu YCM không còn đúng **135 dòng**. Không âm thầm ghi đè điều chỉnh mua thủ công.
- Xác minh `c_kehoachdathang_id` thật sự thuộc đúng đơn HABITAT; từ chối BOM khác đã gắn ở đơn hàng/kế hoạch/LSX.
- Trường `noigiaohang` là nơi giao hàng, **không gán BOM ID vào trường này**. Dòng BTP mới kế thừa giá trị nơi giao hàng từ dòng thành phẩm; BOM chỉ ghi vào `bomId`.
- File `HABITAT_001_2026_TEST_VERIFY.sql` **chỉ đọc**: xuất trạng thái trước/sau và đối chiếu số dòng. Phải lưu kết quả chứng từ kho để so sánh độc lập; query phạm vi theo mã PO/LSX có thể không bắt được giao dịch có khóa tham chiếu khác, vì vậy không thay thế việc đối chiếu kho đầy đủ.

## Kết quả thực thi trên DB do chủ dự án xác nhận là TEST — 01/12/2026

- Chủ dự án xác nhận **DB đang kết nối là DB TEST** và cho phép sửa dữ liệu; không tự coi môi trường này là production chỉ vì tên DB/server thiếu nhãn TEST.
- [GitHub Actions run 46586117136](https://github.com/ngocnhanvo/anco1/actions/runs/46586117136) **SUCCESS**:
  - PREVIEW PASS → APPLY PASS → POSTCONDITIONS PASS → SQL transaction COMMIT.
  - Lệnh SX bổ sung BTP thô số lượng 20, 18 vật tư thành phẩm và 6 vật tư BTP. Phiếu YCM kiểm chứng **142 dòng**.
  - Snapshot SHA-256 `SELECT *` (phạm vi theo PO/LSX): **3 PVC, 6 PNKNB, 43 dòng giao dịch kho**, toàn bộ fingerprint **không đổi** trước và sau APPLY.
  - Không tạo lại PO, không hiệu lực lại LSX và không tự tạo kế hoạch mua.
- File `HABITAT_001_2026_APPLY_TEST.ps1` là công cụ thực thi test bọc **outer transaction**: chạy PREVIEW, APPLY, VERIFY và so sánh fingerprint trước khi COMMIT; lỗi sẽ ROLLBACK.
- Đây là kết quả **SQL/test data**; chưa phải nghiệm thu các biểu mẫu thực tế trên web; chưa triển khai sửa bù production và không tự sync Azure DevOps.
- Script sửa bù có kiểm tra chạy lặp nên **không chạy lại trên cùng DB đã phục hồi**.

## Phạm vi và hạn chế

- SQL **đã thực thi thành công trên DB được chủ dự án xác nhận là TEST** (run 46586117136), **chưa phát hành lên production**.
- Không thêm đơn hàng mới vào production; không tạo mua hàng, không phân bổ tồn kho, không đảo PVC/PNKNB/LSX. Không cập nhật 29 mã thành phẩm khác của PO có NCC lỗi.
- Không mặc định 24 số lượng BOM chính là **số cần mua**. Kế hoạch mua phải đối trừ tồn, vật tư đã có, đã mua, đã xuất, hạn ngạch trước khi phê duyệt.
- Script cập nhật phiếu YCM đang SOANTHAO; nếu phiếu này đã vào kế hoạch mua, thay số lượng hoặc có chứng từ phát sinh, **script sẽ từ chối**.
