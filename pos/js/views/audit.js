import { S } from "../config.js";
import { dbAll } from "../db.js";
import { isCloud, sbRpc } from "../api.js";
import { $, dateTimeStr, esc } from "../util.js";



/* ===================== سجل التعديلات ===================== */

var AUDIT_LABELS = { discount:"خصم", return:"مرتجع", exchange:"استبدال", void:"إلغاء فاتورة", delete_sale:"حذف فاتورة", restore_sale:"استرجاع فاتورة", price_edit:"تعديل سعر", shift:"وردية", login:"دخول", approval:"موافقة مدير", user_save:"حفظ مستخدم", user_disable:"إيقاف مستخدم", user_enable:"تفعيل مستخدم", user_reset_pin:"تصفير رقم سري", price_override:"تخفيض سعر", approval_used:"استخدام موافقة مدير", customer_return:"مرتجع عميل" };


async function renderAudit(){
  var filter = $("auditFilter").value;
  var rows = (await dbAll("audit")).filter(function(a){ return a.store_id===S.store.id; });
  if(isCloud() && S.sbToken && navigator.onLine){
    try{
      var srv = await sbRpc("pos_audit_list", { p_token:S.sbToken, p_limit:300 });
      if(Array.isArray(srv)){
        var seen = {};
        rows.forEach(function(a){ seen[(a.at||"")+"|"+a.action+"|"+(a.ref||"")] = 1; });
        srv.forEach(function(a){ if(!seen[(a.at||"")+"|"+a.action+"|"+(a.ref||"")]) rows.push(a); });
      }
    }catch(e){ /* السجل المحلي شغال لو السيرفر مش متاح أو لسة ما اتحدّثش */ }
  }
  rows = rows.filter(function(a){ return !filter || a.action===filter; });
  rows.sort(function(a,b){ return a.at<b.at?1:-1; });
  $("auditBody").innerHTML = rows.slice(0,300).map(function(a){
    return '<tr class="audit-row"><td>'+dateTimeStr(a.at)+'</td><td>'+esc(a.user_name||"—")+'</td>'
      +'<td>'+(AUDIT_LABELS[a.action]||esc(a.action))+'</td><td>'+esc(a.details||"")+'</td><td style="direction:ltr">'+esc(a.ref||"")+'</td></tr>';
  }).join("") || '<tr><td colspan="5" class="empty-note">مفيش عمليات مسجلة.</td></tr>';
}

$("auditFilter").addEventListener("change", renderAudit);

export { AUDIT_LABELS, renderAudit };
