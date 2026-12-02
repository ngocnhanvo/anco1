# Anco1 — điều khiển UI bằng Windows AI Bridge

Ngày khảo sát: 2026-12-02. Phạm vi: Anco1 development/test trên máy cá nhân, không phải Azure DevOps hoặc database chính thức. Dùng chung Windows AI Bridge (không cài Agent/extension thứ hai, không dùng LLM API).

## Confirmed — mã nguồn Anco1

- `eman_ver3/Default.aspx.cs` chuyển hướng đến `Security.UrlBase() + "/MainPage.aspx"`.
- `eman_ver3/MainPage.aspx` dựng vùng menu bên trái `td.menu`, vùng nội dung và gọi `loadMenu('Menu/Menu.htm')`.
- `eman_ver3/View/Menu/Menu.htm` tải menu động qua `Controller/JqGridModify/JQGridMD_00_MNZModify.ashx?oper=loadMenu`. Tên file thực tế trong Git là `Controller/JQGridModify/JQGridMD_00_MNZModify.ashx`.
- Handler `LoadMenu` (khoảng dòng 405–465) chỉ trả các menu hoạt động, menu cấp 1 theo quyền role/user và nhóm cha tương ứng.
- Menu cấp 0 là `.menu_td_menuchinh div[id^="div_"][onclick]`, handler `loadMenucon(ma_menu, ten_menu)`. Click mở/đóng bảng con; tùy cấu hình có thể đóng nhóm khác. Nhãn là span trực tiếp bên trong div.
- Menu cấp 1 là `.menu_td_menuchinh td[id^="td_"][onclick]`, handler `loadContent(ma_menu, url, ten_menu, ten_menu_cha)`. Nhãn là `span.nhan_pre`. Handler ghi nhận menu hiện hành, breadcrumb và gọi `loadPage('Menu/Content/Content.aspx')`. Tùy cấu hình có thể tự ẩn menu.
- Hover chỉ thay đổi màu/độ đậm. Không mặc định Anco1 có ribbon `#ribbon`, `add_tab` hay `#tabs-main` của AncoTrading.
- `eman_ver3/js/VNN_script/GridFunction_Load.js`: `loadPage` tải nội dung qua AJAX vào `.noidung`. URL trang chính không đổi không có nghĩa là điều hướng thất bại.

## Confirmed — kết nối máy cá nhân

- [agent.status](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7349025119): Agent v0.6.6, scoped-browser-controls, self-update enabled.
- [browser.active](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7349038166): Chrome phản hồi snapshot; chưa phải màn hình Anco1.
- [browser.controls](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7349063692): thử phạm vi `http://localhost/anco1/` trả `TARGET_TAB_NOT_FOUND`. URL này là giả định kiểm tra, chưa xác nhận URL thực tế của bản test.
- Chưa click menu Anco1, chưa đọc grid Anco1 trực tiếp. Không đánh dấu nghiệm thu UI thành công.

## Gap và bước nghiệm thu

Bridge v0.6.6 nhận các điều khiển HTML phổ thông, jqGrid và selector ribbon đặc thù AncoTrading. Code `windows-ai-bridge/extension/background.js`, `collect` và `moduleUrl`, chưa nhận div/td menu Anco1 ở trên. Sau khi có tab test và xác nhận URL/DOM, bổ sung nhận diện chặt chẽ theo đúng handler, phạm vi trang, ID và vùng menu Anco1; không cho phép onclick tùy ý hoặc bỏ cơ chế pageToken. Kiểm thử selector, từ chối handler khác, và không ảnh hưởng AncoTrading. Chạy CI Windows/Linux và chỉ cập nhật stable-agent theo quy trình bridge đã có.

1. Xác minh tab Anco1 test đã mở và đăng nhập; dùng URL thực tế để khóa phạm vi lệnh.
2. Đọc controls, mở một nhóm menu và đọc lại để thấy các mục con; chọn mục chỉ đọc đã đối chiếu source.
3. Xác minh module hiển thị và tải xong; phân biệt click thành công với kết quả backend. Nếu có module con, đọc handler tương ứng trước khi bấm.
4. Kiểm thử filter, master/detail, selected-state và pager theo từng module; không suy rộng cơ chế multiselect/filter từ AncoTrading. Đọc source OnSelectRow và handler tải dữ liệu trước khi chọn dòng.
5. Không gửi mật khẩu, token, thông tin khách hàng hoặc giá trị dữ liệu nhạy cảm vào issue; không thao tác Lưu, Xóa, Hiệu lực, tạo phiếu hoặc sửa dữ liệu trong đợt khảo sát. Dùng chung Agent và launcher hiện có. Ghi kết quả live và bằng chứng vào tài liệu này.

Chỉ cập nhật tài liệu repository dev ở bước này. Không thay đổi code nghiệp vụ, Azure DevOps hay database. Không tuyên bố bridge đã hỗ trợ menu Anco1 khi chưa bổ sung/kiểm thử.

## Cập nhật live và bản sửa v0.6.7

- Chrome đã đăng nhập tại `http://localhost/anco1/MainPage.aspx`. [browser.active](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7349153458) trả 295 inputs, 115 tables (tổng DOM, không phải dữ liệu đang hiển thị).
- `browser.controls` trên v0.6.6 trả danh sách rỗng, xác nhận cần bộ nhận diện sidebar riêng.
- Bridge private [97a8469](https://github.com/ngocnhanvo/windows-ai-bridge/commit/97a846918592fa21c5352625ff90237615b98c3c) bổ sung hai mẫu điều hướng đã đối chiếu source, chỉ cho localhost/anco1/MainPage.aspx, xác thực ID, handler, URL nội bộ và pageToken. Không cho phép onclick tùy ý; giữ cơ chế AncoTrading. Kiểm thử giả lập nhóm cha, menu con, token cũ, URL ngoài phạm vi và handler sai.
- Public [CI](https://github.com/ngocnhanvo/windows-ai-bridge-actions/actions/runs/46908982982) đối chiếu 49/49 blob đúng. Chưa coi CI là nghiệm thu Chrome thật; cần cập nhật Agent rồi đọc và click controls trực tiếp.

## Nghiệm thu trực tiếp v0.6.7–v0.6.8 (2026-12-02)

- Agent tự cập nhật v0.6.7, Chrome nhận diện 12 menu nhóm. Click Dữ liệu gốc trả CONTROL_CLICKED, snapshot sau đó có 17 menu con. Click Đơn vị tính: `gridMD_00_DVTJQGS` có 42 DOM rows, 1 selected, multiselect no. Click dòng 2: dòng 1 bỏ chọn và dòng 2 được chọn. [Snapshot](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7349622745).
- v0.6.7 chỉ phát input/change khi fill; ô tìm kiếm `dvt_sp.ma_edi` không làm giảm số dòng. Đã kiểm tra `eman_ver3/js/Public_script/jquery.jqGrid.min.js`, filterToolbar với searchOnEnter:false dùng keydown và debounce 500ms. Bridge v0.6.8 [350e11c](https://github.com/ngocnhanvo/windows-ai-bridge/commit/350e11cf61c021507a5f9d7ebe1f3723fcc3bf61) phát thêm keydown không submit chỉ cho input text gs_ bên trong tr.ui-search-toolbar và .ui-jqgrid-hdiv trên localhost/anco1/MainPage.aspx. [CI](https://github.com/ngocnhanvo/windows-ai-bridge-actions/actions/runs/46910606548): Linux/Windows PASS, parity 49/49, stable-agent đã promote; [agent.status](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7349794286) v0.6.8.
- Live filter bằng chuỗi thử không khớp: 42 DOM rows -> 1 DOM row, 0 selected ([snapshot](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7349812777)); xóa filter -> 42 DOM rows, 1 selected ([snapshot](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7349846015)). Đã khôi phục bộ lọc; không diễn giải 1 DOM row là 1 bản ghi nghiệp vụ vì có thể là dòng placeholder.
- Đã xác nhận điều hướng, chọn dòng single-select, lọc một cột và xóa lọc trên UI thật. Chưa nghiệm thu master/detail nhiều grid, multiselect, filter nhiều cột hoặc tất cả module Anco1. Chưa đọc giá trị dữ liệu từng dòng. Không chỉnh sửa ứng dụng, nghiệp vụ, DB hoặc production.
