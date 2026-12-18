import { flushOutbox, loadProducts } from "./api.js";
import { APP_VERSION, DEFAULT_CFG, S } from "./config.js";
import { dbAll, dbGet, dbPut, metaGet, openDB } from "./db.js";
import { calcTotals } from "./money.js";
import { renderAll, switchView } from "./router.js";
import { $, esc } from "./util.js";
import { addToCart } from "./views/cashier.js";
import { restoreRemember, startSession } from "./auth.js";
import { showSetup, showStoreLogin } from "./views/setup.js";


/* سقف زمني محلي — عشان الملف ده مايعتمدش على تصدير جديد في api.js */
function withTimeout(p, ms){
  return new Promise(function(resolve, reject){
    var done = false;
    var t = setTimeout(function(){ if(!done){ done = true; reject(new Error("انتهت مهلة الاتصال بالسيرفر")); } }, ms || 8000);
    Promise.resolve(p).then(
      function(v){ if(!done){ done = true; clearTimeout(t); resolve(v); } },
      function(e){ if(!done){ done = true; clearTimeout(t); reject(e); } }
    );
  });
}


/* ===================== بدء التشغيل ===================== */

var bootStep = "البداية";
var bootDone = false;

function bootMark(step){
  bootStep = step;
  try{ console.log("[boot] " + step); }catch(e){}
}

function bootFinish(){ bootDone = true; }

/* شاشة النجاة: لو التحميل عدّى ٤ ثواني، بنطلّع زر إعادة المحاولة — مفيش شاشة ميتة */
function bootWatchdog(){
  setTimeout(async function(){
    if(bootDone) return;
    var b = $("bootScreen");
    if(!b || b.classList.contains("hidden")) return;
    try{ console.log("[boot] واقف عند: " + bootStep); }catch(e){}
    // محاولة نجاة: نفتح بالبيانات المحفوظة على الجهاز بدل ما الشاشة تفضل واقفة
    try{
      await dbAll("stores");
      if(S.store && S.user){ await startSession(); bootFinish(); return; }
      bootFinish(); showStoreLogin(); return;
    }catch(e){}
    var slow = $("bootSlow");
    if(slow) slow.classList.remove("hidden");
  }, 4000);
}

async function boot(){
  bootWatchdog();
  try {
    if($("buildStamp")) $("buildStamp").textContent = "إصدار " + APP_VERSION;
    bootMark("فتح قاعدة البيانات");
    await openDB();
    bootMark("قراءة الإعدادات");
    S.mode = await metaGet("mode", (DEFAULT_CFG.sb_url && DEFAULT_CFG.sb_key) ? "supabase" : "local");
    S.cfg = Object.assign({}, DEFAULT_CFG, await metaGet("cfg",{}) || {});
    bootMark("قراءة المحلات المحفوظة");
    var stores = await dbAll("stores");
    var cloud = !!(S.cfg.sb_url && S.cfg.sb_key);
    if(!stores.length && !cloud){ bootMark("شاشة التهيئة"); bootFinish(); showSetup(); return; }
    bootMark("استرجاع الجلسة");
    // «تذكرني»: بنفتح من البيانات المحفوظة بسقف زمني — أي تعليق في الشبكة مايقفلش الشاشة
    var restored = false;
    try { restored = await withTimeout(restoreRemember(), 5000); }
    catch(e){
      restored = false;
      if(S.store && S.user){ try{ await startSession(); restored = true; }catch(_){} }
    }
    bootMark(restored ? "التطبيق جاهز" : "شاشة دخول المحل");
    bootFinish();
    if(restored) return;
    showStoreLogin();
  } catch(e){
    bootFinish();
    $("bootScreen").innerHTML = '<div class="auth-card"><h2 style="color:var(--red)">تعذّر فتح قاعدة البيانات</h2><p class="auth-sub">'
      + esc(e.message||e) + '</p><button class="btn-green" id="bootRetryBtn2" style="width:100%;margin-top:12px">إعادة المحاولة</button></div>';
    var r2 = $("bootRetryBtn2"); if(r2) r2.addEventListener("click", hardReload);
  }
}

/* إعادة تحميل حقيقية: نفكّ الكاش وعامل الخدمة، عشان أي نسخة قديمة عالقة ماتفضلش تتحمّل */
async function hardReload(){
  try{ if(navigator.serviceWorker){ var rs = await navigator.serviceWorker.getRegistrations(); for(var i=0;i<rs.length;i++){ try{ await rs[i].unregister(); }catch(e){} } } }catch(e){}
  try{ if(window.caches){ var ks = await caches.keys(); for(var j=0;j<ks.length;j++){ try{ await caches.delete(ks[j]); }catch(e){} } } }catch(e){}
  location.replace(location.pathname + "?fresh=" + Date.now());
}

var _br = $("bootRetryBtn");
if(_br) _br.addEventListener("click", hardReload);

/* تسجيل عامل الخدمة: بيخلي الكاشير يفتح من غير نت بعد أول زيارة.
   في نسخة الملف الواحد (file://) بنسيبها — مفيش service worker من غير سيرفر. */
if("serviceWorker" in navigator && location.protocol.indexOf("http") === 0 && !document.documentElement.hasAttribute("data-offline-build")){
  window.addEventListener("load", function(){
    navigator.serviceWorker.register(new URL("sw.js", document.baseURI).href).catch(function(){ /* مش مشكلة: التطبيق شغال عادي */ });
    // نسخة جديدة من عامل الخدمة مسكت الصفحة: تحديث واحد عشان الملفات تبقى كلها من نفس الإصدار
    var hadCtl = !!navigator.serviceWorker.controller;
    navigator.serviceWorker.addEventListener("controllerchange", function(){
      if(!hadCtl){ hadCtl = true; return; }
      try{
        if(sessionStorage.getItem("pos_sw_reloaded")==="1") return;
        sessionStorage.setItem("pos_sw_reloaded","1");
      }catch(e){}
      location.reload();
    });
  });
}

// خطاف تشخيص: الكود القديم كان كله على window، وده بيخلي أدوات الفحص تقرا الحالة
window.POS = { S, dbAll, dbGet, dbPut, addToCart, switchView, renderAll, flushOutbox, loadProducts, calcTotals };

boot();


export { boot };


/* ===== تحسينات الهاتف: الشريط السفلي، الدرج، شريط السلة ===== */
(function(){
  var side = document.querySelector(".sidebar");
  var bar  = document.getElementById("mobileBar");
  var bd   = document.getElementById("drawerBackdrop");
  var cb   = document.getElementById("cartBar");
  if(!side || !bar || !bd) return;

  var MQ = window.matchMedia("(max-width:760px)");
  function isPhone(){ return MQ.matches; }
  var appEl = document.getElementById("app");
  function syncNav(){
    var authed = appEl && !appEl.classList.contains("hidden");
    bar.style.display = (authed && isPhone()) ? "flex" : "none";
  }
  if(MQ.addEventListener) MQ.addEventListener("change", syncNav);
  else if(MQ.addListener) MQ.addListener(syncNav);
  setInterval(syncNav, 400);
  syncNav();

  function openDrawer(on){
    side.classList.toggle("open", on);
    bd.classList.toggle("hidden", !on);
  }
  function setActive(v){
    var bs = bar.querySelectorAll(".mb-btn");
    for(var i=0;i<bs.length;i++) bs[i].classList.toggle("active", bs[i].getAttribute("data-target")===v);
  }
  bar.addEventListener("click", function(e){
    var b = e.target.closest(".mb-btn");
    if(!b) return;
    if(b.id==="mbMore"){ openDrawer(!side.classList.contains("open")); return; }
    var v = b.getAttribute("data-target");
    var src = document.querySelector('#mainNav .nav-btn[data-view="'+v+'"]');
    if(src) src.click();
    openDrawer(false);
    setActive(v);
  });
  bd.addEventListener("click", function(){ openDrawer(false); });

  if(!cb) return;
  cb.addEventListener("click", function(){
    var card = document.querySelector(".cart-card");
    if(card) card.scrollIntoView({behavior:"smooth", block:"start"});
  });
  var cnt = cb.querySelector(".cb-count"), tot = cb.querySelector(".cb-total");
  setInterval(function(){
    var pos = document.getElementById("view-pos");
    var onPos = pos && !pos.classList.contains("hidden");
    var n = (S && S.cart) ? S.cart.length : 0;
    if(!onPos || !n || !isPhone()){ cb.classList.add("hidden"); cb.style.display = "none"; return; }
    cb.classList.remove("hidden");
    cb.style.display = "flex";
    cnt.textContent = n;
    var g = document.getElementById("tGrand");
    tot.textContent = g ? g.textContent : "";
  }, 400);
})();

/* تعليم الجداول العريضة على الهاتف عشان يظهر تنبيه السحب */
(function(){
  function mark(){
    var mobile = window.matchMedia("(max-width:760px)").matches;
    var wraps = document.querySelectorAll(".table-wrap");
    for(var i=0;i<wraps.length;i++){
      var w = wraps[i], t = w.querySelector("table");
      if(!t){ continue; }
      var wide = t.scrollWidth > w.clientWidth + 4;
      if(mobile && wide) w.setAttribute("data-scrollable","1"); else w.removeAttribute("data-scrollable");
    }
  }
  window.addEventListener("resize", function(){ setTimeout(mark,150); });
  setInterval(mark, 1200);
})();

/* إخفاء شريط التنقل قبل تسجيل الدخول (شاشات الدخول/التهيئة) */
(function(){
  var appEl = document.getElementById("app");
  function sync(){
    if(!appEl) return;
    var authed = !appEl.classList.contains("hidden");
    document.body.classList.toggle("no-app-chrome", !authed);
    if(!authed){
      var nb = document.getElementById("mobileBar"); if(nb) nb.style.display = "none";
      var side = document.querySelector(".sidebar");
      if(side && side.classList.contains("open")){ side.classList.remove("open"); }
      var bd = document.getElementById("drawerBackdrop");
      if(bd) bd.classList.add("hidden");
    }
  }
  sync();
  setInterval(sync, 300);
})();

/* تحميل طرق الدفع المحفوظة قبل أول رسم لأزرار الدفع */
import("./paymethods.js").then(function(PM){
  return PM.loadMethods().then(function(){ return import("./views/cashier.js"); })
    .then(function(C){ if(C && C.renderPayButtons) C.renderPayButtons(); });
}).catch(function(){});
