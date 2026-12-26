//Add function at here (don't remove this line, please)

//start CA_01_TaoTienDeChoDLG
function CA_01_TaoTienDeChoDLG(tengrid, id_parent, ma_case, Form_infor, Model_infor, load_stt) {
    let masterId = $(`#${tengrid}`).jqGrid('getGridParam', 'selrow');

    $(`#${tengrid}`).jqGrid('getGridParam', 'selarrrow').toString();
    const key = `Đồng bộ dữ liệu`;
    let CLform_infor = new get_Forminfor(ma_case, Form_infor);
    let ma_module = tengrid.replace('grid', '');
    $('body').append(`
        <div id="dlg_gridSmall" title="${CLform_infor.tieude}">
		    <div class="dlg_content">
                <span>Nhập "${key}" vào ô bên dưới</span>
                <input id="taotiende" class="FormElement" style="width:100%; margin-top:6px;" value="" />
            </div>
	    </div>
    `);

    let $dlgGrid = $('#dlg_gridSmall');
    let $dlgGridContent = $dlgGrid.find('.dlg_content');
    $dlgGrid.dialog({
        modal: true,
        width: CLform_infor.dodai,
        height: CLform_infor.docao,
        open: function (event, ui) {
            Logo_Center(CLform_infor.logo, CLform_infor.canhgiua);
        },
        close: function () {
            $(this).dialog('destroy').remove();
        },
        buttons: [
            {
                id: 'btn-ok',
                text: 'Đồng ý',
                click: function () {
                    const chk = $('#taotiende').val();
                    if (chk != key) {
                        alert('Khóa đảm bảo thao tác không chính xác');
                        return;
                    }

                    let sec = 0;
                    let timeInter = setInterval(() => {
                        sec++;
                        $dlgGridContent.html(`Đang xử lý.. ${sec}s`);
                    }, 1000);

                    $('#btn-ok').button('option', 'disabled', true);
                    $('#btn-close').button('option', 'disabled', true);
                    $dlgGridContent.prepend('<div class="nhan_loading"></div>');
                    $.post(`Controller/JQGridModify/JQGridMD_00_PhieuYeuCauCapNhatHHModify.ashx?oper=CA_01_TaoTienDeChoDLG&ma_module=${ma_module}`,
                        { id: masterId }, function (result) {
                            $('#btn-close').button('option', 'disabled', false);
                            clearInterval(timeInter);
                            $dlgGridContent.append(result);
                            if (result.lastIndexOf('error') <= -1) {
                                $(`#${tengrid}`)[0].triggerToolbar();
                                Close_Form($dlgGrid, CLform_infor.dongform);
                            }
                        }).fail(function (xhr, status, error) {
                            clearInterval(timeInter);
                            let errorMessage = "Không thể kết nối đến máy chủ. Vui lòng kiểm tra lại đường truyền.";
                            if (xhr.status === 404) errorMessage = "Đường dẫn (URL) không tồn tại.";
                            if (xhr.status === 500) errorMessage = "Lỗi hệ thống từ phía Server (Internal Server Error).";
                            $(`#${name}`).find('#dialog-caution').html(errorMessage);
                            $('#btn-close').button('option', 'disabled', false);
                        });
                }
            },
            {
                id: 'btn-close',
                text: 'Thoát',
                click: function () {
                    $(this).dialog('destroy').remove();
                }
            }
        ]
    });
}
//end CA_01_TaoTienDeChoDLG

//start CA_01_HieuLucCapNhatTT
function CA_01_HieuLucCapNhatTT(tengrid, id_parent, ma_case, Form_infor, Model_infor, load_stt) {
    let masterId = $(`#${tengrid}`).jqGrid('getGridParam', 'selrow');
    if (!masterId) { alert('Chưa chọn phiếu cần hiệu lực'); return; }
    let CLform_infor = new get_Forminfor(ma_case, Form_infor);
    let ma_module = tengrid.replace('grid', '');
    let url = `Controller/JQGridModify/JQGridMD_00_PhieuYeuCauCapNhatHHModify.ashx?oper=CA_01_HieuLucCapNhatTT&ma_module=${encodeURIComponent(ma_module)}`;
    $('body').append(`<div id="dlg_gridSmall" title="${CLform_infor.tieude}"><div class="dlg_content">Kiểm tra dữ liệu trước khi Hiệu Lực. Chưa ghi dữ liệu.</div><div class="guard_elapsed"></div></div>`);
    let $dlgGrid = $('#dlg_gridSmall'), $content = $dlgGrid.find('.dlg_content'), $elapsed = $dlgGrid.find('.guard_elapsed');
    let guardToken = null, busy = false, applied = false, timer = null, start = 0, last = 0;
    function setBusy(value) {
        busy = value;
        $('#btn-ok').button('option', 'disabled', value || applied);
        $('#btn-close').button('option', 'disabled', value);
    }
    function finish() { clearInterval(timer); timer = null; setBusy(false); }
    function check() {
        guardToken = null;
        setBusy(true);
        $content.text('Đang kiểm tra phiếu, log và API; chưa ghi dữ liệu...');
        $.ajax({url: url, type: 'POST', dataType: 'json', timeout: 120000, data: {id: masterId, mode: 'preflight'}})
            .done(function (result) {
                if (result && result.ok === true && typeof result.token === 'string' && result.token && result.total > 0) {
                    guardToken = result.token;
                    $content.text('Kiểm tra đạt: ' + result.total + ' log; ' + result.sampleCount + ' mẫu API theo lô, lô chậm nhất ' + result.maxApiMs + ' ms. Ước tính riêng API ' + Math.ceil(result.estimatedApiMs / 60000) + ' phút (chưa tính SQL). Chỉ bấm Hiệu Lực khi sẵn sàng.');
                    $('#btn-ok').button('option', 'label', 'Hiệu Lực');
                    $('#btn-ok').button('option', 'icons', { primary: 'ui-icon-check' });
                    $('#btn-ok').button('option', 'icon', 'ui-icon-check');
                } else {
                    $content.text((result && result.message) || 'Kiểm tra không đạt hoặc phản hồi không hợp lệ. Chưa ghi dữ liệu.');
                }
                finish();
            }).fail(function () {
                $content.text('Không nhận được kết quả kiểm tra. Chưa gửi yêu cầu Hiệu Lực.');
                finish();
            });
    }
    function apply() {
        let token = guardToken;
        guardToken = null; applied = true; setBusy(true);
        start = last = Date.now();
        $content.text('Đang gửi yêu cầu Hiệu Lực; không bấm lại.');
        let offset = 0, partial = '', finalResult = null;
        function read(data, complete) {
            partial += data.substring(offset); offset = data.length;
            let lines = partial.split('\n'); partial = lines.pop();
            if (complete && partial) { lines.push(partial); partial = ''; }
            lines.forEach(function (line) {
                if (line.indexOf('ANCO_GUARD ') !== 0) return;
                let value;
                try { value = JSON.parse(line.substring(11)); } catch (e) { return; }
                if (value.kind === 'progress') {
                    last = Date.now();
                    $content.text(value.done + '/' + value.total + ' · ' + value.phase + ' · ' + value.message + ' · ' + value.runId);
                } else if (value.kind === 'final') finalResult = value;
            });
        }
        timer = setInterval(function () {
            let age = Math.floor((Date.now() - last) / 1000);
            $elapsed.text('Đã chạy ' + Math.floor((Date.now() - start) / 1000) + ' giây · Tiến độ cuối ' + age + ' giây trước' +
                (age > 60 ? '. Chưa nhận tiến độ; không bấm lại, cần kiểm tra server.' : ''));
        }, 1000);
        $.ajax({url: url, type: 'POST', dataType: 'text', timeout: 0, data: {id: masterId, mode: 'apply', guardToken: token},
            xhr: function () {
                let xhr = $.ajaxSettings.xhr();
                xhr.onprogress = function () { if (typeof xhr.responseText === 'string') read(xhr.responseText, false); };
                return xhr;
            }
        }).done(function (data) {
            read(data, true); finish();
            if (finalResult && finalResult.ok === true) {
                $content.text(finalResult.message);
                $(`#${tengrid}`)[0].triggerToolbar();
                Close_Form($dlgGrid, CLform_infor.dongform);
            } else {
                $content.text(finalResult && finalResult.message ? finalResult.message + ' (Mã: ' + finalResult.runId + ')' :
                    'Không nhận được xác nhận cuối từ server. Kiểm tra phiếu/DB trước khi thử lại.');
            }
        }).fail(function () {
            finish();
            $content.text('Mất kết nối hoặc lỗi HTTP; chưa xác định kết quả. Kiểm tra phiếu/DB trước khi thử lại.');
        });
    }
    $dlgGrid.dialog({
        modal: true, width: CLform_infor.dodai, height: CLform_infor.docao,
        open: function () { Logo_Center(CLform_infor.logo, CLform_infor.canhgiua); },
        beforeClose: function () { return !busy; },
        close: function () { clearInterval(timer); $(this).dialog('destroy').remove(); },
        buttons: [
            {id: 'btn-ok', text: 'Kiểm tra', click: function () { if (!busy && !applied) { if (guardToken) apply(); else check(); } }},
            {id: 'btn-close', text: 'Thoát', click: function () { if (!busy) $(this).dialog('close'); }}
        ]
    });
}

//end CA_01_HieuLucCapNhatTT

//start CA_01_NhanPhieuCapNhatTT
function CA_01_NhanPhieuCapNhatTT(tengrid, id_parent, ma_case, Form_infor, Model_infor, load_stt) {
    let masterId = $(`#${tengrid}`).jqGrid('getGridParam', 'selrow');
    if (!masterId) {
        alert('Chưa chọn phiếu cần xác nhận');
        return;
    }
    $(`#${tengrid}`).jqGrid('getGridParam', 'selarrrow').toString();

    let CLform_infor = new get_Forminfor(ma_case, Form_infor);
    let ma_module = tengrid.replace('grid', '');
    $('body').append(`
        <div id="dlg_gridSmall" title="${CLform_infor.tieude}">
		    <div class="dlg_content">Thực hiện chức năng này?</div>
	    </div>
    `);

    let $dlgGrid = $('#dlg_gridSmall');
    let $dlgGridContent = $dlgGrid.find('.dlg_content');
    $dlgGrid.dialog({
        modal: true,
        width: CLform_infor.dodai,
        height: CLform_infor.docao,
        open: function (event, ui) {
            Logo_Center(CLform_infor.logo, CLform_infor.canhgiua);
        },
        close: function () {
            $(this).dialog('destroy').remove();
        },
        buttons: [
            {
                id: 'btn-ok',
                text: 'Đồng ý',
                click: function () {
                    $('#btn-ok').button('option', 'disabled', true);
                    $dlgGridContent.prepend('<div class="nhan_loading"></div>');
                    $.post(`Controller/JQGridModify/JQGridMD_00_PhieuYeuCauCapNhatHHModify.ashx?oper=CA_01_NhanPhieuCapNhatTT&ma_module=${ma_module}`,
                        { id: masterId }, function (result) {
                            $dlgGridContent.html(result);
                            if (result.lastIndexOf('error') <= -1) {
                                $(`#${tengrid}`)[0].triggerToolbar();
                                Close_Form($dlgGrid, CLform_infor.dongform);
                            }
                        });
                }
            },
            {
                id: 'btn-close',
                text: 'Thoát',
                click: function () {
                    $(this).dialog('destroy').remove();
                }
            }
        ]
    });
}
//end CA_01_NhanPhieuCapNhatTT
