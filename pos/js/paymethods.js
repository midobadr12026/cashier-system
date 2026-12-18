/* ===================== طرق الدفع =====================
   قائمة طرق الدفع بتتخزن على الجهاز لكل محل، وكل طريقة بتربط بحساب من الحسابات
   الخمسة اللي قاعدة البيانات بتعرفها (نقدي/شبكة/فيزا/محفظة/آجل) عشان التقارير
   والدرج والوردية تفضل شغالة بنفس معانيها، وأي طريقة جديدة بتظهر في الكاشير
   والفاتورة باسمها. */

import { metaGet, metaSet } from "./db.js";
import { S } from "./config.js";

var KEY = "pay_methods";

export var BUCKETS = [
  { id:"cash",   name:"نقدي",  icon:"💵", drawer:true,  credit:false },
  { id:"card",   name:"شبكة",  icon:"💳", drawer:false, credit:false },
  { id:"visa",   name:"فيزا",  icon:"🏦", drawer:false, credit:false },
  { id:"wallet", name:"محفظة", icon:"📱", drawer:false, credit:false },
  { id:"credit", name:"آجل",   icon:"📝", drawer:false, credit:true  }
];

var methods = null;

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
    return { id:m.id, name:String(m.name||"").trim() || "طريقة", icon:m.icon || "•",
             bucket:(BUCKETS.filter(function(b){ return b.id === m.bucket; })[0] ? m.bucket : "cash"),
             active:m.active !== false, order:i };
  });
  methods = clean;
  var all = null;
  try { all = await metaGet(KEY); } catch(e){ all = null; }
  all = all || {};
  all[storeKey()] = clean;
  await metaSet(KEY, all);
  return methods;
}

export function newMethodId(){ return "pm_" + Math.random().toString(36).slice(2,9); }
