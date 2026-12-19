import { S } from "../config.js";
import * as PM from "../paymethods.js";
import { $, esc, fmtP, qtyLabel, toast } from "../util.js";
import { renderCart, setPayMethod, setSplitMode, updateChange } from "./cart.js";

function renderCats(){
  var cats = ["الكل"];
  S.products.forEach(function(p){ if(p.category && cats.indexOf(p.category)<0) cats.push(p.category); });
  $("catChips").innerHTML = cats.map(function(c){
    return '<button class="cat-chip'+(c===S.cat?" active":"")+'" data-cat="'+esc(c)+'">'+esc(c)+'</button>';
  }).join("");
  var bs = document.querySelectorAll(".cat-chip");
  for(var i=0;i<bs.length;i++){
    bs[i].addEventListener("click", function(){ S.cat = this.getAttribute("data-cat"); renderCats(); renderProducts(); });
  }
}

function renderProducts(){
  // البحث والباركود بيضيّقوا القائمة المحلية كل ما يتكتب حرف — من غير أي اتصال بالسيرفر
  var q = ($("searchInput").value||"").trim() || ($("barcodeInput").value||"").trim();
  // مفيش أصناف معروضة غير لما يبدأ يكتب أو يختار قسم — الشاشة بتبقى نضيفة غير كده
  var browsing = !!q || (S.cat && S.cat !== "الكل");
  if($("posIdle")) $("posIdle").classList.toggle("hidden", browsing);
  if($("prodGrid")) $("prodGrid").classList.toggle("hidden", !browsing);
  if($("catChips")) $("catChips").classList.toggle("hidden", !browsing);
  if(!browsing){
    $("prodGrid").innerHTML = "";
    $("noProd").classList.add("hidden");
    return;
  }
  var list = S.products.filter(function(p){
    return (S.cat==="الكل" || p.category===S.cat) &&
      (!q || p.name.indexOf(q)>=0 || String(p.barcode).indexOf(q)>=0 || String(p.item_code||"").indexOf(q)>=0);
  });
  $("prodGrid").innerHTML = list.map(function(p){
    var low = (p.stock_milli||0) <= (p.min_milli||0);
    var out = (p.stock_milli||0) <= 0;
    return '<button class="prod'+(out?" out":"")+'" data-pid="'+esc(p.id)+'"><span class="pname">'+esc(p.name)+'</span>'
      +'<span class="pstock'+(low?" low":"")+'">'+(out?"نفد من المخزون":"المخزون: "+qtyLabel(p.stock_milli||0, p.unit))+'</span>'
      +'<span class="pprice">'+fmtP(p.sell_price)+'</span></button>';
  }).join("");
  $("noProd").classList.toggle("hidden", list.length>0);
  var bs = document.querySelectorAll(".prod");
  for(var i=0;i<bs.length;i++){
    bs[i].addEventListener("click", function(){ addToCart(this.getAttribute("data-pid"), null); });
  }
}

$("searchInput").addEventListener("input", renderProducts);
$("barcodeInput").addEventListener("input", renderProducts);



/* باركود عادي: القارئ بيكتب الكود وينتهي بـ Enter */

$("barcodeInput").addEventListener("keydown", function(e){
  if(e.key!=="Enter") return;
  e.preventDefault();
  var code = this.value.trim();
  this.value = ""; this.focus();
  renderProducts();   // القارئ بيكتب بسرعة وينتهي بـ Enter: بعد المسح القائمة بترجع كاملة
  if(!code) return;
  var prod = S.products.filter(function(x){ return String(x.barcode)===code || String(x.item_code||"")===code; })[0];
  if(prod){ hideEncodePrompt(); addToCart(prod.id, null); toast("اتضاف: "+prod.name); }
  else showUnknownBarcode(code);
});



/* باركود مش موجود: بنعرض زرار تكويد صنف جديد بنفس الباركود، ومن غير ما نسيب الفاتورة.
   بنستخدم كارت مستقل فوق شبكة الأصناف عشان رسم الأصناف ما يمسحهوش. */
function hideEncodePrompt(){
  var el = $("encodePrompt");
  if(el){ el.remove(); }
}

function showUnknownBarcode(code){
  hideEncodePrompt();
  var grid = $("prodGrid");
  if(!grid || !grid.parentNode){ toast("الباركود ده مش موجود في أصناف المحل."); return; }
  var box = document.createElement("div");
  box.id = "encodePrompt";
  box.className = "card";
  box.style.cssText = "margin:0 0 12px;border:1px solid var(--green);background:var(--surface2)";
  box.innerHTML = '<div style="display:flex;gap:10px;align-items:center;flex-wrap:wrap">'
    + '<div style="flex:1;min-width:180px">الباركود <b dir="ltr" style="font-family:monospace">'+esc(code)+'</b> مش موجود في أصناف المحل.</div>'
    + '<button type="button" class="btn-green btn-sm" id="newFromBarcode">+ تكويد صنف جديد</button>'
    + '<button type="button" class="btn-ghost btn-sm" id="dismissEncode">إلغاء</button>'
    + '</div>';
  grid.parentNode.insertBefore(box, grid);
  var b = $("newFromBarcode");
  if(b) b.addEventListener("click", function(){
    import("./inventory.js").then(function(M){
      if(M && M.openQuickCode) M.openQuickCode({ barcode: code, thenAddToCart: true });
      else if(M && M.openProdModal) M.openProdModal(null, { barcode: code, thenAddToCart: true });
    }).catch(function(){ toast("مش قادر أفتح شاشة الصنف."); });
  });
  var d = $("dismissEncode");
  if(d) d.addEventListener("click", hideEncodePrompt);
}

function prodById(id){ return S.products.filter(function(p){ return p.id===id; })[0]; }

function addToCart(pid, milli){
  var p = prodById(pid);
  if(!p) return;
  var add = milli || 1000;
  var factor = p.unit==="carton" ? (p.carton_factor||1) : 1;
  var line = S.cart.filter(function(l){ return l.pid===pid && l.unit_price===p.sell_price; })[0];
  var have = line ? line.milli : 0;
  var needBase = (have + add) * factor;
  if(needBase > (p.stock_milli||0)){ toast("المخزون مش كافي في "+p.name+" — المتاح "+qtyLabel(p.stock_milli||0,p.unit)); return; }
  if(line) line.milli += add;
  else S.cart.push({ pid:pid, name:p.name, unit:p.unit, factor:factor, milli:add, unit_price:p.sell_price });
  renderCart();
}


var payBtns = document.querySelectorAll(".pay-btn");

/* أزرار الدفع بتترسم من قائمة طرق الدفع المحفوظة، والضغط بيتفهم بالتفويض
   عشان الأزرار الجديدة تشتغل من غير ما نربط كل زرار لوحده. */
var payWrap = document.getElementById("payMethods");
if(payWrap){
  payWrap.addEventListener("click", function(e){
    var b = e.target.closest(".pay-btn");
    if(!b) return;
    setPayMethod(b.getAttribute("data-pay"));
  });
}

var _pmSynced = false;

function renderPayButtons(){
  var wrap = document.getElementById("payMethods");
  if(!wrap) return;
  var ms = PM.activeMethods();
  wrap.innerHTML = ms.map(function(m){
    return '<button type="button" class="pay-btn'+(S.pay===m.id?" active":"")+'" data-pay="'+esc(m.id)+'">'
      + (m.icon||"•") + ' ' + esc(m.name) + '</button>';
  }).join("");
  payBtns = wrap.querySelectorAll(".pay-btn");
  if(!_pmSynced && PM.syncFromServer){
    _pmSynced = true;
    PM.syncFromServer().then(function(){
      var w2 = document.getElementById("payMethods");
      if(!w2) return;
      var ms2 = PM.activeMethods();
      w2.innerHTML = ms2.map(function(m){
        return '<button type="button" class="pay-btn'+(S.pay===m.id?" active":"")+'" data-pay="'+esc(m.id)+'">'
          + (m.icon||"•") + ' ' + esc(m.name) + '</button>';
      }).join("");
      payBtns = w2.querySelectorAll(".pay-btn");
    }).catch(function(){});
  }
}

var splitBtn = $("splitToggle");
if(splitBtn) splitBtn.addEventListener("click", function(){ setSplitMode(!S.split); });

var splitIns = document.querySelectorAll(".split-in");
for(var si=0;si<splitIns.length;si++) splitIns[si].addEventListener("input", function(){ updateChange(); });

export { renderCats, renderProducts, prodById, addToCart, payBtns, renderPayButtons };
