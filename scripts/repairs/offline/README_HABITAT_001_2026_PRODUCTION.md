# HABITAT 001 — triển khai sửa dữ liệu ANCO1 trên SQL Server production cách ly Internet

**Phạm vi:** Chỉ đơn `001/HABITAT HOME DECOR-26`; nguồn sửa là bản TEST được kiểm chứng bằng SQL ngày 01/12/2026. Chưa thực thi trên production. **Không chạy các script TEST cũ trực tiếp trên production và không chép đè bảng / restore cả DB TEST.**

> **Đã cấu hình sẵn theo ảnh SSMS ngày 02/12/2026:** SQL Server `ANCOSERVER\\SQLEXPRESS`, database `emanAnco1` (trong SQL literal chỉ cần một dấu `\`). Không cần sửa tên Server/DB nếu `SELECT @@SERVERNAME, DB_NAME()` trả đúng hai giá trị này. **Vẫn phải xem kết quả truy vấn trên máy production** vì tên kết nối SSMS đôi khi khác `@@SERVERNAME`. Không bỏ bảo vệ kiểm tra server/database nếu không khớp. `@Apply=0`, `@ConfirmProductionWrite=0`, `@ExpectApplied=0` vẫn là mặc định.

## Files

- `HABITAT_001_2026_01_PREVIEW_APPLY_PRODUCTION.sql` — script chính: lấy BOM hiện có trên DB đích, tính 24 số lượng vật tư, ghi 19 dòng sản phẩm/BTP cấp thành phẩm (18 vật tư + 1 BTP) và 6 dòng vật tư BTP vào LSX, tạo thêm một BTP CDH, cập nhật nhu cầu và YCM có sẵn. Mặc định **@Apply = 0**, không ghi. Để ghi, phải bật **@Apply=1, @ConfirmProductionWrite=1, @ExpectedProductionDatabase, @ExpectedProductionSqlServer** bằng đúng tên thực tế; script có transaction và ROLLBACK khi lỗi.
- `HABITAT_001_2026_02_VERIFY_PRODUCTION.sql` — SELECT/THROW chỉ đọc: mặc định **@ExpectApplied=0** để kiểm tra tình trạng trước sửa; sau khi script chính báo COMMIT thì đặt **@ExpectApplied=1** để đối chiếu dữ liệu.
- Tài liệu này — bước chạy, điều kiện cần và cách xử lý lỗi.

**Nguồn:** `scripts/repairs/HABITAT_001_2026_recover_missing_raw_TEST.sql`, `scripts/repairs/HABITAT_001_2026_TEST_VERIFY.sql`, và `scripts/repairs/HABITAT_001_2026_TEST_RUNBOOK.md` trên PR #3. Bản OFFLINE được tách riêng, chưa thử trên server production; vì thế bắt buộc preflight trên đúng production.

## Phương thức chuyển file tới DB bị cách ly

1. Trên máy có Internet, lấy ba file này từ GitHub trong branch PR. Tải dạng **Raw** hoặc clone repo, bảo đảm giữ UTF-8. Không tải database TEST hoặc xuất dữ liệu nhạy cảm vào GitHub.
2. Chuyển qua **USB được tổ chức cho phép**, thư mục dùng chung nội bộ được phép, hoặc quy trình chuyển file đã được phê duyệt. DB production không phải mở Internet, port SQL hay GitHub. Có thể so SHA-256 bản gốc và bản sao bằng `Get-FileHash -Algorithm SHA256 <file>` trên hai máy.
3. Dùng SSMS/sqlcmd **trên máy được phép truy cập SQL Server production**. Tài khoản cần quyền backup và sửa các bảng liên quan khi APPLY. File SQL không chứa password/connection string.

## Runbook trước khi ghi

**Bước 1 — cửa sổ bảo trì & bảo đảm rollback.** Xác nhận nghiệp vụ dừng thao tác PO/YCM/LSX liên quan; lý tưởng chặn thao tác ghi vào các chứng từ HABITAT trong suốt preflight/APPLY. Xem xét backup gần nhất và tạo **FULL BACKUP riêng trên production** (`.bak` trên ổ/phân vùng được phép), bật CHECKSUM, kiểm tra RESTORE VERIFYONLY / thử restore trên môi trường an toàn nếu được. Không thay production bằng DB TEST. Ghi rõ thời điểm backup, người duyệt và phương án khôi phục. **Không được ghi nếu chưa có backup xác minh được.**

**Bước 2 — xác minh đích SQL.** Trong SSMS, chuyển vào đúng database, chạy:

```sql
SELECT DB_NAME() AS connected_database,
       CONVERT(nvarchar(128),@@SERVERNAME) AS connected_sql_server,
       SYSDATETIMEOFFSET() AS checked_at;
```

Ghi lại **đúng từng ký tự** hai tên. File SQL đã điền sẵn `emanAnco1` và `ANCOSERVER\\SQLEXPRESS`. Nếu `@@SERVERNAME` trả giá trị khác tên Object Explorer, kiểm tra lại cấu hình và xác nhận đúng máy trước khi điều chỉnh tên cho khớp; không xóa hoặc vô hiệu hóa điều kiện bảo vệ. Nếu có nhiều instance hoặc Always On, kiểm tra đúng node/instance đang cho phép ghi.

**Bước 3 — chụp trạng thái BEFORE.** Mở bản sao local của `02_VERIFY_PRODUCTION.sql`. Hai biến `@ExpectedProductionDatabase`, `@ExpectedProductionSqlServer` đã được điền sẵn theo ảnh. Đối chiếu chúng với kết quả ở bước 2; chỉ chỉnh nếu tên nội bộ được xác minh khác. Giữ `@ExpectApplied=0`, chạy và **lưu toàn bộ kết quả truy vấn vào file ở máy nội bộ**. Bản gốc đã nghiệm thu ở TEST kỳ vọng: trước sửa **0 dòng BTP mới**; 0 dòng vật tư/backup cấp cha và BTP; YCM có **135 dòng**. Cả DB production có thể đã thay đổi; nếu bất kỳ dòng `FAIL` hoặc THROW, **DỪNG**.

**Bước 4 — PREVIEW tính lại trên production.** Mở `01_PREVIEW_APPLY_PRODUCTION.sql` trong SSMS, kiểm tra tên server/database đã điền sẵn và giữ `@Apply=0` và `@ConfirmProductionWrite=0`. Chạy và lưu 24 dòng delta + lượng nhu cầu/YCM trước/sau. Script kiểm tra:
- Đơn có đúng 43 dòng, 20 chiếc `42-04600-CW-16`; LSX gốc `LSX/00385/26`.
- BOM hiện hành của thành phẩm và BTP khớp hai ID/phiên bản và **24 mã/định mức** đã xác minh. 18 vật tư trực tiếp + 1 BTP `42-04600-CW` tỷ lệ 1:1 + 6 vật tư cấp BTP.
- Kế hoạch/BTP/LSX2 của đúng xưởng: thành phẩm → `LSX/00839/26` (Hoàn Thiện 2); BTP → `LSX/00838/26` (Đúc Rót). **Không dùng chung lsxCT**.
- Phiếu `YCM/00110/26` còn SOANTHAO, chưa duyệt mua/không có liên kết kế hoạch mua; đúng 135 dòng, 17/24 mã đã có nhu cầu, 7 mã chưa có. Đơn vị tính khớp, nhu cầu chưa duyệt và không có thay đổi số lượng thủ công.

Nếu PREVIEW lỗi (kể cả ID của kế hoạch/BOM khác DB TEST), **không sửa các số cứng/điều kiện để ép qua**. Cần so lại dữ liệu production; nếu cần tạo clone offline mới từ production và thử trên clone trước.

**Bước 5 — APPLY 1 lần (chỉ khi 1–4 PASS).** Chỉ trên bản SQL local, thay `DECLARE @Apply bit = 0;` → `= 1;` và `DECLARE @ConfirmProductionWrite bit = 0;` → `= 1;`, giữ đúng tên đích. Chạy **một lần** và lưu output. Các UPDATE/INSERT được bọc một transaction. Có lỗi SQL/THROW → ROLLBACK; không chạy lại khi chưa phân tích lý do. Có thông báo **OFFLINE PRODUCTION REPAIR COMMITTED** mới xem là bước APPLY thành công.

**Bước 6 — VERIFY AFTER.** Trên file local `02_VERIFY_PRODUCTION.sql`, giữ tên đích như trên và đổi `@ExpectApplied=1`. Kỳ vọng:
- Trong `md_lenhsanxuat_tosx_cdh`: thêm 1 dòng BTP `42-04600-CW`, số lượng 20.
- Trong `md_lenhsanxuat_tosx_vattu` & `md_lenhsanxuat_tosx_vattuBackup`: tăng 18 vật tư trực tiếp + 1 BTP cấp cha + 6 vật tư BTP = **25 dòng mỗi bảng**; cấp cha 19, cấp BTP 6.
- Nhu cầu/YCM: 17 mã cập nhật, 7 mã thêm, từ **135 lên 142 dòng YCM**.
- `LSX/00838/26` có BTP `42-04600-CW` x20; `LSX/00839/26` có thành phẩm `42-04600-CW-16` x20.
- Chứng từ PVC/PNKNB/giao dịch kho phải **giữ nguyên** (đối chiếu xuất dữ liệu chi tiết/backup, không chỉ so số dòng). **Không chạy lại full script khi đã COMMIT.**

**Bước 7 — nghiệm thu UI:** Trên giao diện production trong điều kiện được phép: chọn `LSX/00838/26` → hàng BTP `42-04600-CW` 20; chọn `LSX/00839/26` → thành phẩm `42-04600-CW-16` 20; tab VT cấp thành phẩm thấy 19 dòng (bao gồm BTP 20), cấp BTP thấy 6 dòng. In LSX và kiểm tra báo cáo/YCM. Sau nghiệm thu mới mở lại giao dịch.

## Thất bại và rollback

- **Preflight/PREVIEW FAIL:** chưa có DML; dừng, không sửa production.
- **APPLY FAIL trước COMMIT:** script dùng `XACT_ABORT ON`, `TRY/CATCH`, `ROLLBACK`. Xác minh tình trạng trước khi xem xét chạy lại; lỗi SQL hoặc trigger bất thường cần điều tra trước.
- **VERIFY FAIL sau COMMIT:** không tự động RESTORE toàn DB (có thể mất các giao dịch khác). Ngừng nghiệp vụ HABITAT, đối chiếu backup/snapshot; lập script đảo thay đổi có kiểm tra nếu an toàn, hoặc restore trong cửa sổ kiểm soát khi đã xác nhận phạm vi ảnh hưởng. Không dùng script tự xóa theo ID từ TEST.
- **Production đã thay đổi từ snapshot:** phải tạo kế hoạch migration mới dựa trên dữ liệu hiện tại; không tự nhân đôi vật tư hoặc tăng lại nhu cầu mua.

## Scope / giới hạn

- Đây là bản sửa dữ liệu **một đơn HABITAT**, **không** cập nhật toàn bộ các mã bị NCC mồ côi ở các đơn khác.
- Không thay code ASP.NET/WebForms, `ad_module` hay Azure DevOps; sửa luồng sinh LSX trong source code để tránh tái diễn là **công việc phát hành code riêng**, không nằm trong SQL migration.
- Chưa có kết nối trực tiếp với DB production cách ly, nên mọi kiểm tra tiền đề trên production chỉ được xác nhận **sau khi chạy PREVIEW trên server đó**. Không coi kết quả TEST là bằng chứng production đã sẵn sàng.
