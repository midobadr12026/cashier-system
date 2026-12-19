import { auditRecord, flushOutbox, isCloud, loadProducts, outboxPut, refreshPending, sbRpc } from "../api.js";
import { requireManager } from "../auth.js";
import { S, can } from "../config.js";
import { dbAll, dbGet, idbReq, idbTx } from "../db.js";
import { PAY_METHODS, payLabel, salePayments } from "../money.js";
import { openPrintPreview, receiptHTML } from "../receipt.js";
import { $, PAGE_SIZE, esc, fmtN, fmtP, fmtPnum, isoDay, pageState, paintPaged, qtyLabel, timeStr, toast } from "../util.js";
import { renderProducts } from "./cashier.js";
import { renderShiftChip } from "./shift.js";



/* ===================== التقارير ===================== */

/* القوائم الطويلة في التقارير بتترسم على دفعات (paintPaged) من آخر
   بيانات اتجابت؛ الإجماليات والملخصات بتتحسب على البيانات كلها قبل
   الرسم، وزرار «عرض المزيد» بيعيد رسم جسم الجدول بس من غير ما يجيب
   بيانات من الأول. العدادات بترجع للأول مع كل رسم كامل للتقارير. */
var REP_CUST = [], REP_SALES = [], TRASH_ROWS = [];
var SR_BAL = [], SR_REC = [], SR_BY = [];
var custRepPage = pageState(), stockRepPage = pageState(), salesPage = pageState(), trashPage = pageState();
var srBalPage = pageState(), srRecPage = pageState(), srByPage = pageState();

function paintCustRep(){
  paintPaged($("custRepBody"), REP_CUST, function(c){
    var avail = c.credit_limit>0 ? Math.max(c.credit_limit - (c.balance||0), 0) : null;
    var over = c.credit_limit>0 && (c.balance||0) >= c.credit_limit;
    return '<tr><td><b>'+esc(c.name)+'</b>'+(c.phone?'<br><span class="mini">'+esc(c.phone)+'</span>':'')+'</td>'
      + '<td'+(over?' style="color:var(--red);font-weight:900"':'')+'><b>'+fmtP(c.balance||0)+'</b></td>'
      + '<td>'+(c.credit_limit>0?fmtP(c.credit_limit):'مفتوح')+'</td>'
      + '<td>'+(avail!=null?fmtP(avail):'—')+'</td>'
      + '<td>'+fmtN(c.points||0)+'</td></tr>';
  }, { state:custRepPage, colspan:5, unit:"عميل", repaint:paintCustRep,
       empty:'<tr><td colspan="5" class="empty-note">مفيش عملاء مسجلين لسه.</td></tr>' });
}

function paintStockRep(){
  paintPaged($("stockBody"), S.products, function(p){
    var q = (p.stock_milli||0)/1000;
    return '<tr><td><b>'+esc(p.name)+'</b></td><td>'+qtyLabel(p.stock_milli||0,p.unit)+'</td><td>'+fmtP(p.buy_price)+'</td><td>'
      + fmtP(Math.round(p.buy_price*q))+'</td><td>'+fmtP(p.sell_price)+'</td><td>'+fmtP(Math.round(p.sell_price*q))+'</td></tr>';
  }, { state:stockRepPage, colspan:6, unit:"صنف", repaint:paintStockRep });
}

function paintSales(){
  paintPaged($("salesBody"), REP_SALES, function(s){
    var badge = s.void ? '<span class="badge low">ملغاة</span>' : (s.type==="return" ? '<span class="badge warn">مرتجع</span>' : '<span class="badge ok">بيع</span>');
    return '<tr><td>'+fmtN(s.invoice_no)+'</td><td>'+timeStr(s.created_at)+'</td><td>'+esc(s.cashier_name)+'</td>'
      +'<td>'+badge+'</td><td>'+payLabel(s.pay_method)+'</td><td><b>'+fmtP(s.total)+'</b></td>'
      +'<td style="white-space:nowrap"><button class="btn-ghost btn-sm" data-reprint="'+esc(s.id)+'">🖨 إعادة طباعة</button>'
      +(s.type==="sale" && !s.void ? ' <button class="btn-ghost btn-sm" data-void="'+esc(s.id)+'">إلغاء</button>' : '')
      +(s.type==="sale" && !s.void && can("delete_sale") ? ' <button class="btn-ghost btn-sm" data-del="'+esc(s.id)+'">حذف</button>' : '')
      +'</td></tr>';
  }, { state:salesPage, colspan:7, unit:"فاتورة", repaint:paintSales,
       empty:'<tr><td colspan="7" class="empty-note">مفيش فواتير النهاردة لسه.</td></tr>',
       after:function(){
         var rb = document.querySelectorAll("[data-reprint]");
         for(var i=0;i<rb.length;i++){
           rb[i].addEventListener("click", async function(){
             var id = this.getAttribute("data-reprint");
             var s = await dbGet("sales", id);
             if(!s) return;
             var items = (await dbAll("sale_items")).filter(function(x){ return x.sale_id===s.id; });
             openPrintPreview("فاتورة "+fmtN(s.invoice_no), receiptHTML(s, items), "receipt");
           });
         }
         var vb = document.querySelectorAll("[data-void]");
         for(var v=0;v<vb.length;v++){
           vb[v].addEventListener("click", async function(){
             var id = this.getAttribute("data-void");
             var vrow = null; try{ vrow = await dbGet("sales", id); }catch(e){}
             window.__posApprOps = [{ kind:"void", op_id:id, amount:(vrow && vrow.total) || null }];
             requireManager("إلغاء فاتورة — محتاج رقم سر المدير", function(){ voidSale(id); }, true);
           });
         }
         var dbtns = document.querySelectorAll("[data-del]");
         for(var d=0;d<dbtns.length;d++){
           dbtns[d].addEventListener("click", function(){ deleteSale(this.getAttribute("data-del")); });
         }
       } });
}

function paintTrash(){
  paintPaged($("trashBody"), TRASH_ROWS, function(s){
    return '<tr><td>'+fmtN(s.invoice_no)+'</td><td>'+timeStr(s.created_at)+'</td><td>'+fmtP(s.total)+'</td>'
      +'<td>'+esc(s.deleted_by||"—")+'</td><td>'+esc(s.delete_reason||"—")+'</td>'
      +'<td style="white-space:nowrap"><button class="btn-ghost btn-sm" data-restore="'+esc(s.id)+'">استرجاع</button></td></tr>';
  }, { state:trashPage, colspan:6, unit:"فاتورة", repaint:paintTrash,
       after:function(){
         var btns = document.querySelectorAll("[data-restore]");
         for(var i=0;i<btns.length;i++){
           btns[i].addEventListener("click", function(){ restoreSale(this.getAttribute("data-restore")); });
         }
       } });
}

function paintSupplierReports(){
  paintPaged($("srBalances"), SR_BAL, function(s){
    return '<tr><td>'+esc(s.name)+'</td><td dir="ltr">'+esc(s.phone||"—")+'</td><td><b>'+fmtP(s.balance)+'</b></td></tr>';
  }, { state:srBalPage, colspan:3, unit:"مورد", repaint:paintSupplierReports,
       empty:'<tr><td colspan="3" class="empty-note">مفيش موردين.</td></tr>' });
  paintPaged($("srReceipts"), SR_REC, function(r){
    return '<tr><td>'+fmtPnum(r.receipt_no)+'</td><td>'+esc(r.supplier)+'</td><td>'+fmtP(r.total_cost)+'</td><td>'+String(r.received_at).slice(0,10)+'</td></tr>';
  }, { state:srRecPage, colspan:4, unit:"استلام", repaint:paintSupplierReports,
       empty:'<tr><td colspan="4" class="empty-note">مفيش مشتريات في الفترة دي.</td></tr>' });
  paintPaged($("srBySupplier"), SR_BY, function(x){
    return '<tr><td>'+esc(x.name)+'</td><td><b>'+fmtP(x.total)+'</b></td></tr>';
  }, { state:srByPage, colspan:2, unit:"مورد", repaint:paintSupplierReports,
       empty:'<tr><td colspan="2" class="empty-note">—</td></tr>' });
}

async function todaySales(){
  var sales = (await dbAll("sales")).filter(function(s){ return s.store_id===S.store.id; });
  var today = isoDay(new Date());
  return sales.filter(function(s){ return isoDay(s.created_at)===today && !s.deleted_at; });
}

async function deletedSales(){
  var sales = (await dbAll("sales")).filter(function(s){ return s.store_id===S.store.id && s.deleted_at; });
  return sales.sort(function(a,b){ return a.deleted_at<b.deleted_at?1:-1; });
}

async function renderReports(){
  custRepPage.shown = PAGE_SIZE; stockRepPage.shown = PAGE_SIZE; salesPage.shown = PAGE_SIZE;
  var ts = await todaySales();
  var live = ts.filter(function(s){ return !s.void; });
  var salesOnly = live.filter(function(s){ return s.type==="sale"; });
  var returns = live.filter(function(s){ return s.type==="return"; });
  var sum = function(arr){ return arr.reduce(function(a,s){ return a+s.total; },0); };
  /* كل طريقة دفع صافيها = مبيعاتها ناقص مرتجعاتها، ومجموع الأربعة = صافي اليوم */
  var byMethod = {}; PAY_METHODS.forEach(function(m){ byMethod[m] = 0; });
  live.forEach(function(s){
    var p = salePayments(s), sign = (s.type==="return" ? -1 : 1);
    PAY_METHODS.forEach(function(m){ byMethod[m] += sign * (p[m]||0); });
  });
  var cash = byMethod.cash, card = byMethod.card, visa = byMethod.visa, wallet = byMethod.wallet, creditNet = byMethod.credit || 0;
  var net = sum(live.filter(function(s){ return s.type==="sale"; })) - sum(returns);
  var vatTotal = live.reduce(function(a,s){ return a + (s.type==="return" ? -s.vat : s.vat); },0);
  var invCount = salesOnly.length, retCount = returns.length;
  var discTotal = live.reduce(function(a,s){ return a+(s.discount||0); },0);
  /* التقارير شاشة للمحل كله: الأرقام بتيجي من السيرفر لما فيه اتصال، والجهاز ده بديل وقت انقطاع النت */
  var shop = null;
  if(isCloud() && S.sbToken && navigator.onLine){
    try{
      var _d0 = new Date(); _d0.setHours(0,0,0,0);
      var _d1 = new Date(_d0.getTime() + 86400000);
      shop = await sbRpc("pos_report_day", { p_token:S.sbToken, p_from:_d0.toISOString(), p_to:_d1.toISOString() });
    } catch(e){ shop = null; }
  }
  if(shop){
    var _bm = shop.by_method || {};
    net = shop.net||0; cash = _bm.cash||0; card = _bm.card||0; visa = _bm.visa||0; wallet = _bm.wallet||0; creditNet = _bm.credit||0;
    invCount = shop.invoice_count||0; retCount = shop.return_count||0;
    discTotal = shop.discount_total||0; vatTotal = shop.vat_total||0;
  }
  $("reportKpis").innerHTML =
    '<div class="card kpi"><div class="num">'+fmtP(net)+'</div><div class="lbl">صافي مبيعات اليوم</div></div>'
    +'<div class="card kpi"><div class="num">'+fmtN(invCount)+'</div><div class="lbl">فواتير بيع اليوم</div></div>'
    +'<div class="card kpi orange"><div class="num">'+fmtP(cash)+'</div><div class="lbl">نقدي (بعد المرتجعات)</div></div>'
    +'<div class="card kpi orange"><div class="num">'+fmtP(card)+'</div><div class="lbl">شبكة (بعد المرتجعات)</div></div>'
    +'<div class="card kpi orange"><div class="num">'+fmtP(visa)+'</div><div class="lbl">فيزا (بعد المرتجعات)</div></div>'
    +'<div class="card kpi orange"><div class="num">'+fmtP(wallet)+'</div><div class="lbl">محفظة (بعد المرتجعات)</div></div>'
    +'<div class="card kpi"><div class="num">'+fmtP(creditNet)+'</div><div class="lbl">آجل (بعد المرتجعات)</div></div>'
    +'<div class="card kpi"><div class="num">'+fmtP(vatTotal)+'</div><div class="lbl">ضريبة اليوم</div></div>'
    +(shop ? '' : '<div class="card kpi" style="border:1px dashed var(--red)"><div class="num" style="font-size:14px">من الجهاز ده</div><div class="lbl">مفيش اتصال — مش أرقام المحل</div></div>');
  $("todayReport").innerHTML = '<div class="totals" style="border:none;padding:0">'
    +'<div class="row"><span>عدد فواتير البيع</span><b>'+fmtN(invCount)+'</b></div>'
    +'<div class="row"><span>عدد المرتجعات</span><b>'+fmtN(retCount)+'</b></div>'
    +'<div class="row"><span>إجمالي الخصومات</span><b>'+fmtP(discTotal)+'</b></div>'
    +'<div class="row"><span>الضريبة المحتسبة</span><b>'+fmtP(vatTotal)+'</b></div>'
    +'<div class="row"><span>مبيعات نقدي (صافي)</span><b>'+fmtP(cash)+'</b></div>'
    +'<div class="row"><span>مبيعات شبكة (صافي)</span><b>'+fmtP(card)+'</b></div>'
    +'<div class="row"><span>مبيعات فيزا (صافي)</span><b>'+fmtP(visa)+'</b></div>'
    +'<div class="row"><span>مبيعات محفظة (صافي)</span><b>'+fmtP(wallet)+'</b></div>'
    +'<div class="row"><span>مبيعات آجل (صافي)</span><b>'+fmtP(creditNet)+'</b></div>'
    +'<div class="row grand"><span>الصافي</span><span>'+fmtP(net)+'</span></div></div>';
  /* نظرة مجمعة على الفروع — من السيرفر: مبيعات اليوم وقيمة المخزون والآجل لكل فرع */
  if(isCloud()){
    try {
      var cons = await sbRpc("pos_consolidated", { p_token:S.sbToken });
      if(cons && cons.branches && cons.branches.length){
        var brows = cons.branches.map(function(b){
          return '<tr><td>'+esc(b.name)+(b.is_current?' <b>(الحالي)</b>':'')+'</td><td>'+fmtP(b.today_total)+'</td><td>'+fmtN(b.today_count)+'</td><td>'+fmtP(b.stock_value)+'</td><td>'+fmtP(b.credit_issued)+'</td></tr>';
        }).join("");
        var bt = cons.totals || {};
        $("todayReport").innerHTML += '<div style="margin-top:18px"><h3 style="margin:0 0 8px">الفروع — نظرة مجمعة</h3>'
          +'<div class="table-wrap"><table><thead><tr><th>الفرع</th><th>مبيعات اليوم قبل المرتجعات</th><th>فواتير</th><th>قيمة المخزون</th><th>آجل صادر</th></tr></thead><tbody>'+brows
          +'<tr><td><b>الإجمالي</b></td><td><b>'+fmtP(bt.today_total||0)+'</b></td><td><b>'+fmtN(bt.today_count||0)+'</b></td><td><b>'+fmtP(bt.stock_value||0)+'</b></td><td><b>'+fmtP(bt.credit_issued||0)+'</b></td></tr></tbody></table></div>'
          +'<div class="totals" style="border:none;padding:0;margin-top:8px"><div class="row"><span>إجمالي المستحق على العملاء (المحل كله)</span><b>'+fmtP(cons.credit_outstanding||0)+'</b></div></div></div>';
      }
    } catch(e){}
  }

  /* ---- العملاء والآجل: أرصدة العملاء + آجل اليوم ---- */
  var custAll = [];
  try{ custAll = (await dbAll("customers")).filter(function(c){ return c.active!==false; }); }catch(e){}
  var recv = 0, pts = 0, overLimit = 0;
  custAll.forEach(function(c){ recv += (c.balance||0); pts += (c.points||0); if(c.credit_limit>0 && (c.balance||0) >= c.credit_limit) overLimit++; });
  var custCount = custAll.length;
  var creditToday = 0, creditCount = 0;
  live.forEach(function(s){
    var p = salePayments(s), sign = (s.type==="return" ? -1 : 1);
    creditToday += sign * (p.credit||0);
    if(s.type==="sale" && (p.credit||0) > 0) creditCount++;
  });


/* ---- طرق الدفع: سطر لكل طريقة اليوم (بما فيها الجديدة) ---- */
async function renderReportMethods(){
  var host = $("view-reports");
  if(!host) return;
  var card = $("reportMethodsPanel");
  if(!card){
    card = document.createElement("div");
    card.id = "reportMethodsPanel";
    card.className = "card";
    card.style.marginTop = "16px";
    host.appendChild(card);
  }
  var rows = [];
  if(isCloud() && S.sbToken && navigator.onLine){
    try{
      var d0 = new Date(); d0.setHours(0,0,0,0);
      var d1 = new Date(d0.getTime() + 86400000);
      var r = await sbRpc("pos_report_day_methods", { p_token:S.sbToken, p_from:d0.toISOString(), p_to:d1.toISOString() });
      rows = (r && r.methods) || [];
    }catch(e){ rows = []; }
  }
  if(!rows.length){
    /* من غير سيرفر: من فواتير الجهاز */
    var live = (await dbAll("sales")).filter(function(s){ return s.store_id===S.store.id && !s.void && new Date(s.created_at).toDateString()===new Date().toDateString(); });
    var agg = {};
    live.forEach(function(s){
      var p = salePayments(s), sign = (s.type==="return" ? -1 : 1);
      Object.keys(p).forEach(function(k){
        if(k === "list") return;
        var v = Number(p[k]||0); if(!v) return;
        agg[k] = agg[k] || { key:k, net:0, count:0 };
        agg[k].net += sign*v;
      });
    });
    rows = Object.keys(agg).map(function(k){
      return { key:k, name:PM.label(k), is_cash:PM.isCashKey(k), is_credit:PM.isCreditKey(k), net:agg[k].net, count:agg[k].count };
    });
  }
  if(!rows.length){ card.classList.add("hidden"); return; }
  card.classList.remove("hidden");
  var total = rows.reduce(function(a,r){ return a + Number(r.net||0); },0);
  card.innerHTML = '<h3 style="margin-top:0">طرق الدفع النهارده</h3>'
    + '<div class="totals" style="border:none;padding:0">'
    + rows.map(function(r){
        var tags = (r.is_cash ? ' <span class="promo-tag">كاش في الدرج</span>' : '') + (r.is_credit ? ' <span class="promo-tag">آجل</span>' : '');
        return '<div class="row"><span>'+esc(r.name || PM.label(r.key)) + tags + '</span><b>'+fmtP(Number(r.net||0))+'</b></div>';
      }).join("")
    + '<div class="row grand"><span>الإجمالي</span><span>'+fmtP(total)+'</span></div>'
    + '</div>';
}
  var _pays = (await dbAll("customer_ledger")).filter(function(r){
    return r.store_id===S.store.id && r.kind==="payment" && new Date(r.created_at).toDateString()===new Date().toDateString();
  });
  var _payBy = { cash:0, card:0, wallet:0 };
  _pays.forEach(function(r){ var m=r.method||"cash"; _payBy[m]=(_payBy[m]||0)+Math.abs(r.amount||0); });
  var _payTotal = _payBy.cash + _payBy.card + _payBy.wallet;
  renderReportMethods().catch(function(){});
  if(shop){
    var _sc = shop.customers || {}, _scol = shop.collections || {};
    recv = _sc.receivable||0; pts = _sc.points||0; overLimit = _sc.over_limit||0; custCount = _sc.count||0;
    creditToday = shop.credit_issued||0; creditCount = shop.credit_count||0;
    _payBy = { cash:_scol.cash||0, card:_scol.card||0, wallet:_scol.wallet||0 };
    _payTotal = _scol.total||0;
  }
  var sumEl = $("custRepSummary");
  if(sumEl) sumEl.innerHTML = 'إجمالي الآجل على العملاء: <b style="color:var(--red)">'+fmtP(recv)+'</b>'
    + ' · عدد العملاء: <b>'+fmtN(custCount)+'</b>'
    + ' · عملاء وصلوا للحد الائتماني: <b>'+fmtN(overLimit)+'</b>'
    + ' · إجمالي النقاط: <b>'+fmtN(pts)+'</b>'
    + ' · آجل اليوم (صافي): <b>'+fmtP(creditToday)+'</b> من <b>'+fmtN(creditCount)+'</b> فاتورة آجل'
    + ' · تحصيلات اليوم: <b>'+fmtP(_payTotal)+'</b> (نقدي '+fmtP(_payBy.cash)+' · شبكة '+fmtP(_payBy.card)+' · محفظة '+fmtP(_payBy.wallet)+')';
  REP_CUST = custAll.slice().sort(function(a,b){ return (b.balance||0)-(a.balance||0); });
  paintCustRep();
  var agg = {};
  var allItems = await dbAll("sale_items");
  salesOnly.forEach(function(s){
    allItems.filter(function(i){ return i.sale_id===s.id; }).forEach(function(l){
      agg[l.name] = (agg[l.name]||0) + l.milli;
    });
  });
  var top = Object.keys(agg).map(function(k){ return { name:k, milli:agg[k] }; }).sort(function(a,b){ return b.milli-a.milli; }).slice(0,6);
  var max = top.length ? top[0].milli : 1;
  $("topReport").innerHTML = top.length ? top.map(function(t){
    return '<div class="bar-row"><span class="nm">'+esc(t.name)+'</span><span class="track"><span class="fill" style="display:block;width:'
      + Math.round(t.milli/max*100)+'%"></span></span><span class="val">'+fmtN(t.milli/1000)+'</span></div>';
  }).join("") : '<div class="empty-note">لسه مفيش مبيعات النهاردة.</div>';
  var costVal=0, sellVal=0;
  S.products.forEach(function(p){
    var q = (p.stock_milli||0)/1000;
    costVal += Math.round(p.buy_price*q); sellVal += Math.round(p.sell_price*q);
  });
  paintStockRep();
  $("stockSummary").innerHTML = 'إجمالي قيمة المخزون بسعر الشراء: <b style="color:var(--green)">'+fmtP(costVal)
    +'</b> · القيمة المتوقعة بسعر البيع: <b style="color:var(--orange)">'+fmtP(sellVal)+'</b> · هامش متوقع: <b>'+fmtP(sellVal-costVal)+'</b>';
  REP_SALES = ts.slice().sort(function(a,b){ return a.created_at<b.created_at?1:-1; });
  paintSales();
  await renderTrash();
  renderSupplierReports();
}


/* ===================== سلة المحذوفات ===================== */

async function renderTrash(){
  var anchor = $("salesBody");
  var card = anchor ? anchor.closest(".card") : null;
  if(!card) return;
  var box = $("trashCard");
  if(!box){
    box = document.createElement("div");
    box.id = "trashCard"; box.className = "card"; box.style.marginTop = "16px";
    card.parentNode.insertBefore(box, card.nextSibling);
  }
  trashPage.shown = PAGE_SIZE;
  var rows = await deletedSales();
  TRASH_ROWS = rows;
  box.innerHTML = '<div style="display:flex;align-items:center;gap:8px;margin-bottom:8px">'
    + '<b>سلة المحذوفات</b><span class="chip">'+fmtN(rows.length)+'</span></div>'
    + (rows.length
      ? '<div class="table-wrap"><table><thead><tr><th>الفاتورة</th><th>الوقت</th><th>القيمة</th><th>اتحذفت بواسطة</th><th>السبب</th><th></th></tr></thead><tbody id="trashBody"></tbody></table></div>'
      : '<div class="empty-note">مفيش فواتير محذوفة.</div>');
  if(rows.length) paintTrash();
}


async function deleteSale(id){
  var s = await dbGet("sales", id);
  if(!s || s.deleted_at || s.void) return;
  if(s.type!=="sale") return toast("المرتجعات والاستبدالات مالهاش حذف.");
  var all = await dbAll("sales");
  var linked = all.some(function(x){ return x.store_id===S.store.id && x.ref_invoice_id===id; });
  if(linked) return toast("الفاتورة رقم "+fmtN(s.invoice_no)+" عليها مرتجع أو استبدال — مش ممكن تتحذف.");
  if(s.shift_id){
    var sh = null;
    try{ sh = await dbGet("shifts", s.shift_id); }catch(e){}
    if(sh && sh.status==="closed"){
      return toast("الفاتورة رقم "+fmtN(s.invoice_no)+" تابعة لوردية مقفولة — مينفعش تتحذف. المدير يقدر يلغيها بدل كده.");
    }
  }
  var reason = window.prompt("سبب حذف الفاتورة رقم "+fmtN(s.invoice_no)+"؟", "");
  if(reason===null) return;
  reason = String(reason).trim();
  if(!reason) return toast("اكتب سبب الحذف الأول.");
  var items = (await dbAll("sale_items")).filter(function(x){ return x.sale_id===s.id; });
  try{
    await idbTx(["products","sales","audit","outbox"],"readwrite", async function(t){
      for(var i=0;i<items.length;i++){
        var it = items[i];
        var p = await idbReq(t.objectStore("products").get(it.product_id));
        if(p){ p.stock_milli = (p.stock_milli||0) + it.milli*it.factor; t.objectStore("products").put(p); }
      }
      s.deleted_at = new Date().toISOString(); s.deleted_by = S.user.name; s.delete_reason = reason;
      t.objectStore("sales").put(s);
      auditRecord(t, "delete_sale", "حذف فاتورة رقم "+s.invoice_no+" بقيمة "+fmtPnum(s.total)+" — "+reason, "invoice:"+s.invoice_no);
      if(isCloud()) outboxPut(t, "delete_sale", { id:s.id, reason:reason, deleted_by:S.user.name }, s.id);
    });
  } catch(err){ return toast(err.message||"فشل حذف الفاتورة"); }
  await loadProducts(); renderReports(); renderProducts(); renderShiftChip();
  await refreshPending(); flushOutbox(true);
  toast("اتحذفت الفاتورة رقم "+fmtN(s.invoice_no)+" ورجع المخزون — تقدر ترجّعها من سلة المحذوفات.");
}


async function restoreSale(id){
  var s = await dbGet("sales", id);
  if(!s || !s.deleted_at) return;
  var items = (await dbAll("sale_items")).filter(function(x){ return x.sale_id===s.id; });
  var prods = await dbAll("products");
  var short = items.filter(function(it){
    var p = prods.filter(function(x){ return x.id===it.product_id; })[0];
    return !p || (p.stock_milli||0) < it.milli*it.factor;
  });
  if(short.length) return toast("المخزون مش كافي لاسترجاع الفاتورة: "+short.map(function(x){ return x.name; }).join("، "));
  try{
    await idbTx(["products","sales","audit","outbox"],"readwrite", async function(t){
      for(var i=0;i<items.length;i++){
        var it = items[i];
        var p = await idbReq(t.objectStore("products").get(it.product_id));
        if(p){ p.stock_milli = (p.stock_milli||0) - it.milli*it.factor; t.objectStore("products").put(p); }
      }
      s.deleted_at = null; s.restored_at = new Date().toISOString();
      t.objectStore("sales").put(s);
      auditRecord(t, "restore_sale", "استرجاع فاتورة رقم "+s.invoice_no+" من سلة المحذوفات", "invoice:"+s.invoice_no);
      if(isCloud()) outboxPut(t, "restore_sale", { id:s.id, user_name:S.user.name }, s.id);
    });
  } catch(err){ return toast(err.message||"فشل استرجاع الفاتورة"); }
  await loadProducts(); renderReports(); renderProducts(); renderShiftChip();
  await refreshPending(); flushOutbox(true);
  toast("رجعت الفاتورة رقم "+fmtN(s.invoice_no)+" للتقارير.");
}

async function voidSale(id){
  var s = await dbGet("sales", id);
  if(!s || s.void) return;
  var items = (await dbAll("sale_items")).filter(function(x){ return x.sale_id===s.id; });
  try {
    await idbTx(["products","sales","audit","outbox"],"readwrite", async function(t){
      for(var i=0;i<items.length;i++){
        var it = items[i];
        var p = await idbReq(t.objectStore("products").get(it.product_id));
        if(p){ p.stock_milli = (p.stock_milli||0) + it.milli*it.factor; t.objectStore("products").put(p); }
      }
      s.void = true; s.voided_at = new Date().toISOString(); s.voided_by = S.user.name;
      t.objectStore("sales").put(s);
      auditRecord(t, "void", "إلغاء فاتورة رقم "+s.invoice_no+" بقيمة "+fmtPnum(s.total), "invoice:"+s.invoice_no);
      if(isCloud()) outboxPut(t, "void", { id:s.id, voided_by:S.user.name, approval:S.approval||null }, s.id);
    });
  } catch(err){ toast(err.message||"فشل إلغاء الفاتورة"); return; }
  await loadProducts();
  renderReports(); renderProducts(); renderShiftChip();
  await refreshPending(); flushOutbox(true);
  toast("اتلغت الفاتورة رقم "+fmtN(s.invoice_no)+" ورجع المخزون.");
}


/* ===================== تقارير الموردين والمشتريات ===================== */

async function renderSupplierReports(){
  if(!$("supReportsCard")) return;
  srBalPage.shown = PAGE_SIZE; srRecPage.shown = PAGE_SIZE; srByPage.shown = PAGE_SIZE;
  var ok = isCloud() && S.sbToken && navigator.onLine;
  if(!ok){
    $("srBalances").innerHTML = '<tr><td colspan="3" class="empty-note">التقارير دي بتحتاج اتصال بالإنترنت.</td></tr>';
    $("srReceipts").innerHTML = "";
    $("srBySupplier").innerHTML = "";
    $("srPurchTotal").textContent = "—";
    return;
  }
  var now = new Date();
  var from = $("srFrom").value || isoDay(new Date(now.getFullYear(), now.getMonth(), 1));
  var to = $("srTo").value || isoDay(now);
  try{
    var bal = (await sbRpc("pos_report_supplier_balances", { p_token:S.sbToken })) || [];
    var pur = await sbRpc("pos_report_purchases", { p_token:S.sbToken, p_from:from, p_to:to });

    SR_BAL = bal; SR_REC = pur.receipts || []; SR_BY = pur.by_supplier || [];
    $("srPurchTotal").textContent = fmtP(pur.total||0);
    paintSupplierReports();
  } catch(e){
    $("srBalances").innerHTML = '<tr><td colspan="3" class="empty-note">مقدرناش نجيب التقرير: '+esc(e.message||String(e))+'</td></tr>';
  }
}

$("srRun").addEventListener("click", renderSupplierReports);

export { todaySales, renderReports, voidSale };
