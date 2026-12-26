<%@ WebHandler Language="C#" Class="JQGridMD_00_PhieuYeuCauCapNhatHHModify" %>
using System;
using System.Data;
using System.Web;
using System.Linq;
using DataAcess;
using System.Collections.Generic;
using System.Data.Entity;

public class JQGridMD_00_PhieuYeuCauCapNhatHHModify : IHttpHandler, System.Web.SessionState.IRequiresSessionState
{
    public EntityContext db = new EntityContext();
    public EntityFunction entityFunc = new EntityFunction();
    User_TK userTK = null;

    public string oper = "vnn";
    public void ProcessRequest(HttpContext context)
    {
        // Read-only test readiness: confirms this handler and the guarded App_Code have compiled.
        // It exposes no credentials, records or configuration and never enters the activation case.
        if (context.Request.HttpMethod == "GET" && context.Request.QueryString["oper"] == "__ancoGuardReady" &&
            (context.Request.Url.Host == "local80.webnvn.com" || context.Request.Url.Host == "localhost" || context.Request.Url.Host == "127.0.0.1") &&
            string.Equals(context.Request.ApplicationPath.TrimEnd('/'), "/anco1", StringComparison.OrdinalIgnoreCase))
        {
            context.Response.ContentType = "application/json";
            context.Response.Cache.SetCacheability(HttpCacheability.NoCache);
            bool ready = typeof(vnnhan00000.API_SyncData_Execute).GetProperty("StrictGuard") != null;
            context.Response.Write(Newtonsoft.Json.JsonConvert.SerializeObject(new { ok = ready, guard = "anco1-test-20261225-v1" }));
            return;
        }
        if (Security.id_taikhoan(context) != "")
        {
            oper = context.Request.QueryString["oper"] == null ? context.Request.Form["oper"] : context.Request.QueryString["oper"];
            userTK = VNN_Function.get_user(Security.id_taikhoan(context), Security.id_vaitro(context), Security.id_phongban(context), db);
            db.Database.CommandTimeout = 180;
        }

        switch (oper)
        {
            case "add":
                this.add(context);
                break;
            case "edit":
                this.edit(context);
                break;
            case "del":
                this.del(context);
                break;
            case "CA_01_NhanPhieuCapNhatTT":
                this.CA_01_NhanPhieuCapNhatTT(context);
                break;
            case "CA_01_HieuLucCapNhatTT":
                this.CA_01_HieuLucCapNhatTT(context);
                break;
            case "CA_01_TaoTienDeChoDLG":
                this.CA_01_TaoTienDeChoDLG(context);
                break;
            case "xemthaydoi":
                this.xemthaydoi(context);
                break;
            default:
                break;
        }
    }

    public void xemthaydoi(HttpContext context)
    {
        string msp = context.Request.Form["msp"];
        string giamua = $"{Helper.DinhDanhHeThong}-GIAMUA";
        try
        {
            dynamic result1 = new
            {
                ma_sanpham = "",
                ten_kd = "",
                ma_kd = "",
                ten_cn = "",
                ma_cn = "",
                mota_tiengviet = "",
                mota_tienganh = "",
                l_cm = "",
                w_cm = "",
                h_cm = "",
                trongluong = "",
                dientich = "",
                thetich = "",
                ten_nnl = "",
                ten_hsc = "",
                chucnangsp = "",
                ngayxacnhan = "",
                hinhthucban = "",
                giaSP = ""
            };

            dynamic result2 = new
            {
                ma_donggoi = "",
                sl_inner = "",
                inner = "",
                l1 = "",
                w1 = "",
                h1 = "",
                sl_outer = "",
                outer = "",
                l2_mix = "",
                w2_mix = "",
                h2_mix = "",
                soluonggoi_ctn_20 = "",
                soluonggoi_ctn = "",
                soluonggoi_ctn_40hc = "",
                nxn_dg = "",
                mota = "",
                doigia_donggoi = "",
                tldg = "",
                cpdg = ""
            };
            var sp = db.md_sanpham.Where(s => s.ma_sanpham == msp).FirstOrDefault();
            if (sp != null)
            {
                var gia = (from a in db.md_banggia_ancotrading
                           join b in db.md_phienbangia_ancotrading on a.md_banggia_id equals b.md_banggia_id
                           join c in db.md_giasanpham_ancotrading on b.md_phienbangia_id equals c.md_phienbangia_id
                           where
                             c.md_sanpham_id == sp.md_sanpham_id &&
                             a.ten_banggia == giamua &&
                             b.ngay_hieuluc <= DateTime.Now
                           orderby b.ngay_hieuluc descending
                           select c).FirstOrDefault();
                var giaSP = gia == null ? -1 : gia.gia.GetValueOrDefault(0);
                var dgids = db.md_donggoisanpham_ancotrading
                    .Where(s => s.md_sanpham_id == sp.md_sanpham_id)
                    .Select(s => s.md_donggoi_id)
                    .ToList();

                var dgs = db.md_donggoi_ancotrading
                    .Where(s => dgids.Contains(s.md_donggoi_id))
                    .OrderBy(s => s.ma_donggoi)
                    .ToList();

                // Lấy toàn bộ đơn vị tính liên quan 1 lần,
                // tránh query DB riêng cho từng dòng đóng gói
                var dvtIds = dgs
                    .SelectMany(s => new[] { s.dvt_inner, s.dvt_outer })
                    .Where(s => s != null)
                    .Distinct()
                    .ToList();

                var dvts = db.md_donvitinh
                    .Where(s => dvtIds.Contains(s.md_donvitinh_id))
                    .ToDictionary(s => s.md_donvitinh_id, s => s.ten_dvt);

                var kd = db.md_kieudang_ancotrading.Where(s => s.md_kieudang_id == sp.md_kieudang_id).FirstOrDefault();
                string ma_kd = kd == null ? "" : kd.ma_kieudang;
                string ten_kd = kd == null ? "" : kd.ten_tv;
                var cn = db.md_chucnang_ancotrading.Where(s => s.md_chucnang_id == sp.md_chucnang_id).FirstOrDefault();
                string ma_cn = cn == null ? "" : cn.ma_chucnang;
                string ten_cn = cn == null ? "" : cn.ten_tv;
                var nnl = db.md_nhomnangluc_ancotrading.Where(s => s.md_nhomnangluc_id == sp.md_nhomnangluc_id2).FirstOrDefault();
                string ten_nnl = nnl == null ? "" : $"{nnl.hehang}({nnl.nhom})";
                var hsc = db.md_hscode_ancotrading.Where(s => s.md_hscode_id == sp.md_hscode_id).FirstOrDefault();
                string ten_hsc = hsc == null ? "" : hsc.hscode;
                result1 = new
                {
                    sp.ma_sanpham,
                    ten_kd,
                    ma_kd,
                    ten_cn,
                    ma_cn,
                    sp.mota_tiengviet,
                    sp.mota_tienganh,
                    sp.l_cm,
                    sp.w_cm,
                    sp.h_cm,
                    sp.trongluong,
                    sp.dientich,
                    sp.thetich,
                    ten_nnl,
                    ten_hsc,
                    sp.chucnangsp,
                    sp.ngayxacnhan,
                    sp.hinhthucban,
                    giaSP = giaSP.DropTrailingZeros()
                };

                result2 = new
                {
                    ma_donggoi = string.Join("\n",
                        dgs.Select(s => s.ma_donggoi ?? "")),

                    sl_inner = string.Join("\n",
                        dgs.Select(s =>
                        s.sl_inner == null ? "" : s.sl_inner.ToString()
                        + (s.dvt_inner != null && dvts.ContainsKey(s.dvt_inner)
                            ? " " + dvts[s.dvt_inner]
                            : "")
                    )),

                    l1 = string.Join("\n",
                        dgs.Select(s => (s.l1 == null ? "" : s.l1.ToString())
                        + (s.w1 == null ? "" : "x" + s.w1.ToString())
                        + (s.h1 == null ? "" : "x" + s.h1.ToString())
                    )),

                    sl_outer = string.Join("\n",
                        dgs.Select(s =>
                        s.sl_outer == null ? "" : s.sl_outer.ToString()
                        + (s.dvt_outer != null && dvts.ContainsKey(s.dvt_outer)
                            ? " " + dvts[s.dvt_outer]
                            : "")
                    )),

                    l2_mix = string.Join("\n",
                        dgs.Select(s => 
                        s.l2_mix == null ? "" : s.l2_mix.ToString()
                        + (s.w2_mix == null ? "" : "x" + s.w2_mix.ToString())
                        + (s.h2_mix == null ? "" : "x" + s.h2_mix.ToString())
                        )),

                    soluonggoi_ctn_20 = string.Join("\n",
                        dgs.Select(s => s.soluonggoi_ctn_20 == null ? "" : s.soluonggoi_ctn_20.ToString())),

                    soluonggoi_ctn = string.Join("\n",
                        dgs.Select(s => s.soluonggoi_ctn == null ? "" : s.soluonggoi_ctn.ToString())),

                    soluonggoi_ctn_40hc = string.Join("\n",
                        dgs.Select(s => s.soluonggoi_ctn_40hc == null ? "" : s.soluonggoi_ctn_40hc.ToString())),

                    nxn_dg = string.Join("\n",
                        dgs.Select(s => s.ngayxacnhan == null
                            ? ""
                            : s.ngayxacnhan.Value.ToString("dd/MM/yyyy"))),

                    mota = string.Join("\n",
                        dgs.Select(s => s.mota ?? "")),

                    doigia_donggoi = string.Join("\n",
                        dgs.Select(s => s.doigia_donggoi == null ? "" : s.doigia_donggoi.ToString())),

                    tldg = string.Join("\n",
                        dgs.Select(s => s.tldg == null ? "" : s.tldg.ToString())),

                    cpdg = string.Join("\n",
                        dgs.Select(s => s.cpdg == null ? "" : s.cpdg.ToString()))
                };
            }

            string link = $"{Helper.urlSync_ANCO}/Controllers/API_Data.ashx";
            string formData = $"";
            formData += $"oper=xemthaydoi";
            formData += $"&msp={msp}";
            formData += $"&ncc={Helper.DinhDanhHeThong}";
            string msgSP = VNN_VariablePublic.GetModule(link, formData);
            if (msgSP.Length <= 0)
            {
                throw new Exception("Lỗi kết nối với máy chủ ancotrading");
            }
            string result = msgSP.Substring(1);
            if (msgSP.StartsWith("0"))
            {
                throw new Exception(result);
            }
            dynamic dataAC = Newtonsoft.Json.JsonConvert.DeserializeObject<List<dynamic>>(result)[0];
            dynamic spAC = dataAC.sp;
            dynamic dgAC = dataAC.dg;

            var datas = new
            {
                data1 = new { sp = result1, dg = result2 },
                data2 = new { sp = spAC, dg = dgAC }
            };

            context.Response.Write(Newtonsoft.Json.JsonConvert.SerializeObject(datas));
        }
        catch (Exception ex)
        {
            context.Response.Write(ex.ToString());
        }
    }

    private EntityContext capnhatDB(EntityContext db)
    {
        db.Configuration.AutoDetectChangesEnabled = false;
        db.Configuration.ValidateOnSaveEnabled = false;
        db.Database.CommandTimeout = 180;
        db.SaveChanges();
        db.Configuration.AutoDetectChangesEnabled = true;
        db.Configuration.ValidateOnSaveEnabled = true;
        db.Dispose();
        return new EntityContext();
    }

    public void CA_01_TaoTienDeChoDLG(HttpContext context)
    {
        string msg = "";
        string id = context.Request.Form["id"];
        try
        {
            //Hàng hóa
            string link = $"{Helper.urlSync_ANCO}/Controllers/API_Data.ashx";
            string formData = $"";
            formData += $"oper=md_sanpham";
            formData += $"&ncc={Helper.DinhDanhHeThong}";
            string msgSP = VNN_VariablePublic.GetModule(link, formData);
            if (msgSP.Length <= 0)
            {
                msg = "Không kết nối được tới ancotrading";
                goto EndEventHandler;
            }
            string result = msgSP.Substring(1);
            if (msgSP.StartsWith("0"))
            {
                msg = result;
                goto EndEventHandler;
            }
            var spACTDs = Newtonsoft.Json.JsonConvert.DeserializeObject<List<md_sanpham>>(result);
            var allMaSPs = spACTDs.Select(x => x.ma_sanpham).Distinct().ToList();
            var allIdSPs = spACTDs.Select(x => x.md_sanpham_id).Distinct().ToList();
            var allCLs = allMaSPs.Select(s => s.Substring(0, 2)).ToList();
            var existingProducts = new List<md_sanpham>();
            int chunkSize = 200;
            for (int i = 0; i < allMaSPs.Count; i += chunkSize)
            {
                var chunk = allMaSPs.Skip(i).Take(chunkSize).ToList();
                var sps = db.md_sanpham
                               .Where(s => chunk.Contains(s.ma_sanpham))
                               .ToList();
                existingProducts.AddRange(sps);
            }

            var allDVTIds = spACTDs.Select(x => x.md_donvitinhsanpham_id).Distinct().ToList();
            var dvtDict = db.md_donvitinhsanpham
                .Where(s => allDVTIds.Contains(s.md_donvitinhsanpham_ancotrading_id))
                .ToDictionary(s => s.md_donvitinhsanpham_ancotrading_id);

            foreach (var spACTD in spACTDs)
            {
                var sp = existingProducts.Where(s => s.ma_sanpham == spACTD.ma_sanpham).FirstOrDefault();
                var add = sp == null;
                if (sp == null)
                {
                    sp = new md_sanpham();
                    sp.md_sanpham_id = Helper.getNewId();
                    sp.ma_sanpham = spACTD.ma_sanpham;
                    // Chi gan trang thai khi them san pham moi; khong thay doi trang thai san pham da co.
                    sp.trangthai = spACTD.trangthai;
                    sp.sanpham = true;
                }
                sp.md_sanpham_ancotrading_id = spACTD.md_sanpham_id;
                sp.md_cangbien_id = spACTD.md_cangbien_id;
                sp.md_kieudang_id = spACTD.md_kieudang_id;
                sp.md_chucnang_id = spACTD.md_chucnang_id;
                sp.md_chungloai_id = spACTD.md_chungloai_id;
                sp.md_hscode_id = spACTD.md_hscode_id;
                sp.md_nhomnangluc_id2 = spACTD.md_nhomnangluc_id;
                sp.md_phanloaihh_id = spACTD.md_phanloaihh_id;
                sp.md_phukien_id = spACTD.md_phukien_id;
                if (dvtDict.TryGetValue(spACTD.md_donvitinhsanpham_id, out var dvt))
                {
                    sp.md_donvitinhsanpham_id = dvt.md_donvitinhsanpham_id;
                }
                sp.ma_sanphamcu = spACTD.ma_sanphamcu;
                sp.mota_tiengviet = spACTD.mota_tiengviet;
                sp.mota_tienganh = spACTD.mota_tienganh;
                sp.ma_vach = spACTD.ma_vach;
                sp.chucnangsp = spACTD.chucnangsp;
                sp.hinhthucban = spACTD.hinhthucban;
                sp.h_cm = spACTD.h_cm;
                sp.h_inch = spACTD.h_inch;
                sp.l_cm = spACTD.l_cm;
                sp.l_inch = spACTD.l_inch;
                sp.w_cm = spACTD.w_cm;
                sp.w_inch = spACTD.w_inch;
                sp.ngayngunghd = spACTD.ngayngunghd;
                sp.ngayxacnhan = spACTD.ngayxacnhan;
                sp.thetich = spACTD.thetich;
                sp.trongluong = spACTD.trongluong;
                sp.dientich = spACTD.dientich;
                if (add)
                {
                    db.md_sanpham.Add(sp);
                    existingProducts.Add(sp);
                }
            }
            db = capnhatDB(db);
            //Chung loai
            formData = $"";
            formData += $"oper=md_chungloai";
            formData += $"&layhet=1";
            string msgCL = VNN_VariablePublic.GetModule(link, formData);
            if (msgCL.Length <= 0)
            {
                msg = "Không kết nối được tới ancotrading để lấy chủng loại";
                goto EndEventHandler;
            }
            result = msgCL.Substring(1);
            if (msgCL.StartsWith("0"))
            {
                msg = result;
                goto EndEventHandler;
            }
            var clACTDs = Newtonsoft.Json.JsonConvert.DeserializeObject<List<md_chungloai_ancotrading>>(result);
            if (clACTDs.Count > 0)
            {
                db.Database.ExecuteSqlCommand($"TRUNCATE TABLE {typeof(md_chungloai_ancotrading).Name}");
                foreach (var clACTD in clACTDs)
                    clACTD.md_chungloai_ancotrading_id = Helper.getNewId();
                db.md_chungloai_ancotrading.AddRange(clACTDs);
            }
            db = capnhatDB(db);
            //Chuc nang
            formData = $"";
            formData += $"oper=md_chucnang";
            formData += $"&layhet=1";
            string msgCN = VNN_VariablePublic.GetModule(link, formData);
            if (msgCN.Length <= 0)
            {
                msg = "Không kết nối được tới ancotrading để lấy chức năng";
                goto EndEventHandler;
            }
            result = msgCN.Substring(1);
            if (msgCN.StartsWith("0"))
            {
                msg = result;
                goto EndEventHandler;
            }
            var cnACTDs = Newtonsoft.Json.JsonConvert.DeserializeObject<List<md_chucnang_ancotrading>>(result);
            if (cnACTDs.Count > 0)
            {
                db.Database.ExecuteSqlCommand($"TRUNCATE TABLE {typeof(md_chucnang_ancotrading).Name}");
                foreach (var cnACTD in cnACTDs)
                    cnACTD.md_chucnang_ancotrading_id = Helper.getNewId();
                db.md_chucnang_ancotrading.AddRange(cnACTDs);
            }
            db = capnhatDB(db);
            //Nhom nang luc
            formData = $"";
            formData += $"oper=md_nhomnangluc";
            formData += $"&layhet=1";
            string msgNNL = VNN_VariablePublic.GetModule(link, formData);
            if (msgNNL.Length <= 0)
            {
                msg = "Không kết nối được tới ancotrading để lấy nhóm năng lực";
                goto EndEventHandler;
            }
            result = msgNNL.Substring(1);
            if (msgNNL.StartsWith("0"))
            {
                msg = result;
                goto EndEventHandler;
            }
            var nnlACTDs = Newtonsoft.Json.JsonConvert.DeserializeObject<List<md_nhomnangluc_ancotrading>>(result);
            if (nnlACTDs.Count > 0)
            {
                db.Database.ExecuteSqlCommand($"TRUNCATE TABLE {typeof(md_nhomnangluc_ancotrading).Name}");
                foreach (var nnlACTD in nnlACTDs)
                    nnlACTD.md_nhomnangluc_ancotrading_id = Helper.getNewId();
                db.md_nhomnangluc_ancotrading.AddRange(nnlACTDs);
            }
            db = capnhatDB(db);
            //Kieu dang
            formData = $"";
            formData += $"oper=md_kieudang";
            formData += $"&layhet=1";
            string msgKD = VNN_VariablePublic.GetModule(link, formData);
            if (msgKD.Length <= 0)
            {
                msg = "Không kết nối được tới ancotrading để lấy kiểu dáng";
                goto EndEventHandler;
            }
            result = msgKD.Substring(1);
            if (msgKD.StartsWith("0"))
            {
                msg = result;
                goto EndEventHandler;
            }
            var kdACTDs = Newtonsoft.Json.JsonConvert.DeserializeObject<List<md_kieudang_ancotrading>>(result);
            if (kdACTDs.Count > 0)
            {
                db.Database.ExecuteSqlCommand($"TRUNCATE TABLE {typeof(md_kieudang_ancotrading).Name}");
                foreach (var kdACTD in kdACTDs)
                    kdACTD.md_kieudang_ancotrading_id = Helper.getNewId();
                db.md_kieudang_ancotrading.AddRange(kdACTDs);
            }
            db = capnhatDB(db);
            //md_hscode
            formData = $"";
            formData += $"oper=md_hscode";
            formData += $"&layhet=1";
            string msgHSC = VNN_VariablePublic.GetModule(link, formData);
            if (msgHSC.Length <= 0)
            {
                msg = "Không kết nối được tới ancotrading để lấy hscode";
                goto EndEventHandler;
            }
            result = msgHSC.Substring(1);
            if (msgHSC.StartsWith("0"))
            {
                msg = result;
                goto EndEventHandler;
            }
            var hscACTDs = Newtonsoft.Json.JsonConvert.DeserializeObject<List<md_hscode_ancotrading>>(result);
            if (hscACTDs.Count > 0)
            {
                db.Database.ExecuteSqlCommand($"TRUNCATE TABLE {typeof(md_hscode_ancotrading).Name}");
                foreach (var hscACTD in hscACTDs)
                    hscACTD.md_hscode_ancotrading_id = Helper.getNewId();
                db.md_hscode_ancotrading.AddRange(hscACTDs);
            }
            db = capnhatDB(db);
            //md_donggoisanpham
            formData = $"";
            formData += $"oper=md_donggoisanpham";
            formData += $"&sanphams={string.Join(",", allIdSPs)}";
            string msgDGSP = VNN_VariablePublic.GetModule(link, formData);
            if (msgDGSP.Length <= 0)
            {
                msg = "Không kết nối được tới ancotrading để lấy đóng gói sản phẩm";
                goto EndEventHandler;
            }
            result = msgDGSP.Substring(1);
            if (msgDGSP.StartsWith("0"))
            {
                msg = result;
                goto EndEventHandler;
            }
            var dgspACTDs = Newtonsoft.Json.JsonConvert.DeserializeObject<List<md_donggoisanpham_ancotrading>>(result);
            if (dgspACTDs.Count > 0)
            {
                db.Database.ExecuteSqlCommand($"TRUNCATE TABLE {typeof(md_donggoisanpham_ancotrading).Name}");
                foreach (var dgspACTD in dgspACTDs)
                {
                    dgspACTD.md_donggoisanpham_ancotrading_id = Helper.getNewId();
                    var dgspM = existingProducts.Where(s => s.md_sanpham_ancotrading_id == dgspACTD.md_sanpham_id).FirstOrDefault();
                    if (dgspM != null)
                    {
                        dgspACTD.md_sanpham_id = dgspM.md_sanpham_id;
                        dgspACTD.ma_sanpham = dgspM.ma_sanpham;
                    }
                }
                db.md_donggoisanpham_ancotrading.AddRange(dgspACTDs);
            }
            db = capnhatDB(db);
            //md_donggoi
            string dgids = string.Join(",", dgspACTDs.Select(s => s.md_donggoi_id).Distinct().ToList());
            formData = $"";
            formData += $"oper=md_donggoi";
            formData += $"&donggois={string.Join(",", dgids)}";
            string msgDG = VNN_VariablePublic.GetModule(link, formData);
            if (msgDG.Length <= 0)
            {
                msg = "Không kết nối được tới ancotrading để lấy đóng gói";
                goto EndEventHandler;
            }
            result = msgDG.Substring(1);
            if (msgDG.StartsWith("0"))
            {
                msg = result;
                goto EndEventHandler;
            }
            var dgACTDs = Newtonsoft.Json.JsonConvert.DeserializeObject<List<md_donggoi_ancotrading>>(result);
            if (dgACTDs.Count > 0)
            {
                db.Database.ExecuteSqlCommand($"TRUNCATE TABLE {typeof(md_donggoi_ancotrading).Name}");
                foreach (var dgACTD in dgACTDs)
                    dgACTD.md_donggoi_ancotrading_id = Helper.getNewId();
                db.md_donggoi_ancotrading.AddRange(dgACTDs);
            }
            db = capnhatDB(db);
            //md_donvitinh
            formData = $"";
            formData += $"oper=md_donvitinh";
            formData += $"&layhet=1";
            string msgDVTDG = VNN_VariablePublic.GetModule(link, formData);
            if (msgDVTDG.Length <= 0)
            {
                msg = "Không kết nối được tới ancotrading để lấy đơn vị tính đóng gói";
                goto EndEventHandler;
            }
            result = msgDVTDG.Substring(1);
            if (msgDVTDG.StartsWith("0"))
            {
                msg = result;
                goto EndEventHandler;
            }
            var dvtACTDs = Newtonsoft.Json.JsonConvert.DeserializeObject<List<md_donvitinh>>(result);
            if (dvtACTDs.Count > 0)
            {
                db.Database.ExecuteSqlCommand($"TRUNCATE TABLE {typeof(md_donvitinh).Name}");
                db.md_donvitinh.AddRange(dvtACTDs);
            }
            db = capnhatDB(db);
            //Bảng giá
            formData = $"";
            formData += $"oper=md_banggia";
            formData += $"&ncc={Helper.DinhDanhHeThong}";
            string msgBG = VNN_VariablePublic.GetModule(link, formData);
            if (msgBG.Length <= 0)
            {
                msg = "Không kết nối được tới ancotrading để lấy bảng giá";
                goto EndEventHandler;
            }
            result = msgBG.Substring(1);
            if (msgBG.StartsWith("0"))
            {
                msg = result;
                goto EndEventHandler;
            }
            var bgACTDs = Newtonsoft.Json.JsonConvert.DeserializeObject<List<md_banggia_ancotrading>>(result);
            if (bgACTDs.Count > 0)
            {
                db.md_banggia_ancotrading.RemoveRange(db.md_banggia_ancotrading.ToList());
                foreach (var bgACTD in bgACTDs)
                {
                    bgACTD.md_banggia_ancotrading_id = Helper.getNewId();
                    var dongtien = db.md_dongtien.Where(s => s.md_dongtien_ancotrading_id == bgACTD.md_dongtien_id).FirstOrDefault();
                    if (dongtien != null)
                    {
                        bgACTD.md_dongtien_id = dongtien.md_dongtien_id;
                        bgACTD.ma_iso = dongtien.ma_iso;
                    }
                }
                db.md_banggia_ancotrading.AddRange(bgACTDs);
            }
            db = capnhatDB(db);
            //Phiên Bản Giá
            var bgids = bgACTDs.Select(s => s.md_banggia_id).Distinct().ToList();
            formData = $"";
            formData += $"oper=md_phienbangia";
            formData += $"&banggias={string.Join(",", bgids)}";
            string msgPBG = VNN_VariablePublic.GetModule(link, formData);
            if (msgPBG.Length <= 0)
            {
                msg = "Không kết nối được tới ancotrading để lấy phiên bản giá";
                goto EndEventHandler;
            }
            result = msgPBG.Substring(1);
            if (msgPBG.StartsWith("0"))
            {
                msg = result;
                goto EndEventHandler;
            }
            var pbgACTDs = Newtonsoft.Json.JsonConvert.DeserializeObject<List<md_phienbangia_ancotrading>>(result);
            if (pbgACTDs.Count > 0)
            {
                db.md_phienbangia_ancotrading.RemoveRange(db.md_phienbangia_ancotrading.ToList());
                foreach (var pbgACTD in pbgACTDs)
                    pbgACTD.md_phienbangia_ancotrading_id = Helper.getNewId();
                db.md_phienbangia_ancotrading.AddRange(pbgACTDs);
            }
            db = capnhatDB(db);
            //Giá sản phẩm
            var pbgids = pbgACTDs.Select(s => s.md_phienbangia_id).Distinct().ToList();
            formData = $"";
            formData += $"oper=md_giasanpham";
            formData += $"&phienbangias={string.Join(",", pbgids)}";
            string msgGSP = VNN_VariablePublic.GetModule(link, formData);
            if (msgGSP.Length <= 0)
            {
                msg = "Không kết nối được tới ancotrading để lấy giá sản phẩm";
                goto EndEventHandler;
            }
            result = msgGSP.Substring(1);
            if (msgGSP.StartsWith("0"))
            {
                msg = result;
                goto EndEventHandler;
            }
            var gspACTDs = Newtonsoft.Json.JsonConvert.DeserializeObject<List<md_giasanpham_ancotrading>>(result);
            if (gspACTDs.Count > 0)
            {
                db.Database.ExecuteSqlCommand($"TRUNCATE TABLE {typeof(md_giasanpham_ancotrading).Name}");
                foreach (var gspACTD in gspACTDs)
                {
                    gspACTD.md_giasanpham_ancotrading_id = Helper.getNewId();
                    var gspM = existingProducts.Where(s => s.md_sanpham_ancotrading_id == gspACTD.md_sanpham_id).FirstOrDefault();
                    if (gspM != null)
                    {
                        gspACTD.md_sanpham_id = gspM.md_sanpham_id;
                        gspACTD.ma_sanpham = gspM.ma_sanpham;
                    }
                }
                db.md_giasanpham_ancotrading.AddRange(gspACTDs);
            }
            db = capnhatDB(db);
            //Hàng hóa độc quyền
            formData = $"";
            formData += $"oper=md_hanghoadocquyen";
            formData += $"&sanphams={string.Join(",", allIdSPs)}";
            string msgHHDQ = VNN_VariablePublic.GetModule(link, formData);
            if (msgHHDQ.Length <= 0)
            {
                msg = "Không kết nối được tới ancotrading để lấy hàng hóa độc quyền";
                goto EndEventHandler;
            }
            result = msgHHDQ.Substring(1);
            if (msgHHDQ.StartsWith("0"))
            {
                msg = result;
                goto EndEventHandler;
            }
            var hhdqACTDs = Newtonsoft.Json.JsonConvert.DeserializeObject<List<md_hanghoadocquyen_ancotrading>>(result);
            if (hhdqACTDs.Count > 0)
            {
                db.Database.ExecuteSqlCommand($"TRUNCATE TABLE {typeof(md_hanghoadocquyen_ancotrading).Name}");
                foreach (var hhdqACTD in hhdqACTDs)
                {
                    hhdqACTD.md_hanghoadocquyen_ancotrading_id = Helper.getNewId();
                    var gspM = existingProducts.Where(s => s.md_sanpham_ancotrading_id == hhdqACTD.md_sanpham_id).FirstOrDefault();
                    if (gspM != null)
                    {
                        hhdqACTD.md_sanpham_id = gspM.md_sanpham_id;
                        hhdqACTD.ma_sanpham = gspM.ma_sanpham;
                    }
                }
                db.md_hanghoadocquyen_ancotrading.AddRange(hhdqACTDs);
            }
            db = capnhatDB(db);
            //Đề tài
            formData = $"";
            formData += $"oper=md_detai";
            formData += $"&layhet=1";
            string msgDetai = VNN_VariablePublic.GetModule(link, formData);
            if (msgDetai.Length <= 0)
            {
                msg = "Không kết nối được tới ancotrading để lấy đề tài";
                goto EndEventHandler;
            }
            result = msgDetai.Substring(1);
            if (msgDetai.StartsWith("0"))
            {
                msg = result;
                goto EndEventHandler;
            }
            var detaiACTDs = Newtonsoft.Json.JsonConvert.DeserializeObject<List<md_detai_ancotrading>>(result);
            if (detaiACTDs.Count > 0)
            {
                db.Database.ExecuteSqlCommand($"TRUNCATE TABLE {typeof(md_detai_ancotrading).Name}");
                foreach (var detaiACTD in detaiACTDs)
                {
                    detaiACTD.md_detai_ancotrading_id = Helper.getNewId();
                }
                db.md_detai_ancotrading.AddRange(detaiACTDs);
            }
            db = capnhatDB(db);
            //Màu sắc
            formData = $"";
            formData += $"oper=md_mausac";
            formData += $"&layhet=1";
            string msgMausac = VNN_VariablePublic.GetModule(link, formData);
            if (msgMausac.Length <= 0)
            {
                msg = "Không kết nối được tới ancotrading để lấy màu sắc";
                goto EndEventHandler;
            }
            result = msgMausac.Substring(1);
            if (msgMausac.StartsWith("0"))
            {
                msg = result;
                goto EndEventHandler;
            }
            var mausacACTDs = Newtonsoft.Json.JsonConvert.DeserializeObject<List<md_mausac_ancotrading>>(result);
            if (mausacACTDs.Count > 0)
            {
                db.Database.ExecuteSqlCommand($"TRUNCATE TABLE {typeof(md_mausac_ancotrading).Name}");
                foreach (var mausacACTD in mausacACTDs)
                {
                    mausacACTD.md_mausac_ancotrading_id = Helper.getNewId();
                }
                db.md_mausac_ancotrading.AddRange(mausacACTDs);
            }
            db = capnhatDB(db);
            //Khách hàng
            var dtkdIds = hhdqACTDs.Select(s => s.md_doitackinhdoanh_id).Distinct().ToList();
            formData = $"";
            formData += $"oper=md_doitackinhdoanh";
            formData += $"&doitackinhdoanhs={string.Join(",", dtkdIds)}";
            string msgKH = VNN_VariablePublic.GetModule(link, formData);
            if (msgKH.Length <= 0)
            {
                msg = "Không kết nối được tới ancotrading để lấy màu sắc";
                goto EndEventHandler;
            }
            result = msgKH.Substring(1);
            if (msgKH.StartsWith("0"))
            {
                msg = result;
                goto EndEventHandler;
            }
            var khACTDs = Newtonsoft.Json.JsonConvert.DeserializeObject<List<md_doitackinhdoanh_ancotrading>>(result);
            if (khACTDs.Count > 0)
            {
                db.Database.ExecuteSqlCommand($"TRUNCATE TABLE {typeof(md_doitackinhdoanh_ancotrading).Name}");
                foreach (var khACTD in khACTDs)
                {
                    khACTD.md_doitackinhdoanh_ancotrading_id = Helper.getNewId();
                }
                db.md_doitackinhdoanh_ancotrading.AddRange(khACTDs);
            }
            db = capnhatDB(db);
            VNN_Function.loaddulieu_Auto(db, "");
            db.Dispose();
        }
        catch (Exception ex)
        {
            msg = ex.ToString();
            db.Dispose();
        }

    EndEventHandler:;

        if (msg.Length <= 0)
        {
            msg = $@"<div class='nhan-thanhcong'>Đồng bộ dữ liệu gốc thành công</div>";
        }
        else
        {
            msg = $@"<div class='nhan-loi' error>{msg}</div>";
        }
        context.Response.Write(msg);
    }

    // Test-only guard: the unguarded production case is not deployed from this branch.
    private const string ActivationGuardSession = "ANCO1_ActivationGuard_v1";
    private List<md_phieuthongtinsanpham_log_ancotrading> ActivationGuardLogs(string id)
    {
        return db.md_phieuthongtinsanpham_log_ancotrading.AsNoTracking()
            .Where(s => s.md_phieuthongtinsanpham_id == id)
            .OrderBy(s => s.ngaytao).ThenBy(s => s.ad_log_id).ToList();
    }

    private string ActivationGuardFingerprint(List<md_phieuthongtinsanpham_log_ancotrading> logs)
    {
        var json = Newtonsoft.Json.JsonConvert.SerializeObject(logs.Select(s => new { s.ad_log_id, s.table, s.hanhdong, s.id_lienket, s.ngaytao }));
        using (var sha = System.Security.Cryptography.SHA256.Create())
            return Convert.ToBase64String(sha.ComputeHash(System.Text.Encoding.UTF8.GetBytes(json)));
    }

    private void ActivationGuardValidateLogs(List<md_phieuthongtinsanpham_log_ancotrading> logs)
    {
        if (logs.Count == 0) throw new InvalidOperationException("Phiếu không có log để xử lý.");
        var entityNames = new HashSet<string>(db.GetType().GetProperties()
            .Where(p => p.PropertyType.IsGenericType && p.PropertyType.GetGenericTypeDefinition() == typeof(System.Data.Entity.DbSet<>))
            .Select(p => p.PropertyType.GetGenericArguments()[0].Name));
        var ids = new HashSet<string>();
        foreach (var log in logs)
        {
            string dest = log.table == typeof(md_sanpham).Name ? log.table : log.table + "_ancotrading";
            if (string.IsNullOrWhiteSpace(log.ad_log_id) || !ids.Add(log.ad_log_id) ||
                !entityNames.Contains(dest) ||
                (log.hanhdong != "add" && log.hanhdong != "edit" && log.hanhdong != "del") ||
                (log.hanhdong == "del" && string.IsNullOrWhiteSpace(log.id_lienket)))
                throw new InvalidOperationException("Log thiếu hoặc không hợp lệ: " + log.ad_log_id);
        }
    }

    private void ActivationGuardWrite(HttpContext context, object data, bool stream)
    {
        var json = Newtonsoft.Json.JsonConvert.SerializeObject(data);
        context.Response.Write(stream ? "ANCO_GUARD " + json + "\n" : json);
        if (stream) context.Response.Flush();
    }

    public void CA_01_HieuLucCapNhatTT(HttpContext context)
    {
        string id = context.Request.Form["id"];
        string mode = context.Request.Form["mode"];
        bool preflight = mode == "preflight";
        context.Response.ContentType = preflight ? "application/json" : "text/plain";
        context.Response.ContentEncoding = System.Text.Encoding.UTF8;
        context.Response.Cache.SetCacheability(HttpCacheability.NoCache);
        context.Response.BufferOutput = preflight;
        string runId = Guid.NewGuid().ToString("N");
        string logPath = null;
        bool lockHeld = false, commitAttempted = false, committed = false;
        string lockName = "ANCO1:ActivationGuard:" + id;
        string phase = "initial";
        Action<string> audit = message =>
        {
            if (logPath != null)
                System.IO.File.AppendAllText(logPath, DateTime.UtcNow.ToString("o") + " " + message.Replace("\r", " ").Replace("\n", " ") + Environment.NewLine);
        };
        try
        {
            if (userTK == null || context.Request.HttpMethod != "POST" || string.IsNullOrWhiteSpace(id))
                throw new InvalidOperationException("Yêu cầu hoặc tài khoản không hợp lệ.");
            string host = context.Request.Url.Host.ToLowerInvariant();
            if ((host != "local80.webnvn.com" && host != "localhost" && host != "127.0.0.1") ||
                !string.Equals(context.Request.ApplicationPath.TrimEnd('/'), "/anco1", StringComparison.OrdinalIgnoreCase))
                throw new InvalidOperationException("Chốt chẩn đoán chỉ cho phép ANCO1 test.");
            if (!preflight && mode != "apply") throw new InvalidOperationException("Cần kiểm tra trước khi Hiệu Lực.");
            db.Database.CommandTimeout = 30;
            context.Server.ScriptTimeout = 2100;
            var folder = context.Server.MapPath("~/App_Data/activation-guard");
            System.IO.Directory.CreateDirectory(folder);
            logPath = System.IO.Path.Combine(folder, runId + ".log");
            audit("START " + mode + " voucher=" + id);
            phase = "read-voucher";

            if (!preflight)
            {
                // SQL application lock is session-owned and released in finally; no DB transaction during remote API calls.
                db.Database.Connection.Open();
                int rc = db.Database.SqlQuery<int>(
                    "DECLARE @r int; EXEC @r = sys.sp_getapplock @Resource=@p0, @LockMode='Exclusive', @LockOwner='Session', @LockTimeout=0; SELECT @r;", lockName).Single();
                if (rc < 0) throw new InvalidOperationException("Phiếu đang được xử lý ở phiên khác.");
                lockHeld = true;
            }
            var pyc = db.md_phieuthongtinsanpham_ancotrading.Where(s => s.md_phieuthongtinsanpham_id == id).FirstOrDefault();
            if (pyc == null)
                throw new InvalidOperationException("Không tìm thấy phiếu.");
            if (pyc.trangthai1 == Helper.DAGUI)
                throw new InvalidOperationException("Phiếu đang ở trạng thái Chưa Nhận. Vui lòng Nhận phiếu trước khi Hiệu Lực.");
            if (pyc.trangthai1 == Helper.HIEULUC)
                throw new InvalidOperationException("Phiếu đã Hiệu Lực. Không thể Hiệu Lực lại.");
            if (pyc.trangthai1 != Helper.DANHAN)
                throw new InvalidOperationException("Phiếu chưa ở trạng thái Đã Nhận. Không thể Hiệu Lực.");

            phase = "read-logs";
            var logs = ActivationGuardLogs(id);
            ActivationGuardValidateLogs(logs);
            string fingerprint = ActivationGuardFingerprint(logs);
            var exec = new vnnhan00000.API_SyncData_Execute(logs, id, false) { StrictGuard = true };

            if (preflight)
            {
                context.Session.Remove(ActivationGuardSession);
                phase = "sample-api";
                var samples = logs.Where(s => s.hanhdong != "del").ToList();
                int width = vnnhan00000.GuardedDetailWindow.WindowSize;
                int last = Math.Max(0, samples.Count - width);
                var positions = new[] { 0, last / 3, last * 2 / 3, last }.Distinct();
                var times = new List<long>();
                var warmRates = new List<double>();
                int sampleCount = 0;
                long coldMs = 0;
                foreach (int i in positions)
                {
                    var ids = samples.Skip(i).Take(width).Select(x => x.ad_log_id).ToList();
                    if (ids.Count == 0) continue;
                    long elapsed = exec.GuardedMeasureWindow(ids, context);
                    times.Add(elapsed);
                    sampleCount += ids.Count;
                    if (i == 0) coldMs = elapsed;
                    else warmRates.Add((double)elapsed / ids.Count);
                    audit("SAMPLE_WINDOW start=" + i + " count=" + ids.Count + " ms=" + elapsed);
                }
                // Account for cold startup separately, use the slowest subsequent real window,
                // add 20% margin plus reserve at least five minutes for mapping and SQL.
                long estimatedApiMs = samples.Count <= width ? coldMs : coldMs +
                    (long)Math.Ceiling(warmRates.Max() * (samples.Count - width) * 1.20);
                // Test baseline: actual 10,121-log map and SQL transaction took ~16 minutes.
                // Keep a conservative scaled local-processing reserve rather than an optimistic fixed five minutes.
                long measuredLocalReserveMs = Math.Max(300000L, logs.Count * 100L);
                audit("SAMPLE_PROJECTION api_ms=" + estimatedApiMs + " reserve_ms=" + measuredLocalReserveMs);
                if (estimatedApiMs + measuredLocalReserveMs >= 1800000L)
                    throw new InvalidOperationException("Ước tính API theo lô và dự phòng xử lý vượt 30 phút (" + ((estimatedApiMs + measuredLocalReserveMs) / 60000) + " phút). Không cho Hiệu Lực; cần tối ưu hoặc chia lô.");
                // Read-only proof that EF's synchronous command logger can emit a heartbeat during SaveChanges.
                var priorLog = db.Database.Log;
                int sqlProbeCallbacks = 0;
                try
                {
                    db.Database.Log = message => { sqlProbeCallbacks++; };
                    if (db.Database.SqlQuery<int>("SELECT CAST(1 AS INT)").Single() != 1)
                        throw new InvalidOperationException("SQL heartbeat probe failed.");
                }
                finally { db.Database.Log = priorLog; }
                if (sqlProbeCallbacks == 0)
                    throw new InvalidOperationException("SQL heartbeat callback unavailable.");
                audit("SQL_HEARTBEAT_PROBE callbacks=" + sqlProbeCallbacks);
                string token = Guid.NewGuid().ToString("N");
                context.Session[ActivationGuardSession] = new[] { id, fingerprint, token, DateTime.UtcNow.AddMinutes(10).Ticks.ToString() };
                audit("PREFLIGHT_OK total=" + logs.Count + " samples=" + sampleCount);
                ActivationGuardWrite(context, new { ok = true, token, total = logs.Count, sampleCount = sampleCount, maxApiMs = times.Count == 0 ? 0L : times.Max(), estimatedApiMs, runId }, false);
                return;
            }

            phase = "validate-token";
            string guardToken = context.Request.Form["guardToken"];
            var saved = context.Session[ActivationGuardSession] as string[];
            context.Session.Remove(ActivationGuardSession);
            long expiry;
            if (saved == null || saved.Length != 4 || !long.TryParse(saved[3], out expiry) ||
                DateTime.UtcNow.Ticks > expiry || saved[0] != id || saved[1] != fingerprint || saved[2] != guardToken)
                throw new InvalidOperationException("Kiểm tra trước chưa đạt, hết hạn hoặc log đã thay đổi. Hãy kiểm tra lại.");

            phase = "map";
            var clock = System.Diagnostics.Stopwatch.StartNew();
            long lastProgress = -10000;
            exec.GuardProgress = (done, total, label) =>
            {
                if (done == 0 || done == total || clock.ElapsedMilliseconds - lastProgress >= 5000)
                {
                    lastProgress = clock.ElapsedMilliseconds;
                    audit("MAP " + done + "/" + total + " " + label);
                    ActivationGuardWrite(context, new { kind = "progress", phase = "map", done, total, message = label, runId }, true);
                }
            };
            ActivationGuardWrite(context, new { kind = "progress", phase, done = 0, total = logs.Count, message = "Bắt đầu đọc log; chưa ghi DB.", runId }, true);
            // EF6 Entry/Attach/Local may call DetectChanges per row and property.
            // MapData explicitly sets entity states and IsModified; preserve those choices.
            bool updated;
            bool previousAutoDetect = db.Configuration.AutoDetectChangesEnabled;
            try
            {
                db.Configuration.AutoDetectChangesEnabled = false;
                updated = exec.MapData(context, db);
            }
            finally
            {
                db.Configuration.AutoDetectChangesEnabled = previousAutoDetect;
            }
            // Perform the normal full detect once before the existing transaction.
            db.ChangeTracker.DetectChanges();
            var tracked = db.ChangeTracker.Entries().GroupBy(e => e.State)
                .Select(g => g.Key.ToString() + "=" + g.Count()).ToArray();
            audit("MAP_TRACKED " + string.Join(";", tracked) + "; map_ms=" + clock.ElapsedMilliseconds);
            audit("MAP_RESULT processed=" + exec.GuardProcessed + "; legacy_missing_product_skips=" + exec.GuardSkippedMissingProducts + "; missing_product_link_skips=" + exec.GuardSkippedMissingProductLinks + "; identical_packaging_add_skips=" + exec.GuardSkippedIdenticalPackagingAdds + "; missing_codes=" + string.Join(",", exec.GuardMissingProductLinkCodes.Distinct()));
            if (!updated || exec.GuardProcessed != logs.Count)
                throw new InvalidOperationException("Chưa xử lý đầy đủ log.");
            exec.GuardCheckpoint(context);
            // Recheck snapshot directly from DB before writing any row.
            if (ActivationGuardFingerprint(ActivationGuardLogs(id)) != fingerprint)
                throw new InvalidOperationException("Log đã thay đổi trong lúc xử lý. Dừng trước khi ghi.");
            phase = "save";
            audit("SAVE_START total=" + logs.Count);
            ActivationGuardWrite(context, new { kind = "progress", phase, done = logs.Count, total = logs.Count, message = "Đang ghi transaction SQL; không chạy lại.", runId }, true);
            using (var transaction = db.Database.BeginTransaction(IsolationLevel.Serializable))
            {
                if (ActivationGuardFingerprint(ActivationGuardLogs(id)) != fingerprint)
                    throw new InvalidOperationException("Log đã thay đổi trước transaction.");
                var current = db.md_phieuthongtinsanpham_ancotrading.AsNoTracking()
                    .Where(s => s.md_phieuthongtinsanpham_id == id).FirstOrDefault();
                if (current == null || current.trangthai1 != Helper.DANHAN)
                    throw new InvalidOperationException("Trạng thái phiếu đã thay đổi trước khi ghi.");
                pyc.trangthai1 = Helper.HIEULUC;
                pyc.ngayapdung = DateTime.Now;
                // Synchronous EF command logging: stream a heartbeat while the original transaction writes.
                // Never print SQL text or values. No concurrent DbContext or HttpResponse access.
                var priorSqlLog = db.Database.Log;
                var sqlClock = System.Diagnostics.Stopwatch.StartNew();
                long sqlLastHeartbeat = -10000L;
                try
                {
                    db.Database.Log = message =>
                    {
                        if (priorSqlLog != null) priorSqlLog(message);
                        long elapsed = sqlClock.ElapsedMilliseconds;
                        if (elapsed - sqlLastHeartbeat < 5000L) return;
                        sqlLastHeartbeat = elapsed;
                        try
                        {
                            exec.GuardCheckpoint(context);
                        }
                        catch (Exception guardError)
                        {
                            audit("SQL_HEARTBEAT_GUARD_ERROR " + guardError.GetType().Name + ";connected=" + context.Response.IsClientConnected);
                            throw;
                        }
                        audit("SQL_HEARTBEAT elapsed_ms=" + elapsed);
                        try
                        {
                            ActivationGuardWrite(context, new { kind = "progress", phase = "save", done = logs.Count, total = logs.Count, message = "SQL transaction: processing, not committed.", runId }, true);
                        }
                        catch (Exception streamError)
                        {
                            audit("SQL_HEARTBEAT_STREAM_ERROR " + streamError.GetType().Name);
                            throw;
                        }
                    };
                    audit("SQL_SAVE_ENTER");
                    db.SaveChanges();
                    audit("SQL_SAVE_RETURN elapsed_ms=" + sqlClock.ElapsedMilliseconds);
                }
                finally { db.Database.Log = priorSqlLog; }
                exec.GuardCheckpoint(context);
                phase = "commit";
                audit("COMMIT_START");
                commitAttempted = true;
                transaction.Commit();
                committed = true;
            }
            phase = "refresh";
            audit("COMMIT_OK");
            string warning = exec.GuardSkippedMissingProductLinks > 0 ? " Bỏ qua " + exec.GuardSkippedMissingProductLinks + " liên kết do mã sản phẩm chưa có và phiếu không có log Add: " + string.Join(", ", exec.GuardMissingProductLinkCodes.Distinct()) + "." : "";
            try { VNN_Function.ADUpdateSelect_Auto(context, db, null); }
            catch (Exception ex) { warning += " Đã ghi DB nhưng lỗi làm mới danh mục: " + ex.GetType().Name; audit("REFRESH_ERROR " + ex.GetType().Name); }
            ActivationGuardWrite(context, new { kind = "final", ok = true, total = logs.Count, runId, message = "Hiệu lực phiếu thành công." + warning }, true);
        }
        catch (Exception ex)
        {
            // Do not disclose credentials or raw stack traces in the client; include stage and run ID.
            string detail = ex is InvalidOperationException || ex is TimeoutException ? ex.Message : ex.GetType().Name;
            // Diagnostic metadata only: no SQL text, parameter values or raw inner messages.
            try
            {
                for (Exception cause = ex; cause != null; cause = cause.InnerException)
                {
                    var sqlCause = cause as System.Data.SqlClient.SqlException;
                    if (sqlCause != null)
                        foreach (System.Data.SqlClient.SqlError err in sqlCause.Errors)
                            audit("SQL_ERROR number=" + err.Number + ";state=" + err.State + ";class=" + err.Class + ";line=" + err.LineNumber);
                    audit("ERROR_CAUSE type=" + cause.GetType().FullName + ";hresult=" + cause.HResult);
                }
                audit("ERROR " + phase + " " + ex.GetType().Name + " " + detail);
            }
            catch { }
            string outcome = committed ? "Đã commit, lỗi sau commit; kiểm tra phiếu, không chạy lại." :
                commitAttempted ? "Chưa xác định được kết quả commit; đối chiếu DB trước khi chạy lại." :
                "Dừng trước commit; chưa xác nhận Hiệu Lực.";
            if (preflight) context.Session.Remove(ActivationGuardSession);
            try { ActivationGuardWrite(context, new { kind = "final", ok = false, phase, runId, message = preflight && phase == "read-voucher" ? detail : outcome + " " + detail }, !preflight); } catch { }
        }
        finally
        {
            if (lockHeld)
            {
                try { db.Database.ExecuteSqlCommand("EXEC sys.sp_releaseapplock @Resource=@p0, @LockOwner='Session';", lockName); } catch { }
            }
            if (db.Database.Connection.State != ConnectionState.Closed) db.Database.Connection.Close();
        }
    }

    public void CA_01_NhanPhieuCapNhatTT(HttpContext context)
    {
        string msg = "";
        string id = context.Request.Form["id"];
        try
        {
            var pyc = db.md_phieuthongtinsanpham_ancotrading.Where(s => s.md_phieuthongtinsanpham_id == id).FirstOrDefault();
            if (pyc == null)
            {
                msg = $@"Không tìm thấy phiếu";
                goto EndEventHandler;
            }
            if (pyc.trangthai1 != Helper.DAGUI)
            {
                msg = $@"Phiếu không ở trạng thái ""Chưa Nhận""";
                goto EndEventHandler;
            }
            pyc.trangthai1 = Helper.DANHAN;
            pyc.ngaynhan = DateTime.Now;
            db.SaveChanges();
        }
        catch (Exception ex)
        {
            msg = ex.ToString();
        }

    EndEventHandler:;

        if (msg.Length <= 0)
        {
            msg = $@"<div class='nhan-thanhcong'>Nhận phiếu thành công</div>";
        }
        else
        {
            msg = $@"<div class='nhan-loi' error>{msg}</div>";
        }
        context.Response.Write(msg);
    }

    public void add(HttpContext context)
    {
        string msg = "", id_new = Helper.getNewId();
        string ma_module = context.Request.QueryString["ma_module"];

        try
        {
            var exist = db.md_phieuthongtinsanpham_ancotrading.Where(s => s.md_phieuthongtinsanpham_ancotrading_id == id_new).FirstOrDefault();
            if (exist != null)
            {
                msg = $@"Đã nhập trước đó";
                goto EndEventHandler;
            }

            var object_ = new md_phieuthongtinsanpham_ancotrading();
            object_.md_phieuthongtinsanpham_ancotrading_id = id_new;
            object_ = Helper.setDefaultValueWhenInsertOrUpdate(object_, userTK, false);
            object_ = entityFunc.updateDataInEntity(object_, object_.GetType(), context);
            db.md_phieuthongtinsanpham_ancotrading.Add(object_);
            db.SaveChanges();
        }
        catch (Exception ex)
        {
            msg = ex.Message;
        }

    EndEventHandler:;

        if (msg.Length <= 0)
        {
            msg = $@"true#Thêm mới thành công#{id_new}";
            VNN_Function.loaddulieu_Auto(db, ma_module);
        }
        else
        {
            msg = $@"false#{msg}";
        }
        context.Response.Write(msg);
    }

    public void edit(HttpContext context)
    {
        string msg = "";
        string ma_module = context.Request.QueryString["ma_module"];
        string id = context.Request.Form["id"];

        try
        {
            var object_ = db.md_phieuthongtinsanpham_ancotrading.Where(p => p.md_phieuthongtinsanpham_ancotrading_id == id).Take(1).FirstOrDefault();
            if (object_ == null)
            {
                msg = $@"Lỗi:Không tìm thấy đối tượng cần sửa ";
                goto EndEventHandler;
            }

            object_ = entityFunc.updateDataInEntity(object_, object_.GetType(), context);
            object_ = Helper.setDefaultValueWhenInsertOrUpdate(object_, userTK, true);
            db.SaveChanges();
        }
        catch (Exception ex)
        {
            msg = ex.ToString();
        }

    EndEventHandler:;

        if (msg.Length <= 0)
        {
            msg = $@"true#Cập nhật thành công";
            VNN_Function.loaddulieu_Auto(db, ma_module);
        }
        else
        {
            msg = $@"false#{msg}";
        }

        context.Response.Write(msg);
    }

    public void del(HttpContext context)
    {
        string msg = "";
        string ma_module = context.Request.QueryString["ma_module"];

        try
        {
            var ids = context.Request.Form["id"].Split(',').Where(s => !string.IsNullOrWhiteSpace(s)).ToList();
            var object_s = db.md_phieuthongtinsanpham_ancotrading.Where(p => ids.Contains(p.md_phieuthongtinsanpham_id)).ToList();
            if (object_s.Count <= 0)
            {
                msg = "<br>Lỗi: Không tìm thấy đối tượng cần xóa";
                goto EndEventHandler;
            }

            if (object_s.Where(s => s.trangthai1 == Helper.HIEULUC).Count() > 0)
            {
                msg = "<br>Lỗi: Có phiếu đã Hiệu Lực";
                goto EndEventHandler;
            }

            foreach (var object_ in object_s)
            {
                //VNN_Function.Write_log(context, ma_module, null, oper, object_.md_phieuthongtinsanpham_ancotrading_id, db);
                db.md_phieuthongtinsanpham_ancotrading.Remove(object_);
                var dhs = db.md_phieuthongtinsanpham_sanpham_ancotrading.Where(s => s.md_phieuthongtinsanpham_id == object_.md_phieuthongtinsanpham_id).ToList();
                db.md_phieuthongtinsanpham_sanpham_ancotrading.RemoveRange(dhs);
                var logs = db.md_phieuthongtinsanpham_log_ancotrading.Where(s => s.md_phieuthongtinsanpham_id == object_.md_phieuthongtinsanpham_id).ToList();
                db.md_phieuthongtinsanpham_log_ancotrading.RemoveRange(logs);
                db.SaveChanges();
            }
        }
        catch (Exception ex)
        {
            msg = ex.Message;
        }

    EndEventHandler:;

        if (msg.Length <= 0)
        {
            msg = $@"true#Xóa bảng giá thành công";
            VNN_Function.loaddulieu_Auto(db, ma_module);
        }
        else
        {
            msg = $@"false#{msg.Substring(4)}";
        }

        context.Response.Write(msg);
    }

    public bool IsReusable
    {
        get
        {
            return false;
        }
    }
}