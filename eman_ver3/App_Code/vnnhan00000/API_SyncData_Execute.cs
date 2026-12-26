using DataAcess;
using DevExpress.XtraRichEdit.Commands;
using DevExpress.XtraRichEdit.Fields;
using Newtonsoft.Json;
using System;
using System.Collections.Generic;
using System.Data.Entity;
using System.Drawing.Imaging;
using System.Globalization;
using System.Linq;
using System.Web;

/// <summary>
/// Summary description for Helper
/// </summary>
namespace vnnhan00000
{
    // Bounded, read-only prefetch used only by the guarded ANCO1 test activation.
    // BEGIN ANCO_GUARD_DETAIL_WINDOW
    public static class GuardedDetailWindow
    {
        public const int WindowSize = 8;
        public const int MaxParallel = 4;
        // Bound concurrent source requests across concurrent guarded activations.
        private static readonly System.Threading.SemaphoreSlim Gate = new System.Threading.SemaphoreSlim(MaxParallel, MaxParallel);

        public sealed class Slot
        {
            public string Body { get; set; }
            public Exception Error { get; set; }
        }

        public static Dictionary<string, Slot> Fetch(IList<string> ids, Func<string, int, string> read)
        {
            if (ids == null || read == null) throw new ArgumentNullException();
            if (ids.Count > WindowSize) throw new ArgumentOutOfRangeException("ids");
            if (ids.Any(string.IsNullOrWhiteSpace) || ids.Distinct(StringComparer.Ordinal).Count() != ids.Count)
                throw new ArgumentException("Invalid or duplicate log ID.");
            var slots = new Slot[ids.Count];
            int lanes = Math.Min(MaxParallel, ids.Count);
            System.Threading.Tasks.Parallel.For(0, lanes,
                new System.Threading.Tasks.ParallelOptions { MaxDegreeOfParallelism = MaxParallel }, lane =>
                {
                    for (int i = lane; i < ids.Count; i += lanes)
                    {
                        bool entered = false;
                        try
                        {
                            entered = Gate.Wait(15000);
                            if (!entered) throw new TimeoutException("API prefetch slot unavailable.");
                            slots[i] = new Slot { Body = read(ids[i], lane) };
                        }
                        catch (Exception ex)
                        {
                            // Retain each failure at its own ID; the caller consumes in original order.
                            slots[i] = new Slot { Error = ex };
                        }
                        finally
                        {
                            if (entered) Gate.Release();
                        }
                    }
                });
            var result = new Dictionary<string, Slot>(StringComparer.Ordinal);
            for (int i = 0; i < ids.Count; i++) result.Add(ids[i], slots[i]);
            return result;
        }

        public static string FetchBody(string link, string formData, string cookieName,
            string cookieValue, string cookiePath, string cookieHost, int lane)
        {
            // Identical single-log API and cookie-domain policy; each read is independent.
            var request = (System.Net.HttpWebRequest)System.Net.WebRequest.Create(link);
            request.ContentType = "application/x-www-form-urlencoded";
            request.Method = "POST";
            request.Timeout = 15000;
            request.ReadWriteTimeout = 15000;
            request.CookieContainer = new System.Net.CookieContainer();
            // Separate connection groups let four bounded lanes reuse their own connections
            // without changing the process-wide ServicePointManager connection limit.
            if (lane >= 0) request.ConnectionGroupName = "ANCO1-Guard-Prefetch-" + lane;
            if (cookieName != null)
                request.CookieContainer.Add(new System.Net.Cookie(cookieName, cookieValue, cookiePath, cookieHost));
            var bytes = System.Text.Encoding.UTF8.GetBytes(formData);
            request.ContentLength = bytes.Length;
            using (var watchdog = new System.Threading.Timer(_ => request.Abort(), null, 15000, System.Threading.Timeout.Infinite))
            {
                using (var stream = request.GetRequestStream())
                    stream.Write(bytes, 0, bytes.Length);
                using (var response = request.GetResponse())
                using (var reader = new System.IO.StreamReader(response.GetResponseStream()))
                    return reader.ReadToEnd();
            }
        }
    }
    // END ANCO_GUARD_DETAIL_WINDOW

    public class API_SyncData_Execute
    {
        public List<md_phieuthongtinsanpham_log_ancotrading> logs { get; set; }
        public string md_phieuthongtinsanpham_id { get; set; }
        public bool? chophepcapnhatDB { get; set; }
        public API_SyncData_Execute(List<md_phieuthongtinsanpham_log_ancotrading> logslc = null, string idlc = null, bool cplc = false)
        {
            logs = logslc;
            md_phieuthongtinsanpham_id = idlc;
            chophepcapnhatDB = cplc;
        }

        // Enabled only by the test activation handler; legacy consumers are unchanged.
        public bool StrictGuard { get; set; }
        public Action<int, int, string> GuardProgress { get; set; }
        public int GuardProcessed { get; private set; }
        public int GuardSkippedMissingProducts { get; private set; }
        public int GuardSkippedMissingProductLinks { get; private set; }
        public int GuardSkippedIdenticalPackagingAdds { get; private set; }
        public List<string> GuardMissingProductLinkCodes { get; private set; } = new List<string>();
        private readonly System.Diagnostics.Stopwatch guardClock = System.Diagnostics.Stopwatch.StartNew();
        private string guardLog = "";

        public void GuardCheckpoint(HttpContext context)
        {
            if (!StrictGuard) return;
            if (guardClock.Elapsed.TotalMinutes >= 30)
                throw new TimeoutException("Quá 30 phút xử lý trước khi commit.");
            if (!context.Response.IsClientConnected)
                throw new InvalidOperationException("Trình duyệt đã mất kết nối; dừng trước commit.");
        }

        private void GuardFail(string reason)
        {
            if (StrictGuard)
                throw new InvalidOperationException("Log " + guardLog + ": " + reason);
        }

        // BEGIN ANCO_GUARD_PENDING_ADD_EDIT
        // SQL cannot see an Added entity until SaveChanges. Merge an edit into that same pending row.
        public static bool GuardMergePendingAddEdit(DbContext context, Type entityType, object edit,
            string primaryKeyName, string sourceKeyName, object sourceIdValue, Newtonsoft.Json.Linq.JObject payload)
        {
            var sourceProperty = entityType.GetProperty(sourceKeyName);
            if (sourceProperty == null || sourceIdValue == null || payload == null) return false;
            var pending = context.Set(entityType).Local.Cast<object>()
                .Where(x => object.Equals(sourceProperty.GetValue(x), sourceIdValue) &&
                    context.Entry(x).State == EntityState.Added).Take(2).ToList();
            if (pending.Count == 0) return false;
            if (pending.Count != 1) throw new InvalidOperationException("Multiple pending additions for the same source key.");
            var values = context.Entry(pending[0]).CurrentValues;
            foreach (var property in payload.Properties())
            {
                string name = property.Name;
                if (name == primaryKeyName || name == sourceKeyName || !values.PropertyNames.Contains(name)) continue;
                var info = entityType.GetProperty(name);
                if (info != null) values[name] = info.GetValue(edit);
            }
            return true;
        }
        // END ANCO_GUARD_PENDING_ADD_EDIT

        // Only the current voucher may authorize creation. The source key identifies the exact SKU.
        public static int GuardFindProductAddIndex(IList<md_phieuthongtinsanpham_log_ancotrading> entries, int current, string sourceId)
        {
            if (string.IsNullOrWhiteSpace(sourceId)) throw new InvalidOperationException("Missing source product key.");
            int found = -1;
            for (int i = 0; i < entries.Count; i++)
            {
                var entry = entries[i];
                if (entry.table != "md_sanpham" || entry.hanhdong != "add" ||
                    !string.Equals(entry.id_lienket, sourceId, StringComparison.OrdinalIgnoreCase)) continue;
                if (found >= 0) throw new InvalidOperationException("Multiple Add logs for the same source product.");
                found = i;
            }
            if (found >= 0 && found <= current) throw new InvalidOperationException("Product Add already processed but local mapping absent.");
            return found;
        }

        // Only an identical existing source record is an idempotent Add.
        public static bool GuardSameExistingAdd(object existing, object candidate, Type entityType,
            string primaryKey, string sourceKey, Newtonsoft.Json.Linq.JObject payload)
        {
            if (existing == null || candidate == null || payload == null) return false;
            var key = entityType.GetProperty(sourceKey);
            if (key == null || !object.Equals(key.GetValue(existing), key.GetValue(candidate))) return false;
            foreach (var field in payload.Properties())
            {
                if (field.Name == primaryKey || field.Name == sourceKey) continue;
                var property = entityType.GetProperty(field.Name);
                if (property == null || !property.CanRead || (!property.PropertyType.IsValueType && property.PropertyType != typeof(string))) continue;
                if (!object.Equals(property.GetValue(existing), property.GetValue(candidate))) return false;
            }
            return true;
        }

        private string GetGuardedModule(string link, string formData, HttpContext context)
        {
            var authCookie = context.Request.Cookies[System.Web.Security.FormsAuthentication.FormsCookieName];
            return GuardedDetailWindow.FetchBody(link, formData,
                authCookie == null ? null : authCookie.Name,
                authCookie == null ? null : authCookie.Value,
                authCookie == null ? null : authCookie.Path, context.Request.Url.Host, -1);
        }

        private class resultDetail
        {
            public bool? ok { get; set; }
            public dynamic result { get; set; }
            public string msg { get; set; }
        }

        private static dynamic DecodeDetailLog(string msg)
        {
            var json = JsonConvert.DeserializeObject<resultDetail>(msg);
            if (json.ok.GetValueOrDefault(false))
                return json.result[0];
            return null;
        }

        private dynamic GetPrefetchedDetailLog(string id, Dictionary<string, GuardedDetailWindow.Slot> prefetched)
        {
            try
            {
                var slot = prefetched[id];
                if (slot.Error != null) throw slot.Error;
                return DecodeDetailLog(slot.Body);
            }
            catch (Exception ex)
            {
                throw new InvalidOperationException("Không lấy được log " + id + " (" + ex.GetType().Name + ").", ex);
            }
        }

        // Preflight uses the very same bounded transport as MapData; no DB writes.
        public long GuardedMeasureWindow(IList<string> ids, HttpContext context)
        {
            if (!StrictGuard) throw new InvalidOperationException("Cần chế độ kiểm tra an toàn.");
            GuardCheckpoint(context);
            string link = $"{Helper.urlSync_ANCO}/Controllers/API_Data.ashx";
            var cookie = context.Request.Cookies[System.Web.Security.FormsAuthentication.FormsCookieName];
            string name = cookie == null ? null : cookie.Name;
            string value = cookie == null ? null : cookie.Value;
            string path = cookie == null ? null : cookie.Path;
            string host = context.Request.Url.Host;
            var clock = System.Diagnostics.Stopwatch.StartNew();
            var slots = GuardedDetailWindow.Fetch(ids, (id, lane) =>
                GuardedDetailWindow.FetchBody(link, "oper=logs_detail&logid=" + HttpUtility.UrlEncode(id),
                    name, value, path, host, lane));
            foreach (var id in ids)
            {
                var detail = GetPrefetchedDetailLog(id, slots);
                if (!(detail is Newtonsoft.Json.Linq.JObject)) throw new InvalidOperationException("API không trả dữ liệu hợp lệ cho log " + id);
            }
            GuardCheckpoint(context);
            return clock.ElapsedMilliseconds;
        }

        public dynamic getDetailLog(string id, HttpContext context)
        {
            string msg = "";
            try
            {
                string formData = $"";
                formData += $"oper=logs_detail";
                formData += $"&logid={id}";
                string link = $"{Helper.urlSync_ANCO}/Controllers/API_Data.ashx";
                GuardCheckpoint(context);
                msg = StrictGuard ? GetGuardedModule(link, "oper=logs_detail&logid=" + HttpUtility.UrlEncode(id), context)
                    : VNN_VariablePublic.GetModule(link, formData, context);
                return DecodeDetailLog(msg);
            }
            catch (Exception ex)
            {
                if (StrictGuard)
                    throw new InvalidOperationException("Không lấy được log " + id + " (" + ex.GetType().Name + ").", ex);
                return null;
            }
        }
        public bool MapData(HttpContext context, EntityContext db)
        {
            var updated = false;
            if (logs == null)
                logs = db.md_phieuthongtinsanpham_log_ancotrading.Where(s => s.md_phieuthongtinsanpham_id == md_phieuthongtinsanpham_id).OrderBy(s => s.ngaytao).ToList();

            GuardProcessed = 0;
            GuardSkippedMissingProducts = 0;
            GuardSkippedMissingProductLinks = 0;
            GuardSkippedIdenticalPackagingAdds = 0;
            GuardMissingProductLinkCodes.Clear();
            var spsLocal = new List<md_sanpham>();
            Dictionary<string, GuardedDetailWindow.Slot> prefetched = null;
            // Capture request data on the request thread; workers receive only scalar snapshots.
            string guardedLink = null, cookieName = null, cookieValue = null, cookiePath = null, cookieHost = null;
            if (StrictGuard)
            {
                guardedLink = $"{Helper.urlSync_ANCO}/Controllers/API_Data.ashx";
                var authCookie = context.Request.Cookies[System.Web.Security.FormsAuthentication.FormsCookieName];
                if (authCookie != null)
                {
                    cookieName = authCookie.Name;
                    cookieValue = authCookie.Value;
                    cookiePath = authCookie.Path;
                }
                cookieHost = context.Request.Url.Host;
            }
            for (int logIndex = 0; logIndex < logs.Count; logIndex++)
            {
                var log = logs[logIndex];
                if (StrictGuard)
                {
                    GuardCheckpoint(context);
                    if (prefetched == null || logIndex % GuardedDetailWindow.WindowSize == 0)
                    {
                        var ids = logs.Skip(logIndex).Take(GuardedDetailWindow.WindowSize)
                            .Where(x => x.hanhdong != "del").Select(x => x.ad_log_id).ToList();
                        if (GuardProgress != null && ids.Count > 0)
                            GuardProgress(GuardProcessed, logs.Count, "Đang lấy dữ liệu API theo lô.");
                        prefetched = GuardedDetailWindow.Fetch(ids, (id, lane) =>
                            GuardedDetailWindow.FetchBody(guardedLink, "oper=logs_detail&logid=" + HttpUtility.UrlEncode(id),
                                cookieName, cookieValue, cookiePath, cookieHost, lane));
                        GuardCheckpoint(context);
                    }
                    guardLog = log.ad_log_id;
                    if (GuardProgress != null) GuardProgress(GuardProcessed, logs.Count, "Đang đọc và ánh xạ log " + guardLog);
                    if (log.hanhdong != "add" && log.hanhdong != "edit" && log.hanhdong != "del") GuardFail("Hành động không hỗ trợ.");
                }
                var laTableSP = log.table == typeof(md_sanpham).Name;
                var laDongGoiSP = log.table == typeof(md_donggoisanpham_ancotrading).Name.Replace("_ancotrading", "");
                var laGiaSP = log.table == typeof(md_giasanpham).Name;
                string classTB = laTableSP ? log.table : $"{log.table}_ancotrading";
                // Tìm Type tương ứng với tên bảng
                var entityType = db.GetType().GetProperties()
                   .Where(p => p.PropertyType.IsGenericType && p.PropertyType.GetGenericTypeDefinition() == typeof(DbSet<>))
                   .Select(p => p.PropertyType.GetGenericArguments()[0])
                   .FirstOrDefault(t => t.Name == classTB);
                if (entityType == null)
                {
                    GuardFail("Không tìm thấy kiểu dữ liệu đích.");
                    continue;
                }

                dynamic rs = null;
                // Nếu là xóa thì không cần gọi hàm lấy chi tiết (vì đằng nào cũng null)
                if (log.hanhdong != "del")
                {
                    rs = StrictGuard ? GetPrefetchedDetailLog(log.ad_log_id, prefetched)
                        : getDetailLog(log.ad_log_id, context);
                    // Chỉ continue nếu không phải lệnh xóa mà lại không lấy được dữ liệu
                    if (rs == null)
                    {
                        GuardFail("API không trả về dữ liệu.");
                        continue;
                    }
                    if (StrictGuard && !(rs is Newtonsoft.Json.Linq.JObject)) GuardFail("Dữ liệu API không phải đối tượng hợp lệ.");

                    string masp = rs.ma_sanpham;
                    string tendvt = rs.ten_dvt_tv;
                    string dvtid = rs.md_donvitinhsanpham_id;
                    if (laTableSP)
                    {
                        rs.md_sanpham_id = db.md_sanpham.Where(s => s.ma_sanpham == masp).Select(s => s.md_sanpham_id).FirstOrDefault();
                        rs.md_donvitinhsanpham_id = db.md_donvitinhsanpham.Where(s => s.md_donvitinhsanpham_ancotrading_id == dvtid).Select(s => s.md_donvitinhsanpham_id).FirstOrDefault();
                        if (StrictGuard && string.IsNullOrWhiteSpace(masp)) GuardFail("Thiếu mã sản phẩm.");
                        if (StrictGuard && !string.IsNullOrWhiteSpace(dvtid) && string.IsNullOrWhiteSpace((string)rs.md_donvitinhsanpham_id)) GuardFail("Không ánh xạ được đơn vị tính.");
                        rs.md_nhomnangluc_id2 = rs.md_nhomnangluc_id;
                        var jObj = rs as Newtonsoft.Json.Linq.JObject;
                        if (jObj != null)
                        {
                            // Xóa thuộc tính md_nhomnangluc_id
                            jObj.Remove("md_nhomnangluc_id");
                            jObj.Remove("vattu");
                            jObj.Remove("ban_thanhpham");
                            // NCC duoc quan ly tai ANCO1; khong dong bo nhacungung khi hieu luc phieu.
                            jObj.Remove("nhacungung");
                            if (log.hanhdong == "add")
                            {
                                rs.trangthai = Helper.SOANTHAO;
                                rs.sanpham = true;
                            }
                            else
                            {
                                jObj.Remove("sanpham");
                                jObj.Remove("mota");
                                jObj.Remove("ghichu");
                            }
                        }
                    }
                    else if (laDongGoiSP)
                    {
                        string spid = db.md_sanpham.Where(s => s.ma_sanpham == masp).Select(s => s.md_sanpham_id).FirstOrDefault();
                        if (string.IsNullOrWhiteSpace(spid))
                            spid = spsLocal.Where(s => s.ma_sanpham == masp).Select(s => s.md_sanpham_id).FirstOrDefault();
                        if (StrictGuard && string.IsNullOrWhiteSpace(spid))
                        {
                            if (string.IsNullOrWhiteSpace(masp) || string.IsNullOrWhiteSpace((string)rs.md_sanpham_id))
                                GuardFail("Thiếu mã hoặc khóa nguồn sản phẩm.");
                            int addIndex = GuardFindProductAddIndex(logs, logIndex, (string)rs.md_sanpham_id);
                            if (addIndex >= 0)
                            {
                                // Move only the exact product Add immediately before this dependent log.
                                // Existing product action still validates the authoritative SKU and uses its normal mapping.
                                var productAdd = logs[addIndex];
                                logs.RemoveAt(addIndex);
                                logs.Insert(logIndex, productAdd);
                                prefetched = null;
                                logIndex--;
                                continue;
                            }
                            // A missing local product without its own Add in this voucher is intentionally skipped.
                            GuardSkippedMissingProductLinks++;
                            GuardMissingProductLinkCodes.Add(masp);
                            GuardProcessed++;
                            continue;
                        }
                        rs.md_sanpham_id = spid;
                    }
                    else if (laGiaSP)
                    {
                        string spid = db.md_sanpham.Where(s => s.ma_sanpham == masp).Select(s => s.md_sanpham_id).FirstOrDefault();
                        if (string.IsNullOrWhiteSpace(spid))
                            spid = spsLocal.Where(s => s.ma_sanpham == masp).Select(s => s.md_sanpham_id).FirstOrDefault();
                        if (StrictGuard && string.IsNullOrWhiteSpace(spid)) GuardFail("Không ánh xạ được mã sản phẩm.");
                        rs.md_sanpham_id = spid;
                    }
                }


                // Chuyển đổi dữ liệu dynamic sang Object thực tế
                var entity = log.hanhdong == "del" ?
                        Activator.CreateInstance(entityType) :
                        JsonConvert.DeserializeObject(JsonConvert.SerializeObject(rs), entityType);
                string primaryKeyName = $"{classTB}_id";
                string sourceKeyName = $"{log.table}_id";
                var prop = entityType.GetProperty(primaryKeyName);
                if (StrictGuard && prop == null) GuardFail("Thiếu khóa chính đích.");


                if (log.hanhdong == "add")
                {
                    prop.SetValue(entity, Convert.ChangeType(Helper.getNewId(), prop.PropertyType));
                    if (laTableSP)
                    {
                        string spid = rs.md_sanpham_id;
                        if (string.IsNullOrWhiteSpace(spid))
                        {
                            string newProductCode = ((md_sanpham)entity).ma_sanpham;
                            if (StrictGuard && spsLocal.Any(x => x.ma_sanpham == newProductCode)) GuardFail("Trùng mã sản phẩm trong các log thêm mới.");
                            spsLocal.Add(entity);
                            db.Set(entityType).Add(entity);
                            updated = true;
                        }
                        else GuardFail("Sản phẩm thêm mới đã tồn tại; cần đối chiếu trước khi tiếp tục.");
                    }
                    else
                    {
                        if (StrictGuard && log.table == "md_donggoi")
                        {
                            var sourceProperty = entityType.GetProperty(sourceKeyName);
                            var sourceId = sourceProperty == null ? null : sourceProperty.GetValue(entity) as string;
                            if (string.IsNullOrWhiteSpace(sourceId)) GuardFail("Thiếu khóa nguồn đóng gói.");
                            var existingAdds = db.Set(entityType).SqlQuery(
                                "SELECT * FROM md_donggoi_ancotrading WHERE md_donggoi_id = @p0", sourceId)
                                .AsNoTracking().Cast<object>().Take(2).ToList();
                            if (existingAdds.Count > 0)
                            {
                                if (existingAdds.Count != 1 || !GuardSameExistingAdd(existingAdds[0], entity, entityType,
                                    primaryKeyName, sourceKeyName, rs as Newtonsoft.Json.Linq.JObject))
                                    GuardFail("Đóng gói Add đã tồn tại nhưng dữ liệu khác hoặc trùng; cần đối chiếu.");
                                GuardSkippedIdenticalPackagingAdds++;
                                GuardProcessed++;
                                continue;
                            }
                        }
                        db.Set(entityType).Add(entity);
                        updated = true;
                    }
                }
                else
                {
                    var sourceProp = entityType.GetProperty(sourceKeyName);
                    if (sourceProp == null)
                    {
                        GuardFail("Thiếu khóa nguồn.");
                        continue;
                    }

                    if (log.hanhdong == "del")
                    {
                        sourceProp.SetValue(entity, Convert.ChangeType(log.id_lienket, sourceProp.PropertyType));
                    }

                    var sourceIdValue = sourceProp?.GetValue(entity);
                    if (string.IsNullOrWhiteSpace(sourceIdValue))
                    {
                        // Original ANCO1 product edit semantics: do not create a product for an unknown local code.
                        // A missing non-product key remains an error; account for the expected skip explicitly.
                        if (StrictGuard && laTableSP && log.hanhdong == "edit")
                        {
                            GuardSkippedMissingProducts++;
                            GuardProcessed++;
                            continue;
                        }
                        GuardFail("Khóa nguồn rỗng.");
                        continue;
                    }

                    string sql = $"SELECT {primaryKeyName} FROM {classTB} WHERE {sourceKeyName} = @p0";
                    // Sử dụng IEnumerable (không dùng dynamic) để C# nhận diện được LINQ
                    var result = db.Database.SqlQuery(prop.PropertyType, sql, sourceIdValue);
                    object actualId = null;
                    foreach (var item in result) // dynamic tự động duyệt được qua DbRawSqlQuery
                    {
                        actualId = item;
                        break; // Chỉ lấy dòng đầu tiên
                    }

                    if (actualId == null)
                    {
                        if (log.hanhdong == "edit" & laTableSP && !StrictGuard)
                        {
                            entity.trangthai = Helper.SOANTHAO;
                            prop.SetValue(entity, Convert.ChangeType(Helper.getNewId(), prop.PropertyType));
                            db.Set(entityType).Add(entity);
                            updated = true;
                        }
                        else if (StrictGuard && log.hanhdong == "edit" && !laTableSP &&
                            GuardMergePendingAddEdit(db, entityType, entity, primaryKeyName, sourceKeyName,
                                sourceIdValue, rs as Newtonsoft.Json.Linq.JObject))
                        {
                            updated = true;
                        }
                        else GuardFail("Không tìm thấy bản ghi đích; cần đối chiếu trước khi tiếp tục.");
                    }
                    else
                    {
                        var destProp = entityType.GetProperty(primaryKeyName);
                        destProp.SetValue(entity, actualId);
                        switch (log.hanhdong)
                        {
                            case "edit":
                                // 1. Tận dụng destProp và actualId để tìm trong Local Cache
                                var localEntity = Enumerable.Cast<object>(db.Set(entityType).Local)
                                    .FirstOrDefault(x => destProp.GetValue(x).Equals(actualId));

                                if (localEntity != null)
                                {
                                    // "Đuổi" thực thể cũ ra nếu trùng ID
                                    // Legacy discarded previous tracked changes. Guard refuses ambiguous multiple mutations.
                                    GuardFail("Nhiều log tác động cùng bản ghi đích; cần đối chiếu thứ tự và dữ liệu.");
                                    db.Entry(localEntity).State = EntityState.Detached;
                                }
                                // 1. Attach entity vào context nếu nó chưa được track
                                db.Set(entityType).Attach(entity);
                                // 2. Ép kiểu rs về JObject để lấy danh sách các property đang có
                                var jObj = rs as Newtonsoft.Json.Linq.JObject;
                                if (jObj != null)
                                {
                                    foreach (var property in jObj.Properties())
                                    {
                                        string propertyName = property.Name;

                                        // Kiểm tra xem property này có tồn tại trong Entity không (tránh lỗi sai tên cột)
                                        var propInfo = entityType.GetProperty(propertyName);
                                        if (propInfo != null)
                                        {
                                            // Chỉ đánh dấu cột này là cần update
                                            if(laTableSP & propertyName == "trangthai")
                                                db.Entry(entity).Property(propertyName).IsModified = false;
                                            else
                                                db.Entry(entity).Property(propertyName).IsModified = true;
                                        }
                                    }
                                }
                                updated = true;
                                break;
                            case "del":
                                var entry = db.Entry(entity);
                                if (entry.State == EntityState.Detached)
                                {
                                    db.Set(entityType).Attach(entity);
                                }
                                db.Set(entityType).Remove(entity);
                                updated = true;
                                break;
                            default:
                                GuardFail("Hành động không hỗ trợ.");
                                break;
                        }
                    }
                }
                GuardProcessed++;
            }

            if (StrictGuard)
            {
                GuardCheckpoint(context);
                if (GuardProcessed != logs.Count || !updated) GuardFail("Chưa ánh xạ đủ tất cả log.");
                if (GuardProgress != null) GuardProgress(GuardProcessed, logs.Count, "Đã ánh xạ đủ log; chưa ghi dữ liệu.");
            }

            if (updated)
            {
                //db.md_phieuthongtinsanpham_log_ancotrading.RemoveRange(logs);
                if (!StrictGuard && chophepcapnhatDB.GetValueOrDefault(false))
                    db.SaveChanges();
            }

            return updated;
        }
    }
}