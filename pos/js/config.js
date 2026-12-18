
/* ------------------------- الحالة ------------------------- */

// رقم إصدار الكاشير — بيتغيّر مع كل نشرة، ولازم يطابق BUILD في sw.js
var APP_VERSION = "2026-12-19.26";

var DEFAULT_CFG = {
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

/* مفيش صلاحيات في المشروع: كل مستخدم بيشوف ويعمل كل حاجة.
   السيرفر كمان بقى مش بيمنع أي عملية (has_perm بترجع true). */
function can(perm){ return true; }

export { APP_VERSION, DEFAULT_CFG, S, can };
