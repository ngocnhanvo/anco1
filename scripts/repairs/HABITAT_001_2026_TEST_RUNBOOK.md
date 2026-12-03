# HABITAT `001/HABITAT HOME DECOR-26` — khôi phục phần thiếu qua TEST

Ngày đối chiếu SQL chỉ đọc: **01/12/2026**. Không sửa dữ liệu production từ workflow kiểm tra.

## Kết luận dữ liệu

- PO `001/HABITAT HOME DECOR-26` (DSDH/2867/26), trạng thái HIEULUC, **43 dòng**.
- LSX production `LSX/00385/26` đã có trước đây và có phụ thuộc chứng từ kho: **3 PVC HIEULUC**, **6 PNKNB** (5 HIEULUC, 1 DANHAN); không xóa hoặc hiệu lực lại toàn bộ.
- Mã thành phẩm `42-04600-CW-16` số lượng **20**, cột nhà cung ứng trỏ ID không có đối tác; plan/LSX không chứa BOM id. BOM hiện tại `42-04600-CW-16_Ver2.0` (hiệu lực 20/11, nhập 30/11) có **18 vật tư trực tiếp + 1 BTP thô** `42-04600-CW` theo tỷ lệ 1:1.
- BOM `42-04600-CW_Ver2.0` (hiệu lực 20/11, nhập 28/11) có **6 vật tư**. LSX cũ thiếu dòng hàng thô lẫn **18 + 6 vật tư** thuộc hai tầng BOM.
- Yêu cầu vật tư nguồn `c_nhucauvattu_id=4f4bf1332fd44dd2911ee10324138240`; phiếu `YCM/00110/26` **SOANTHAO**, chưa gắn kế hoạch mua. **17/24 mã vật tư** đã có dòng nhu cầu và dòng YCM, **7 mã** chưa có.
- Đã xác nhận **5** LSX2 của đơn trên DB TEST, từ `LSX/00835/26` đến `LSX/00839/26`; hai LSX2 liên quan phục hồi là **Đúc Rót `LSX/00838/26`** và **Hoàn Thiện 2 `LSX/00839/26`**. Chỉ áp dụng kết luận này cho DB TEST đã kiểm chứng.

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
5. **Kiểm chứng TEST**: số dòng LSX BTP thô tăng **1**, VT ToSX thêm **18 VT trực tiếp + 1 BTP của thành phẩm + 6 VT cấp BTP**, backup tăng tương ứng; dòng cũ không thay số lượng. `YCM/00110/26` từ **135 lên 142 dòng**, 17 mã cập nhật, 7 mã thêm. `c_nhucauvattu_ycmvt` thêm 7 dòng; 24 lượng yêu cầu đúng BOM và làm tròn ở cuối.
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

## Kiểm tra quan hệ LSX / ToSX / vật tư / backup (01/12/2026)

Đã chạy 4 lượt SQL chỉ đọc: [run 46588911205](https://github.com/ngocnhanvo/anco1/actions/runs/46588911205), [run 46589140412](https://github.com/ngocnhanvo/anco1/actions/runs/46589140412), [run 46589326702](https://github.com/ngocnhanvo/anco1/actions/runs/46589326702), [run 46589471495](https://github.com/ngocnhanvo/anco1/actions/runs/46589471495). Workflow dùng một lần đã xóa, giữ lại `HABITAT_001_2026_RELATIONS_AUDIT.sql` và runner đọc dữ liệu.

- `LSX/00385/26` trạng thái `CHUAHOANTHANH`: **8** nhóm `md_lenhsanxuat_tosx`, **156** dòng `md_lenhsanxuat_tosx_cdh`, **389** vật tư và **389** backup.
- Tất cả 389 dòng vật tư có backup tương ứng khi so tổ, sản phẩm, đơn vị tính và nhánh BOM `sp1/sp2/sp3`; **0** lệch/mồ côi. **0** vật tư không liên kết được về dòng `tosx_cdh` cùng nhóm. 24 định mức bù cho `42-04600-CW-16` và BTP `42-04600-CW` khớp số lượng BOM và backup đơn vị; 0 dòng trùng mới.
- 43 dòng hàng của PO: **39** có dòng sản phẩm trực tiếp trong LSX với số lượng khớp đơn; **4** chưa có dòng trực tiếp, dù đều có kế hoạch xưởng và chưa tạo kế hoạch mua. Không có LSX thứ hai cùng PO/kế hoạch:
  | Mã SP | SL đặt | Kế hoạch xưởng | LSX trực tiếp | BOM hiệu lực |
  | --- | ---: | ---: | ---: | --- |
  | `80-03900-S2-08` | 12 | 12 | 0 | Có 1 |
  | `80-06809-S2-15` | 12 | 12 | 0 | Không |
  | `80-11909-S2-15` | 12 | 12 | 0 | Không |
  | `87-08600-L2-01` | 6 | 6 | 0 | Có 1 |
- Cả bốn đều có `md_sanpham.nhacungung` và `c_dongdsdh.md_doitackinhdoanh_id` tham chiếu **NCC không tồn tại**, BOM trên dòng PO đang rỗng. **Không thể suy ra NCC là nguyên nhân duy nhất**: trong 39 dòng **đã** có LSX, có **24** dòng NCC master+PO đều mồ côi và **14** dòng PO NCC mồ côi nhưng master không gán NCC.
- **Kết luận:** các liên kết vật tư/backup hiện có là nhất quán về khóa và 24 số lượng sửa bù, nhưng **đơn HABITAT chưa hoàn chỉnh về mặt nghiệp vụ** do bốn mã chưa có LSX trực tiếp. Không tự chèn bốn mã này hoặc chế BOM cho hai mã thiếu; cần làm rõ luồng tạo LSX và nguồn BOM rồi mới quyết định phục hồi. Chỉ audit, không đổi dữ liệu trong các lượt này.

## Rà soát màn hình vật tư HABITAT (01/12/2026)

Ảnh màn hình user chụp ở tab **Tổng vật tư** thuộc module `MD_02_VatTuTrongToSXKeHoach2` (menu Kế hoạch sản xuất). Module dùng `vtsx.md_lenhsanxuat_tosx_id='@id'`, tổng hợp theo **mã vật tư**, không theo `sp1`/mã thành phẩm. Gõ `42-04600-CW...` vào ô **Mã Vật Tư** sẽ không khớp 18 mã vật tư trực tiếp `001-...`, `003-...`, `011-...`, `013-...`; cần bỏ bộ lọc mã thành phẩm và lọc bằng mã nguyên vật liệu nếu muốn xem các dòng.

Kiểm tra DB: tổ `148ccf5ec6ad426497b1285c9ef0f1f7` (STT 9999) có **18** vật tư trực tiếp thành phẩm `42-04600-CW-16`; tổ `e902f9c904df46b4bbf3f89da291fa41` (STT 9998) có **6** vật tư BTP `42-04600-CW`; cả 24 dòng `vattu=1`, `laVT=1`, `hoatdong=1`. Kết quả NULL từ một log trước là lỗi định dạng `DBNull` trong PowerShell, không phải dữ liệu bị NULL.

**Phát hiện lỗi liên kết thật:** dòng `md_lenhsanxuat_tosx_cdh` cho BTP thô thiếu `lsxCT`, nhưng dòng thành phẩm cha đã có `lsxCT=LSX/00839/26` tham chiếu `md_lenhsanxuat2`. Do `MD_01_LenhSanXuatKHVT` (Vật tư cần) nối `vt -> cdh -> md_lenhsanxuat2`, 6 vật tư BTP không được tính qua JOIN này.

**Lịch sử đã được khắc phục:** [run 46591180921](https://github.com/ngocnhanvo/anco1/actions/runs/46591180921) từng gán BTP kế thừa `lsxCT=LSX/00839/26` từ thành phẩm. Dù 6 vật tư BTP JOIN được ở thời điểm đó, phép gán **sai xưởng**; đã sửa lại trên TEST vào cùng ngày. Script phục hồi và VERIFY hiện kiểm tra riêng xưởng của BTP, không sao chép từ thành phẩm.

**Kết quả lịch sử trước sửa cuối:** [run 46591374136](https://github.com/ngocnhanvo/anco1/actions/runs/46591374136) khi đó cho thấy 18 vật tư thành phẩm, 6 vật tư BTP, cùng nối về `LSX/00839/26`. **Không dùng kết quả LSX2 này làm nghiệm thu cuối** vì liên kết của BTP đã được sửa sang `LSX/00838/26`. Xem phần kết quả KHDHTC mới ở dưới.

**Hạn chế:** Chưa có kiểm thử trực tiếp trình duyệt/log yêu cầu HTTP của ảnh chụp. Lỗi `notData(404)` có thể đến từ nhánh `oper_action=noSel` trong handler, nhưng không được kết luận đó chính là nguyên nhân ảnh chụp nếu thiếu request thực tế. Xóa bộ lọc **Mã Vật Tư** và chọn lại tổ để kiểm tra 18 dòng trên UI.

## Hoàn thiện BTP cấp trực tiếp của thành phẩm — TEST 01/12/2026

Từ ảnh BOM do người dùng cung cấp, thành phẩm `42-04600-CW-16_Ver2.0` có **18 vật tư thông thường và 1 bán thành phẩm `42-04600-CW`**, định mức `1 Cái` cho mỗi thành phẩm. Đơn cần 20 thành phẩm, tương ứng 20 BTP. Script bù ban đầu chỉ thêm 18 vật tư trực tiếp và 6 vật tư cấp BTP, **chưa thêm BTP như một dòng của thành phẩm trong `md_lenhsanxuat_tosx_vattu` và `md_lenhsanxuat_tosx_vattuBackup`**.

Đối chiếu các LSX hiện hữu xác nhận BTP thực là `md_sanpham.ban_thanhpham=1, vattu=0`, trong bảng VT tương ứng `bantp=1, vattu=0`. Khóa nhánh của dòng mới `sp1=sp2=sp3='42-04600-CW-16'` tại tổ thành phẩm `stt=9999` (khác với sáu VT cấp dưới tại tổ BTP `stt=9998`). Không chèn thêm dòng `md_lenhsanxuat_tosx_cdh` vì dòng BTP sản xuất 20 cái đã tồn tại.

- [Run thêm BTP 46591992370](https://github.com/ngocnhanvo/anco1/actions/runs/46591992370): **SUCCESS**; PREVIEW PASS, đã COMMIT có transaction một dòng VT `42-04600-CW` số lượng **20**, `bantp=1, vattu=0, laVT=0`; và một dòng backup với số lượng định mức **1**.
- [Run kiểm chứng độc lập 46592162431](https://github.com/ngocnhanvo/anco1/actions/runs/46592162431): **PASS**, tổ thành phẩm **19 VT + 19 backup**, tổ BTP **6 VT + 6 backup**, toàn LSX **390 VT + 390 backup**. Phiếu YCM giữ nguyên **142 dòng**; không đưa BTP sản xuất nội bộ vào nhu cầu mua.
- Truy vấn đọc dữ liệu mô phỏng bộ lọc `Mã Vật Tư` của module `MD_02_VatTuTrongToSXKeHoach2`: lọc `42-04600-CW` ở tổ thành phẩm trả **đúng 1 dòng**, số lượng **20**, backup `1`.
- Đã cập nhật cả script phục hồi tổng thể `HABITAT_001_2026_recover_missing_raw_TEST.sql` để lần sau tạo đủ 19 dòng cấp cha, và `HABITAT_001_2026_TEST_VERIFY.sql` để kiểm tra 19 dòng cùng phân loại BTP. Script `HABITAT_001_2026_add_missing_BTP_TEST.sql` là bản sửa bù dùng một lần trên TEST, chặn chèn trùng.
- **Chưa có nghiệm thu trình duyệt thực tế** sau khi sửa. Người dùng chọn xưởng đúng `STT 9999`, tab Vật tư hoặc Tổng vật tư rồi lọc `42-04600-CW` để xác nhận trên UI.
- Các chứng từ PVC, PNKNB và giao dịch kho không được sửa trong lệnh bù này; chưa merge PR vào master/production.

## Kiểm tra chính xác `MD_01_LenhSanXuatKHDHTC` và sửa liên kết LSX2 — 01/12/2026

Đã đọc trực tiếp `ad_module` của `MD_01_LenhSanXuatKHDHTC` trên DB TEST (không suy đoán theo tên code):

- **SELECT**: `sp.ma_sanpham` và `SUM(cdh.sl_chiato - ISNULL(cdh.sl_chiato2,0) - ISNULL(cdh.sl_datncc,0) - ISNULL(cdh.sl_datncc2,0)) AS sl_dat`.
- **FROM**: `md_lenhsanxuat_tosx_cdh cdh`, LEFT JOIN `md_lenhsanxuat lsx`, LEFT JOIN `md_lenhsanxuat2 lsx2 ON lsx2.sochungtu=cdh.lsxCT`, LEFT JOIN `md_sanpham sp`, LEFT JOIN `md_donvitinhsanpham dvt`.
- **WHERE**: `AND lsx2.md_lenhsanxuat2_id='@id'`.
- **GROUP BY**: `sp.md_sanpham_id,sp.ma_sanpham,dvt.ten_dvt`. **ORDER BY**: `sp.ma_sanpham`.

Người dùng gửi ảnh đang chọn **`LSX/00838/26` (XƯỞNG ĐÚC RÓT)**. Thành phẩm `42-04600-CW-16` có `md_sanpham.phongbanId` thuộc **XƯỞNG HOÀN THIỆN 2** và `lsxCT=LSX/00839/26`, nên không nên xuất hiện trên LSX2/00838. Mã BTP `42-04600-CW` có `phongbanId` khớp **XƯỞNG ĐÚC RÓT** (`70bd1ee5f8bf4a1ca40e0b498f3d7416`) và nằm trong tổ `stt=9998`. Do lỗi bù trước đó BTP bị gán `lsxCT=LSX/00839/26` thay vì LSX của xưởng mình.

- [Audit SQL cấu hình và xưởng — run 46593311270](https://github.com/ngocnhanvo/anco1/actions/runs/46593311270): **PASS**. Trước sửa: `00838` có 6 dòng, `00839` 8 dòng; dòng BTP có `sl_chiato=20` nhưng JOIN sai LSX2, trong khi thành phẩm cha đã đúng `00839`.
- [Sửa có transaction — run 46593577953](https://github.com/ngocnhanvo/anco1/actions/runs/46593577953): **ĐÃ COMMIT SQL** cập nhật duy nhất `md_lenhsanxuat_tosx_cdh.lsxCT` của BTP từ `00839` sang `00838`, kèm `lsxTen` từ chứng từ đích. Run này hiện **failure** vì script PowerShell kiểm chứng sau COMMIT so sánh chuỗi `20` với `20.0000`, **không phải** lỗi transaction SQL.
- [Kiểm chứng độc lập cuối — run 46593812970](https://github.com/ngocnhanvo/anco1/actions/runs/46593812970): **SUCCESS**, kết nối SQL mới và kiểm tra theo kiểu số: `LSX/00838/26` có `42-04600-CW` số lượng **20**, `LSX/00839/26` có `42-04600-CW-16` số lượng **20**; mỗi mã chỉ có một dòng; số dòng tổ theo LSX2 là **7/7**. Cả LSX cũ giữ **390 vật tư + 390 backup** và phiếu YCM **142 dòng**.
- Chỉ cập nhật bản ghi BTP thuộc `LSX/00385/26`; không sửa `ad_module`, không chèn thêm `md_lenhsanxuat_tosx_vattu`, không thay nhu cầu mua hay chứng từ kho.
- File `HABITAT_001_2026_correct_BTP_lsxCT_TEST.sql` lưu script sửa bù 1 lần; script phục hồi tổng thể `HABITAT_001_2026_recover_missing_raw_TEST.sql` hiện chọn LSX2 bằng **xưởng thực tế** của BTP và kế hoạch, thay vì kế thừa `lsxCT` từ thành phẩm. `HABITAT_001_2026_TEST_VERIFY.sql` cũng đã đổi hậu điều kiện: BTP → **00838**, thành phẩm → **00839**.

**Chưa thao tác trên trình duyệt WebForms sau khi sửa**. Trên TEST, chọn `LSX/00838/26` để thấy BTP, chuyển sang `LSX/00839/26` để thấy thành phẩm; không kỳ vọng hai mã xuất hiện trong cùng một xưởng.

## Phạm vi và hạn chế

- SQL **đã thực thi thành công trên DB được chủ dự án xác nhận là TEST** (run 46586117136), **chưa phát hành lên production**.
- Không thêm đơn hàng mới vào production; không tạo mua hàng, không phân bổ tồn kho, không đảo PVC/PNKNB/LSX. Không cập nhật 29 mã thành phẩm khác của PO có NCC lỗi.
- Không mặc định 24 số lượng BOM chính là **số cần mua**. Kế hoạch mua phải đối trừ tồn, vật tư đã có, đã mua, đã xuất, hạn ngạch trước khi phê duyệt.
- Script cập nhật phiếu YCM đang SOANTHAO; nếu phiếu này đã vào kế hoạch mua, thay số lượng hoặc có chứng từ phát sinh, **script sẽ từ chối**.
