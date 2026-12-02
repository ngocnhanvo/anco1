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

## Nghiệm thu hoàn tất phạm vi điều hướng và jqGrid — 2026-12-02

**Bridge cuối cùng:** v0.6.11, private [6b53bcc](https://github.com/ngocnhanvo/windows-ai-bridge/commit/6b53bcca53a1ed602ca7ca7900db8bfecb798e1d), [CI Windows/Linux PASS](https://github.com/ngocnhanvo/windows-ai-bridge-actions/actions/runs/46916249831), 49/49 blob parity, stable-agent promoted, [agent.status](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7350609717) xác nhận v0.6.11. Chỉ thao tác localhost test, không sửa nghiệp vụ/DB/production.

- **Master/Detail single-select** — Quản lý kinh doanh > Đơn hàng (Ancotrading): master `gridMD_00_DSDHJQGS` 50 dòng; đổi dòng 1 sang dòng 2, detail `gridMD_01_DDSDHJQGS` 9 -> 18 dòng. [Trước](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7350001091), [sau](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7350017107). Source: `MD_00_DSDHJQGS.aspx` onSelectRow -> load_detail; `JQGridver2.js` lấy selrow và triggerToolbar.
- **Tab detail** — Kế hoạch kinh doanh > Kế hoạch đặt hàng: click tab Vật tư cần, grid `gridMD_01_CDCDHJQGS` (Dòng hàng) chuyển thành `gridMD_01_KHVatTuSX`. [Trước](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7350102196), [sau](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7350132149). Source: `VNN_JQGridver2.cs` dựng anchor tabs và `load_detail`; handler tải ASPX bằng GET, không phải lệnh nghiệp vụ cùng tên.
- **Module nội bộ**: `Content.aspx` loadModule(e,d,c,q), `Controller/JQGridModify/JQGridMD_01_MDZModify.ashx` sinh span id=span_MD... ở .cl_td_module, cấp 0/1/2. v0.6.9 bổ sung mẫu handler chặt chẽ (local content ASPX, đúng id, level, không arbitrary onclick). Live click span Đơn vị tính (cấp hiện hành), đọc lại grid 42 dòng [evidence](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7350576026). Chưa nghiệm thu từng cấp 1/2 của tất cả menu.
- **Multiselect Master** — Kế hoạch kinh doanh > Yêu cầu sản xuất: `gridMD_00_KeHoachYeuCauSXTH`, `gridMD_01_KeHoachYCSXDH` cùng multi yes. Checkbox dòng 1 đã tích, tích thêm dòng 2: 1 -> 2 selected, Detail 8 -> 15 dòng; bỏ dòng 2 trở về 1 selected và 8 dòng. [Sau tích](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7350370901), [khôi phục](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7350399210). Source `MD_01_KeHoachYCSXDH.aspx` beforeRequest truyền cả id và ids từ master selarrrow; không suy rộng sang mọi module. v0.6.10 bổ sung checkbox trong suốt có id đúng jqGrid và ô/row/grid đang hiển thị (CSS `style.css` opacity:0, `GridFunction_Admin.js` checkbox_JQgrid/action_checkbox_JQgrid dùng selarrrow và class sel_checkbox_jqg); không mở quyền click điều khiển ẩn khác. CI PASS.
- **Filter AND** — Đơn vị tính `gridMD_00_DVTJQGS`: không lọc 42; mã EDI lọc C 12 ([snapshot](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7350460327)); thêm tên a 2 ([snapshot](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7350476165)); xóa điều kiện mã, còn tên a 6 ([snapshot](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7350491861)); xóa tên 42 ([snapshot](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7350507393)). Source jqGrid.min.js filterToolbar mặc định groupOp AND, JSON rules. Không đọc giá trị từng bản ghi.
- **Multiselect Detail độc lập** — v0.6.11 bỏ trùng checkbox trong ordinary, chia slot row/check luân phiên giữa tối đa 3 grid đầu, giữ giới hạn 50 controls. [Snapshot](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7350642202): có 3 checkbox master và 3 detail, không trùng. Tích checkbox Detail dòng 1: Detail 1 -> 2 selected, master giữ 1, detail giữ 14 dòng ([snapshot](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7350658076)). Gửi bỏ checkbox vừa tích để khôi phục; đối chiếu kết quả riêng sau lệnh.

**Giới hạn còn lại:** 50 controls/snapshot, không đọc dữ liệu row hoặc giá trị trường, chỉ sample tối đa 3 grid đang hiển thị và 6 row/6 checkbox; không nghiệm thu toàn bộ module, nút ghi dữ liệu, in/xuất file, hoặc production. Cơ chế chọn nhiều và quan hệ master/detail phụ thuộc từng module/quyền tài khoản. Khi có tác vụ mới phải đối chiếu source và snapshot hiện tại; không dùng điều khiển không được nhận diện hoặc token cũ.

Xác minh khôi phục Detail: 14 dòng, 1 selected; Master 1 selected.

## v0.6.12 — Phân trang jqGrid (2026-12-02)

- Bridge commit [27eb6cd](https://github.com/ngocnhanvo/windows-ai-bridge/commit/27eb6cd2ccf679320509632e1d54b4ea0c7d221a); [CI](https://github.com/ngocnhanvo/windows-ai-bridge-actions/actions/runs/46918788810) Linux/Windows 75/75 PASS mỗi hệ, 49/49 blob parity; stable-agent promoted. [Agent update](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7350951639) và [status v0.6.12](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7350955458).
- Source: `MD_00_DVTJQGS.aspx`, `MD_00_DSDHJQGS.aspx`, `jquery.jqGrid.min.js`: pager='#pager'+tengrid0, jqGrid tạo first/prev/next/last với ID chính xác. Bridge chỉ nhận hai grid đã duyệt trên localhost/anco1/MainPage.aspx, xác minh gbox/pager cùng grid, icon, số trang hợp lệ, loading/disabled và pageToken; không mở quyền navGrid tùy ý hoặc trả nội dung ô dữ liệu.
- Live Đơn hàng (Ancotrading): [ban đầu](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7351003747) page 1/22, master 50 dòng, chọn dòng 2, detail 18 dòng. [Sau Next](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7351020486) page 2/22, master 50 dòng, detail 1 dòng, first/prev/next/last xuất hiện. [Sau Prev](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7351036701) page 1/22, master tự chọn dòng 1, detail 9 dòng. [Khôi phục lựa chọn](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7351052167) page 1/22, master chọn dòng 2, detail 18 dòng và chọn dòng 1 như ban đầu. First/prev không xuất hiện tại trang đầu; Next/Last còn khả dụng.
- PASS live Next/Prev và khôi phục trạng thái tại module Đơn hàng; first/last được kiểm tra nhận diện/điều kiện qua test mô phỏng, chưa click live; Đơn vị tính chưa nghiệm thu pager live. Không suy rộng cho module khác. Chưa đọc giá trị ô, không gửi dữ liệu nghiệp vụ qua Issue; không đổi code nghiệp vụ, DB hoặc production. Giới hạn 50 controls/snapshot vẫn giữ.

## v0.6.12 — Nghiệm thu pager hoàn tất trong phạm vi hai grid (2026-12-02)

- Đơn hàng (Ancotrading), `gridMD_00_DSDHJQGS`: [ban đầu](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7351184286) page 1/22, master 50 dòng, chọn dòng 2, detail 18 dòng. [Last](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7351200002) page 22/22, master 23 dòng, chỉ còn first/prev; [First](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7351215374) page 1/22, master 50 dòng, chỉ còn next/last. [Khôi phục](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7351230871) master chọn dòng 2, detail 18 dòng như ban đầu. Kết hợp log Next/Prev trước: cả bốn hướng PASS live.
- Đơn vị tính, `gridMD_00_DVTJQGS`: [live snapshot](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7351261340) page 1/1, 42 dòng, không xuất hiện nút chuyển trang; PASS trường hợp một trang. Không thay đổi số dòng/trang hoặc dữ liệu để ép tạo thêm trang. Chưa có dữ liệu nhiều trang ở module này để nghiệm thu thao tác chuyển trang riêng.
- [Khôi phục module ban đầu](https://github.com/ngocnhanvo/windows-ai-bridge/issues/1#issuecomment-7351294720): Đơn hàng (Ancotrading), page 1/22, master dòng 2, detail 18 dòng chọn dòng 1.
- Kết luận: nghiệm thu pager v0.6.12 trong phạm vi hiện có hoàn tất. Không sửa thêm bridge, nghiệp vụ, DB hoặc production. Chỉ truyền metadata UI, không đọc hay gửi nội dung cell. Muốn đọc dữ liệu nghiệp vụ qua bridge cần quy định phạm vi cột, dữ liệu được phép truyền, lưu giữ, che dữ liệu nhạy cảm; không mặc định mở toàn bộ dữ liệu qua GitHub Issue. Các module ngoài hai grid nêu trên chưa được duyệt pager.
