/* ===================== طرق الدفع =====================
   قائمة طرق الدفع بتتخزن على الجهاز لكل محل، وكل طريقة بتربط بحساب من الحسابات
   الخمسة اللي قاعدة البيانات بتعرفها (نقدي/شبكة/فيزا/محفظة/آجل) عشان التقارير
   والدرج والوردية تفضل شغالة بنفس معانيها، وأي طريقة جديدة بتظهر في الكاشير
   والفاتورة باسمها. */

import { metaGet, metaSet } from "./db.js";
import { sbRpc } from "./api.js";
import { DEFAULT_FX, S } from "./config.js";

var KEY = "pay_methods";

export var BUCKETS = [
  { id:"cash",   name:"نقدي",  icon:"💵", drawer:true,  credit:false },
  { id:"card",   name:"شبكة",  icon:"💳", drawer:false, credit:false },
  { id:"visa",   name:"فيزا",  icon:"🏦", drawer:false, credit:false },
  { id:"wallet", name:"محفظة", icon:"📱", drawer:false, credit:false },
  { id:"credit", name:"آجل",   icon:"📝", drawer:false, credit:true  }
];

var methods = null;
var serverReady = false;
var serverChecked = false;

function storeKey(){ return (S && S.store && S.store.id) ? S.store.id : "default"; }

export function defaultMethods(){
  return BUCKETS.map(function(b,i){
    return { id:b.id, name:b.name, icon:b.icon, bucket:b.id, active:true, order:i };
  });
}

export async function loadMethods(){
  var all = null;
  try { all = await metaGet(KEY); } catch(e){ all = null; }
  all = all || {};
  var list = all[storeKey()];
  if(!list || !list.length) list = defaultMethods();
  methods = list.slice().sort(function(a,b){ return (a.order||0)-(b.order||0); });
  return methods;
}

export function list(){ return methods || defaultMethods(); }
export function activeMethods(){ return list().filter(function(m){ return m.active !== false; }); }
export function byId(id){ return list().filter(function(m){ return m.id === id; })[0] || null; }
export function bucketOf(id){ var m = byId(id); return m ? (m.bucket || m.id) : id; }
export function isCreditId(id){ return bucketOf(id) === "credit"; }
export function isDrawerId(id){ var m = byId(id); return m ? !!m.drawer : bucketOf(id) === "cash"; }
export function label(id){
  var m = byId(id);
  if(m) return m.name;
  var b = BUCKETS.filter(function(x){ return x.id === id; })[0];
  return b ? b.name : (id || "");
}
export function iconOf(id){ var m = byId(id); return m ? (m.icon || "•") : "•"; }

export async function saveMethods(newList){
  var clean = newList.map(function(m,i){
    var bucket = (BUCKETS.filter(function(b){ return b.id === m.bucket; })[0] ? m.bucket : "cash");
    var isCash = (m.is_cash != null) ? !!m.is_cash : (bucket === "cash");
    var isCredit = (m.is_credit != null) ? !!m.is_credit : (bucket === "credit");
    return { id:m.id, name:String(m.name||"").trim() || "طريقة", icon:m.icon || "•",
             bucket:(serverReady ? m.id : bucket), is_cash:isCash, is_credit:isCredit,
             active:m.active !== false, order:i };
  });
  methods = clean;
  var srv = await saveMethodsServer(clean);
  if(srv) return srv;
  var all = null;
  try { all = await metaGet(KEY); } catch(e){ all = null; }
  all = all || {};
  all[storeKey()] = clean;
  await metaSet(KEY, all);
  return methods;
}

export function newMethodId(){ return "pm_" + Math.random().toString(36).slice(2,9); }


/* ============ المزامنة مع السيرفر ============
   لو قاعدة بيانات المحل فيها جدول طرق الدفع (النسخة الجديدة) بنقرأ ونكتب هناك
   عشان كل الأجهزة تشوف نفس القائمة. لو الجدول لسه مش موجود (محل قديم) بنشتغل
   على الجهاز وبنجمّع الطرق على حساباتها الخمسة زي الأول. */
export function isServerReady(){ return serverReady; }

export async function syncFromServer(){
  if(serverChecked) return methods;
  serverChecked = true;
  try{
    if(!(S && S.sbToken)) return methods;
    var r = await sbRpc("pos_pay_methods_list", { p_token:S.sbToken });
    var ms = (r && r.methods) || null;
    if(ms && ms.length){
      serverReady = true;
      methods = ms.map(function(m,i){
        return { id:m.key, name:m.name, icon:m.icon || "•", bucket:m.key,
                 is_cash:!!m.is_cash, is_credit:!!m.is_credit, active:m.active !== false, order:(m.sort==null?i:m.sort) };
      });
      try{ await saveLocal(methods); }catch(e){}
    }
  }catch(e){ serverReady = false; }
  return methods;
}

async function saveLocal(list){
  var all = null;
  try { all = await metaGet(KEY); } catch(e){ all = null; }
  all = all || {};
  all[storeKey()] = list;
  await metaSet(KEY, all);
}

export async function saveMethodsServer(list){
  if(!serverReady) return null;
  try{
    var payload = { methods: list.map(function(m,i){
      return { key:m.id, name:m.name, icon:m.icon, is_cash:!!m.is_cash, is_credit:!!m.is_credit, sort:i, active:m.active !== false };
    })};
    var r = await sbRpc("pos_pay_methods_save", { p_token:S.sbToken, p_payload:payload });
    var ms = (r && r.methods) || null;
    if(ms && ms.length){
      methods = ms.map(function(m,i){
        return { id:m.key, name:m.name, icon:m.icon || "•", bucket:m.key,
                 is_cash:!!m.is_cash, is_credit:!!m.is_credit, active:m.active !== false, order:(m.sort==null?i:m.sort) };
      });
      try{ await saveLocal(methods); }catch(e){}
      return methods;
    }
  }catch(e){}
  return null;
}

export function isCashKey(k){ var m = byId(k); if(m) return !!m.is_cash || m.id === "cash"; return k === "cash"; }
export function isCreditKey(k){ var m = byId(k); if(m) return !!m.is_credit || m.id === "credit"; return k === "credit"; }
export function keyFor(id){ var m = byId(id); return m ? m.id : id; }

/* ===================== العملة التانية =====================
   الجنيه هو عملة الأساس: الأسعار والإجمالي والتقارير كلها بالجنيه (قرش).
   العملة التانية اختيارية: بتتعرض جنب الإجمالي، والعميل يقدر يدفع نقدي بيها
   وبتتحوّل لجنيه بسعر الصرف اليدوي عشان حساب الباقي (الباقي بالجنيه).
   الإعدادات بتتحفظ على الجهاز لكل محل زي طرق الدفع، لأن بيانات المحل
   بتتستبدل من السيرفر عند تسجيل الدخول. */

var FX_KEY = "fx_currency";
var fxCfg = null;
var fxLoadedFor = null;

export function fxClean(o){
  o = o || {};
  var rate = Number(o.rate);
  return {
    enabled: !!o.enabled,
    code: String(o.code || DEFAULT_FX.code).trim().toUpperCase().slice(0, 8) || DEFAULT_FX.code,
    name: String(o.name || "").trim().slice(0, 40),
    symbol: String(o.symbol || "").trim().slice(0, 8),
    rate: (isFinite(rate) && rate > 0) ? Math.round(rate * 10000) / 10000 : 0
  };
}

export async function loadFx(force){
  if(!force && fxLoadedFor === storeKey() && fxCfg) return fxCfg;
  var all = null;
  try { all = await metaGet(FX_KEY); } catch(e){ all = null; }
  all = all || {};
  fxCfg = fxClean(all[storeKey()] || DEFAULT_FX);
  fxLoadedFor = storeKey();
  return fxCfg;
}

export function fx(){
  if(fxCfg && fxLoadedFor === storeKey()) return fxCfg;
  return fxClean(DEFAULT_FX);
}

export async function saveFx(cfg){
  fxCfg = fxClean(cfg);
  fxLoadedFor = storeKey();
  var all = null;
  try { all = await metaGet(FX_KEY); } catch(e){ all = null; }
  all = all || {};
  all[storeKey()] = fxCfg;
  await metaSet(FX_KEY, all);
  return fxCfg;
}

export function fxOn(){ var f = fx(); return !!(f.enabled && f.rate > 0 && f.code); }
export function fxLabel(){ var f = fx(); return f.name || f.code; }
/* تحويلات: الجنيه بالقرش زي باقي النظام، والعملة التانية برقمين عشريين */
export function fxFromEgp(pi){ var f = fx(); if(!(f.rate > 0)) return 0; return Math.round((Number(pi||0) / 100 / f.rate) * 100) / 100; }
export function fxToEgpPi(amount){ var f = fx(); if(!(f.rate > 0)) return 0; return Math.round(Number(amount||0) * f.rate * 100); }
export function fmtFx(amount){
  var f = fx();
  var n = Number(amount||0).toLocaleString("ar-EG", { minimumFractionDigits:2, maximumFractionDigits:2 });
  return n + " " + (f.symbol || f.code);
}
