from pathlib import Path
import sys
root=Path(sys.argv[1])
s=(root/'eman_ver3/App_Code/vnnhan00000/API_SyncData_Execute.cs').read_text('utf-8-sig')
h=(root/'eman_ver3/Controller/JQGridModify/JQGridMD_00_PhieuYeuCauCapNhatHHModify.ashx').read_text('utf-8-sig')
j=(root/'eman_ver3/js/Module_script/MD_00_PhieuYeuCauCapNhatHH.js').read_text('utf-16')
act=h[h.index('public void CA_01_HieuLucCapNhatTT'):h.index('public void CA_01_NhanPhieuCapNhatTT')]
ui=j[j.index('//start CA_01_HieuLucCapNhatTT'):j.index('//end CA_01_HieuLucCapNhatTT')]
assert 'mode == "preflight"' in act and 'guardToken' in act,'missing preflight / single-use token'
assert 'StrictGuard' in s and 'GuardFail' in s,'missing strict mapping'
assert 'request.Timeout = 15000' in s and 'request.ReadWriteTimeout = 15000' in s,'unbounded API'
assert 'sp_getapplock' in act and 'sp_releaseapplock' in act,'missing SQL lock'
assert act.index('exec.MapData')<act.index('pyc.trangthai1 = Helper.HIEULUC')<act.index('db.SaveChanges()')<act.index('transaction.Commit()'),'unsafe apply ordering'
assert 'mode: \'preflight\'' in ui and 'guardToken' in ui and '.fail(' in ui and 'onprogress' in ui,'missing UI gate/monitor'
assert 'result.ok === true' in ui,'must only trust explicit preflight success'
print('source contract 7/7 PASS (not runtime)')
