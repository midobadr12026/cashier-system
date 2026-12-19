
/* ------------------------- الحالة ------------------------- */

// رقم إصدار الكاشير — بيتغيّر مع كل نشرة، ولازم يطابق BUILD في sw.js
var APP_VERSION = "2026-12-19.48";

var DEFAULT_CFG = {
  /* باركود الميزان: إعدادات جهاز محلية بتتحفظ مع cfg وبتتعدّل من الإعدادات */
  scale_enabled: true,
  scale_prefix: "2",
  scale_format: "weight",
  scale_item_digits: 5,
  sb_url: "https://javdpzrooqbubpxcsvas.supabase.co",
  sb_key: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImphdmRwenJvb3FidWJweGNzdmFzIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTc2MjA2NDcsImV4cCI6MjExMzE5NjY0N30.i_KiUAn6W0KsWo2zPvelKk49cHEZWeDXNNvFKT4Twaw"
};


var S = {
  mode:"local",
  store:null,
  user:null,
  users:[],
  products:[],
  shift:null,
  cart:[],
  ret:null,
  retSel:{},
  ex:null,
  pay:"cash",
  split:false,
  cat:"الكل",
  view:"pos",
  managerUntil:0,
  pending:0,
  online:navigator.onLine,
  sbToken:null,
  perms:[],
  permSet:{},
  offlineLogin:false,
  offlinePass:null,
  offlinePin:null,
  cfg:{},
  lastTotals:null
};

/* الصلاحيات: السيرفر هو الحكم، والافتراضي هنا لو مفيش اتصال */
function can(perm){
  if(S.permSet && S.permSet[perm]) return true;
  return !!(S.user && S.user.role==="manager");
}

/* العملة التانية (اختيارية): الجنيه هو الأساس دايماً، ودي بس للعرض والدفع النقدي
   بعملة تانية بسعر صرف يدوي. الإعدادات الفعلية بتتحفظ على الجهاز لكل محل
   (paymethods.js) — دي القيم الافتراضية بس. rate = جنيه لكل وحدة واحدة. */
var DEFAULT_FX = { enabled:false, code:"USD", name:"دولار أمريكي", symbol:"$", rate:0 };

export { APP_VERSION, DEFAULT_CFG, DEFAULT_FX, S, can };
