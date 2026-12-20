// Dependency-free tests for the cashier system. Run: node tests/run.mjs
//
// Why extraction instead of `import`? The app files are ES modules but the
// repo has no package.json with "type":"module", and js/money.js imports
// js/config.js which touches `navigator` at top level — so importing the
// modules directly fails on Node 20 (CI). Instead we read the real source
// file, extract the pure function declarations verbatim, and evaluate them
// with stub globals (e.g. `S`). No re-implementation: if the app code
// changes behaviour, these tests see the change.
//
// In the cashier-system repo the same suite runs against both copies of
// the app (root js/ and pos/js/) so divergence between them is caught.

import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const repoRoot = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const roots = [{ label: "root", dir: repoRoot }];
if (fs.existsSync(path.join(repoRoot, "pos", "js", "util.js"))) {
  roots.push({ label: "pos", dir: path.join(repoRoot, "pos") });
}

/* ---------------- tiny harness ---------------- */

let passed = 0, failed = 0, skipped = 0;
const failures = [];

async function test(name, fn) {
  try {
    await fn();
    passed++;
    console.log("PASS " + name);
  } catch (err) {
    failed++;
    failures.push(name);
    console.log("FAIL " + name + " :: " + (err && err.message ? err.message : err));
  }
}

function skip(name, reason) {
  skipped++;
  console.log("SKIP " + name + " :: " + reason);
}

/* ---------------- source extraction ----------------
   Brace-matching scanner that skips strings, template literals, comments
   and regex literals. Handles:
     function name(...) { ... }          (optionally export/async)
     const|let|var name = ...;           (arrow or function expression)
   Returns the verbatim source, or null if not found. */

function scan(src, start, stopAt) {
  // Walk from `start`; stopAt(ch, depth) returning true ends the scan
  // (index of that char is returned). Tracks (), [], {} depth.
  let depth = 0, i = start, prev = ""; // prev significant char / word
  while (i < src.length) {
    const ch = src[i], next = src[i + 1] || "";
    if (ch === "/" && next === "/") { // line comment
      const e = src.indexOf("\n", i);
      i = e === -1 ? src.length : e;
      continue;
    }
    if (ch === "/" && next === "*") { // block comment
      const e = src.indexOf("*/", i + 2);
      i = e === -1 ? src.length : e + 2;
      continue;
    }
    if (ch === "'" || ch === '"' || ch === "`") { // string / template
      i++;
      while (i < src.length && src[i] !== ch) {
        if (src[i] === "\\") i++;
        i++;
      }
      i++;
      prev = ch;
      continue;
    }
    if (ch === "/" && (prev === "" || "(,=:[!&|?{};+-*%<>^~".includes(prev) ||
        /^(return|typeof|case|in|of|new|delete|void|instanceof)$/.test(prev))) {
      // regex literal: consume to closing /, honouring [classes] and escapes
      i++;
      let inClass = false;
      while (i < src.length) {
        const c = src[i];
        if (c === "\\") { i += 2; continue; }
        if (c === "[") inClass = true;
        else if (c === "]") inClass = false;
        else if (c === "/" && !inClass) break;
        else if (c === "\n") break; // not a regex after all
        i++;
      }
      i++; // closing /
      while (i < src.length && /[a-z]/i.test(src[i])) i++; // flags
      prev = "/";
      continue;
    }
    if (/[A-Za-z_$]/.test(ch)) { // identifier / keyword
      let j = i;
      while (j < src.length && /[A-Za-z0-9_$]/.test(src[j])) j++;
      prev = src.slice(i, j);
      i = j;
      continue;
    }
    if (stopAt && stopAt(ch, depth)) return i;
    if (ch === "(" || ch === "[" || ch === "{") depth++;
    else if (ch === ")" || ch === "]" || ch === "}") depth--;
    if (!/\s/.test(ch)) prev = ch;
    i++;
  }
  return -1;
}

function extractFn(src, name) {
  const esc = name.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  let m = new RegExp("(?:export\\s+)?(?:async\\s+)?function\\s+" + esc + "\\s*\\(").exec(src);
  if (m) {
    const parenOpen = src.indexOf("(", m.index);
    const parenClose = scan(src, parenOpen + 1, (ch, d) => ch === ")" && d === 0);
    if (parenClose === -1) return null;
    const braceOpen = src.indexOf("{", parenClose);
    if (braceOpen === -1) return null;
    const braceClose = scan(src, braceOpen + 1, (ch, d) => ch === "}" && d === 0);
    if (braceClose === -1) return null;
    return src.slice(m.index, braceClose + 1).replace(/^export\s+/, "");
  }
  m = new RegExp("(?:export\\s+)?(?:const|let|var)\\s+" + esc + "\\s*=").exec(src);
  if (m) {
    const semi = scan(src, m.index, (ch, d) => ch === ";" && d === 0);
    if (semi === -1) return null;
    return src.slice(m.index, semi + 1).replace(/^export\s+/, "");
  }
  return null;
}

// Extract `names` from a file and evaluate them with stub globals.
// Returns { fns: {name: fn|null}, missing: [names not found] }.
function loadFns(file, names, globals) {
  globals = globals || {};
  let src = "";
  try { src = fs.readFileSync(file, "utf8"); } catch (e) { /* missing file */ }
  const found = [], missing = [];
  for (const n of names) {
    const code = src ? extractFn(src, n) : null;
    if (code) found.push({ name: n, code });
    else missing.push(n);
  }
  const fns = {};
  for (const n of names) fns[n] = null;
  if (found.length) {
    const body = found.map((f) => f.code).join("\n") +
      "\nreturn {" + found.map((f) => f.name + ": " + f.name).join(", ") + "};";
    const factory = new Function(...Object.keys(globals), body);
    Object.assign(fns, factory(...Object.values(globals)));
  }
  return { fns, missing, src };
}

/* ---------------- suite (runs once per app copy) ---------------- */

async function runSuite(root) {
  const L = "[" + root.label + "] ";
  const js = (...p) => path.join(root.dir, "js", ...p);

  /* ----- js/util.js : Arabic normalization + pure helpers ----- */
  const util = loadFns(js("util.js"),
    ["normAr", "parseMoney", "parseQty", "esc", "isoDay", "unitLabel"]);
  if (util.missing.length) {
    await test(L + "util.js pure helpers extractable", () => {
      assert.fail("not found in js/util.js: " + util.missing.join(", "));
    });
  } else {
    const { normAr, parseMoney, parseQty, esc, isoDay, unitLabel } = util.fns;

    await test(L + "normAr ة/ه", () => {
      assert.equal(normAr("مدرسة"), "مدرسه");
      assert.equal(normAr("مدرسه"), normAr("مدرسة"));
    });
    await test(L + "normAr همزات (إ أ آ)", () => {
      assert.equal(normAr("إسلام"), "اسلام");
      assert.equal(normAr("أحمد"), "احمد");
      assert.equal(normAr("آمن"), "امن");
    });
    await test(L + "normAr تشكيل وتطويل", () => {
      assert.equal(normAr("مُحَمَّد"), "محمد");
      assert.equal(normAr("محمـــد"), "محمد");
    });
    await test(L + "normAr أرقام عربية وفارسية", () => {
      assert.equal(normAr("١٢٣٤٥"), "12345");
      assert.equal(normAr("۱۲۳۴۵"), "12345");
      assert.equal(normAr("سكر ٥ كيلو"), "سكر 5 كيلو");
    });
    await test(L + "normAr ى/ي وؤ/ئ", () => {
      assert.equal(normAr("على"), "علي");
      assert.equal(normAr("مؤمن"), "مومن");
      assert.equal(normAr("سائل"), "سايل");
    });
    await test(L + "normAr null/trim/lowercase", () => {
      assert.equal(normAr(null), "");
      assert.equal(normAr(undefined), "");
      assert.equal(normAr("  ABC "), "abc");
    });
    await test(L + "parseMoney -> piasters", () => {
      assert.equal(parseMoney("12.50"), 1250);
      assert.equal(parseMoney("1,234.56"), 123456);
      assert.equal(parseMoney("0.01"), 1);
      assert.equal(parseMoney(""), 0);
      assert.equal(parseMoney("abc"), 0);
      assert.equal(parseMoney(null), 0);
    });
    await test(L + "parseQty -> milli", () => {
      assert.equal(parseQty("1.250"), 1250);
      assert.equal(parseQty("3"), 3000);
      assert.equal(parseQty(""), 0);
      assert.equal(parseQty(null), 0);
    });
    await test(L + "esc HTML-escapes", () => {
      assert.equal(esc('<a href="x">&'), "&lt;a href=&quot;x&quot;&gt;&amp;");
      assert.equal(esc(null), "");
    });
    await test(L + "isoDay / unitLabel", () => {
      assert.equal(isoDay(new Date(2026, 0, 5)), "2026-01-05");
      assert.equal(unitLabel("kg"), "كيلو");
      assert.equal(unitLabel("carton"), "كرتونة");
      assert.equal(unitLabel("piece"), "قطعة");
    });
  }

  /* ----- scale barcode (added in parallel; guarded) ----- */
  const scale = loadFns(js("util.js"), ["parseScaleBarcode"]);
  if (!scale.fns.parseScaleBarcode) {
    skip(L + "parseScaleBarcode", "not present in js/util.js yet");
  } else {
    const parse = scale.fns.parseScaleBarcode;
    // Example from the spec: prefix 2, item 00123, weight 01500 g => qty 1.5.
    // Exact layout/signature may vary, so try the plausible encodings and
    // result shapes; pass if any yields item 123 with qty 1.5 (or 1500 g/milli).
    const ean13 = (base12) => {
      let s = 0;
      for (let i = 0; i < 12; i++) s += Number(base12[i]) * (i % 2 ? 3 : 1);
      return base12 + String((10 - (s % 10)) % 10);
    };
    const codes = [
      "2001230015000",                  // 2 + 00123 + 001500 (6-digit grams) + check
      "20012301500",                    // 2 + 00123 + 01500
      ean13("200012301500"),            // 20 + 00123 + 01500 + check
      ean13("210012301500"),            // 21 + 00123 + 01500 + check
      "200123015000",                   // 2 + 00123 + 01500 + check(0)
    ];
    const argSets = (code) => [
      [code], [code, { prefix: "2" }], [code, "2"],
      [code, { scalePrefix: "2", prefix: "2" }],
    ];
    const qtyOk = (r) => r && typeof r === "object" && (
      r.qty === 1.5 || r.quantity === 1.5 || r.weightKg === 1.5 ||
      r.weight_kg === 1.5 || r.weight === 1.5 || r.weight === 1500 ||
      r.milli === 1500 || r.qtyMilli === 1500 || r.grams === 1500 ||
      r.weight_g === 1500);
    const itemOk = (r) => {
      const v = r.item ?? r.itemCode ?? r.code ?? r.plu ?? r.sku ??
        r.productCode ?? r.barcode;
      return v == null || String(v).includes("123");
    };
    await test(L + "parseScaleBarcode prefix2 item00123 weight01500g => qty 1.5", async () => {
      for (const code of codes) {
        for (const args of argSets(code)) {
          let r;
          try { r = await parse(...args); } catch (e) { continue; }
          if (qtyOk(r) && itemOk(r)) return;
        }
      }
      assert.fail("no candidate encoding parsed to item 123 / qty 1.5 — " +
        "check the function's expected layout/signature");
    });
    await test(L + "parseScaleBarcode rejects non-scale barcode", async () => {
      let r;
      try { r = await parse("1234567890123"); } catch (e) { return; }
      assert.ok(!r || r.isScale === false || !qtyOk(r),
        "ordinary barcode should not parse as scale: " + JSON.stringify(r));
    });
    await test(L + "parseScaleBarcode exact shape / cfg gates", async () => {
      // Current implementation: 13 digits, prefix "2", 5-digit item,
      // 6-digit gram value, trailing check digit (not validated).
      const r = await parse("2001230015000");
      assert.equal(r.itemCode, "00123");
      assert.equal(r.qty, 1.5);
      assert.equal(r.milli, 1500);
      assert.equal(await parse("2001230015000", { scale_enabled: false }), null);
      assert.equal(await parse("200123001500"), null); // 12 digits
      assert.equal(await parse("3001230015000"), null); // wrong prefix
      const price = await parse("2001230015000", { scale_format: "price" });
      assert.equal(price.kind, "price");
      assert.equal(price.amount, 1500);
    });
  }

  /* ----- js/money.js : line totals, invoice totals, payments ----- */
  const S = { store: { vat_bp: 1400, vat_mode: "included" }, products: [], promos: [] };
  const money = loadFns(js("money.js"),
    ["vatBp", "vatMode", "lineTotal", "calcTotals", "payLabel", "salePayments"],
    { S });
  if (money.missing.length) {
    await test(L + "money.js helpers extractable", () => {
      assert.fail("not found in js/money.js: " + money.missing.join(", "));
    });
  } else {
    const { lineTotal, calcTotals, payLabel, salePayments } = money.fns;

    await test(L + "lineTotal = round(unit_price * milli / 1000)", () => {
      assert.equal(lineTotal({ unit_price: 1000, milli: 1500 }), 1500);
      assert.equal(lineTotal({ unit_price: 333, milli: 1500 }), 500); // 499.5 rounds up
      assert.equal(lineTotal({ unit_price: 1, milli: 499 }), 0);
      assert.equal(lineTotal({ unit_price: 1, milli: 500 }), 1);
      assert.equal(lineTotal({ unit_price: 2500, milli: 3000 }), 7500);
    });
    await test(L + "calcTotals VAT included (14%)", () => {
      S.store = { vat_bp: 1400, vat_mode: "included" };
      const t = calcTotals([{ unit_price: 11400, milli: 1000 }], 0, 0, 0);
      assert.equal(t.subtotal, 11400);
      assert.equal(t.total, 11400);
      assert.equal(t.vat, 1400);
    });
    await test(L + "calcTotals VAT added (14%)", () => {
      S.store = { vat_bp: 1400, vat_mode: "added" };
      const t = calcTotals([{ unit_price: 10000, milli: 1000 }], 0, 0, 0);
      assert.equal(t.net, 10000);
      assert.equal(t.vat, 1400);
      assert.equal(t.total, 11400);
    });
    await test(L + "calcTotals discounts sum and cap at subtotal", () => {
      S.store = { vat_bp: 1400, vat_mode: "included" };
      const t = calcTotals([{ unit_price: 10000, milli: 1000 }], 1000, 500, 250);
      assert.equal(t.disc, 1750);
      assert.equal(t.net, 8250);
      assert.equal(t.total, 8250);
      assert.equal(t.vat, 1013); // round(8250 * 1400 / 11400)
      const capped = calcTotals([{ unit_price: 5000, milli: 1000 }], 999999, 0, 0);
      assert.equal(capped.disc, 5000);
      assert.equal(capped.total, 0);
      const neg = calcTotals([{ unit_price: 5000, milli: 1000 }], -100, 0, 0);
      assert.equal(neg.disc, 0);
      assert.equal(neg.total, 5000);
    });
    await test(L + "calcTotals empty cart", () => {
      const t = calcTotals([], 100, 0, 0);
      assert.equal(t.subtotal, 0);
      assert.equal(t.total, 0);
      assert.equal(t.vat, 0);
    });
    await test(L + "payLabel / salePayments", () => {
      assert.equal(payLabel("cash"), "نقدي");
      assert.equal(payLabel("credit"), "آجل (على العميل)");
      assert.equal(payLabel("whatever"), "نقدي");
      const split = salePayments({ total: 1000, payments: [
        { method: "cash", amount: 500 }, { method: "card", amount: 300 },
        { method: "cash", amount: 200 }, { method: "visa", amount: 0 }] });
      assert.equal(split.cash, 700);
      assert.equal(split.card, 300);
      assert.equal(split.list.length, 3);
      const legacy = salePayments({ total: 900, pay_method: "visa" });
      assert.equal(legacy.visa, 900);
      assert.equal(salePayments({}).list.length, 0);
    });
  }

  /* ----- js/promo.js : pure promotion rules ----- */
  const promo = loadFns(js("promo.js"),
    ["promoActive", "promoDiscFor"], { S });
  if (promo.missing.length) {
    skip(L + "promo.js rules", "not found: " + promo.missing.join(", "));
  } else {
    const { promoActive, promoDiscFor } = promo.fns;
    await test(L + "promoActive window", () => {
      const at = "2026-12-19T12:00:00";
      assert.equal(promoActive({ active: true }, at), true);
      assert.equal(promoActive({ active: false }, at), false);
      assert.equal(promoActive({ starts_at: "2026-12-20T00:00:00" }, at), false);
      assert.equal(promoActive({ ends_at: "2026-12-18T00:00:00" }, at), false);
      assert.equal(promoActive(
        { starts_at: "2026-12-01T00:00:00", ends_at: "2026-12-31T00:00:00" }, at), true);
    });
    await test(L + "promoDiscFor percent/amount/bxgy/qty_break", () => {
      const line = { milli: 3000, unit_price: 500 };
      assert.equal(promoDiscFor({ kind: "percent", value_bp: 1000 }, line, 10000), 1000);
      assert.equal(promoDiscFor({ kind: "amount", value_amount: 99999 }, line, 10000), 10000);
      // buy 2 get 1: 3 units at 500 piasters -> 500 off
      assert.equal(promoDiscFor(
        { kind: "bxgy", buy_milli: 2000, free_milli: 1000 }, line, 1500), 500);
      // bundle of 3 for 1200 instead of 1500 -> 300 off
      assert.equal(promoDiscFor(
        { kind: "qty_break", min_qty_milli: 3000, bundle_price: 1200 }, line, 1500), 300);
      assert.equal(promoDiscFor({ kind: "unknown" }, line, 1500), 0);
    });
  }

  /* ----- CSV: parseCsv (inventory import) + cell escaping ----- */
  const csv = loadFns(js("views", "inventory.js"), ["stripBom", "parseCsv"]);
  if (!csv.fns.parseCsv) {
    skip(L + "parseCsv", "not found in js/views/inventory.js");
  } else {
    const parseCsv = csv.fns.parseCsv;
    await test(L + "parseCsv basic + quoted comma/quote", () => {
      assert.deepEqual(parseCsv('name,price\n"سكر, أبيض",25\n"قال ""تمام""",10'),
        [["name", "price"], ["سكر, أبيض", "25"], ['قال "تمام"', "10"]]);
    });
    await test(L + "parseCsv semicolon delimiter, BOM, CRLF, blank rows", () => {
      assert.deepEqual(parseCsv("\ufeffname;price\r\nسكر;25\r\n\r\n"),
        [["name", "price"], ["سكر", "25"]]);
    });
  }

  // Cell escaping: dedicated helper if one appears, else the inline
  // escaping in _bkCsv (day-export) is the code under test.
  const escHelper = ["csvCell", "escapeCsv", "csvEscape", "csvField"]
    .map((n) => ({ n, f: loadFns(js("util.js"), [n]).fns[n] ||
                      loadFns(js("api.js"), [n]).fns[n] }))
    .find((x) => x.f);
  if (escHelper) {
    await test(L + escHelper.n + " escapes quotes/commas", () => {
      const out = String(escHelper.f('a,"b"'));
      assert.ok(out.includes('""'), "quotes doubled: " + out);
      assert.ok(out.startsWith('"') && out.endsWith('"'), "cell quoted: " + out);
    });
  } else {
    skip(L + "csv cell-escape helper", "no csvCell/escapeCsv helper exported yet");
  }

  const bk = loadFns(js("api.js"), ["_bkCsv"], escHelper ? { csvCell: escHelper.f } : {});
  if (!bk.fns._bkCsv) {
    skip(L + "_bkCsv escaping", "not found in js/api.js");
  } else {
    await test(L + "_bkCsv quotes cells and doubles inner quotes", () => {
      const out = bk.fns._bkCsv({ today_sales: [{
        invoice_no: 7, type: "sale", created_at: "2026-12-19", total: 12345,
        pay_method: "cash", cashier_name: 'a,"b"', customer_name: "عميل",
        synced: true }] });
      const lines = out.split("\r\n");
      assert.equal(lines[0],
        "invoice_no,type,created_at,total,pay_method,cashier,customer,synced");
      assert.ok(lines[1].includes('"a,""b"""'), "escaped cell in: " + lines[1]);
      assert.ok(lines[1].includes("123.45"), "total formatted: " + lines[1]);
    });
  }
  /* ----- checkout shortcut regression: S.cart must be the active invoice lines ----- */
  {
    let seq = 0;
    const S = { cart: [], carts: null, activeCartId: null };
    const cartMod = loadFns(js("views", "cart.js"), ["newCartObj", "ensureCarts"],
      { S, uid: () => "c" + (++seq) });
    await test(L + "active cart stays in sync after re-login reset (F9 empty-cart bug)", () => {
      assert.deepEqual(cartMod.missing, []);
      const active = cartMod.fns.ensureCarts();
      S.cart = []; /* startSession/branch switch reset: separate empty array */
      cartMod.fns.ensureCarts(); /* addToCart/renderCart/checkout now call this first */
      assert.equal(S.cart, active.lines);
      S.cart.push({ pid: "p1", milli: 1000, unit_price: 26000 });
      cartMod.fns.ensureCarts(); /* renderCartTabs/saveCarts path must not wipe it */
      assert.equal(S.cart.length, 1);
      assert.equal(active.lines.length, 1);
      const cashierSrc = fs.readFileSync(js("views", "cashier.js"), "utf8");
      assert.ok(/function addToCart\(pid, milli\)\{\s*ensureCarts\(\);/.test(cashierSrc),
        "addToCart syncs to active invoice before pushing");
      assert.ok(/function renderCart\(\)\{\s*ensureCarts\(\);/.test(cartMod.src),
        "renderCart draws the active invoice");
      const commitAt = cartMod.src.indexOf("async function commitSale");
      const finishAt = cartMod.src.indexOf("finishActiveCart(activeId);", commitAt);
      const catchAt = cartMod.src.indexOf("} catch(err){", commitAt);
      assert.ok(catchAt > commitAt && finishAt > catchAt,
        "cart clears only after the sale transaction succeeds");
    });
  }
  /* ----- machine picker at entry: first free in order, occupied disabled ----- */
  {
    const mp = loadFns(js("api.js"), ["machinePickerModel"], {});
    await test(L + "machine picker preselects first free even if bound to machine 5", () => {
      assert.deepEqual(mp.missing, []);
      const m = mp.fns.machinePickerModel([
        { number: 5, name: "خمسة", active: true, open_live: false, is_mine: true },
        { number: 1, name: "واحد", active: true, open_live: false, is_mine: false },
        { number: 2, name: "اتنين", active: true, open_live: true, is_mine: false },
        { number: 3, name: "تلاتة", active: false, open_live: false, is_mine: false },
      ]);
      assert.deepEqual(m.rows.map(r => r.number), [1, 2, 5], "active only, ordered");
      assert.equal(m.preselect, 1, "machine 1 free wins over previous binding to 5");
      assert.equal(m.rows[1].status, "elsewhere");
      assert.equal(m.rows[1].selectable, false, "open elsewhere disabled");
      assert.equal(m.direct, null);
    });
    await test(L + "machine picker: single free machine enters directly, mine-open selectable", () => {
      const one = mp.fns.machinePickerModel([
        { number: 1, name: "واحد", active: true, open_live: false, is_mine: false }]);
      assert.equal(one.direct, 1);
      const mine = mp.fns.machinePickerModel([
        { number: 1, name: "واحد", active: true, open_live: true, is_mine: true },
        { number: 2, name: "اتنين", active: true, open_live: true, is_mine: false }]);
      assert.equal(mine.rows[0].status, "mine-open");
      assert.equal(mine.rows[0].selectable, true);
      assert.equal(mine.preselect, 1, "no free machine: fall back to mine-open");
      const none = mp.fns.machinePickerModel([
        { number: 1, name: "واحد", active: true, open_live: true, is_mine: false }]);
      assert.equal(none.preselect, null);
      assert.equal(none.direct, null);
    });
    await test(L + "entry flow uses picker, confirm rebinds then claims", () => {
      const authSrc = fs.readFileSync(js("auth.js"), "utf8");
      assert.ok(authSrc.includes("await pickMachineAtEntry()"), "startSession shows picker");
      assert.ok(!authSrc.includes("deviceRegister()"), "no silent bound-machine entry");
      const apiSrc = mp.src;
      const enterAt = apiSrc.indexOf("async function enterMachine");
      assert.ok(apiSrc.indexOf("chooseMachine(number)", enterAt) <
                apiSrc.indexOf("claimRegister()", enterAt), "choose (rebind) before claim");
      assert.ok(apiSrc.includes("machines === null) return null"), "offline keeps saved machine");
    });
  }
  await test(L + "restoreCarts cannot overwrite items added while restoring", () => {
    const src = fs.readFileSync(js("views", "cart.js"), "utf8");
    assert.ok(src.includes("!hasLinesNow && !hadLinesBefore"), "saved carts do not replace live items");
    assert.ok(src.includes("prods.length && c<S.carts.length"), "prune skipped until products loaded");
    assert.ok(src.includes("cartsRestoredFor === S.store.id"), "restore reruns per store/branch");
  });
  await test(L + "machine switch then add then checkout reads the shown lines", () => {
    const src = fs.readFileSync(js("views", "cart.js"), "utf8");
    assert.ok(!src.includes("ensureFxUI"), "no call to the removed currency UI helper (it threw before rebind/render, leaving stale cart UI)");
    assert.ok(src.includes("var cartLines = active.lines.slice()"), "checkout snapshots shown lines at click time");
    assert.ok(src.includes("commitSale(tot, plan, sid, cartLines, active.id)"), "snapshot passed to commitSale");
    assert.ok(!/async function commitSale[\s\S]*?var lines = S\.cart\.map/.test(src), "commitSale does not re-read S.cart after awaits");
    assert.ok(src.includes("foreign[lines[j].pid]"), "restore prune removes only provably foreign-store lines, in place");
    /* simulate: signed in, machine-lock overlay -> choose machine 1 (register change + S.cart reset paths), add, checkout */
    let seq2 = 0;
    const S2 = { cart: [], carts: null, activeCartId: null, store: { id: "st1", register_id: "5" } };
    const m2 = loadFns(js("views", "cart.js"), ["newCartObj", "ensureCarts"], { S: S2, uid: () => "m" + (++seq2) });
    const shown = m2.fns.ensureCarts();          /* invoice tab on screen */
    S2.store.register_id = "1";                  /* chose machine 1 from overlay */
    S2.cart = [];                                /* re-login/branch-style reset detaches S.cart */
    m2.fns.ensureCarts();                        /* addToCart syncs first */
    S2.cart.push({ pid: "p260", milli: 1000, unit_price: 26000 });
    const active = m2.fns.ensureCarts();         /* checkout syncs first */
    const cartLines = active.lines.slice();
    assert.equal(active, shown);
    assert.equal(cartLines.length, 1);
    assert.equal(cartLines[0].unit_price, 26000);
    S2.carts = [{ id: "other", lines: [] }]; S2.activeCartId = "other"; /* late restore/tab swap */
    assert.equal(cartLines.length, 1, "snapshot survives later cart swaps");
  });
  await test(L + "settings sections: nav, pay methods, backup+mode grouped", () => {
    const src = fs.readFileSync(js("views", "settings.js"), "utf8");
    for (const sec of ["store", "pay", "machines", "backup", "security"])
      assert.ok(src.includes('id:"' + sec + '"'), "section " + sec + " declared");
    assert.ok(src.includes("ensureSettingsLayout();"), "layout built on render");
    assert.ok(src.includes('moveCard("modeHint", "backup")'), "وضع التشغيل inside النسخة الاحتياطية");
    assert.ok(src.includes('moveCard("backupBtn", "backup")'), "local backup download + SQL code inside النسخة الاحتياطية");
    assert.ok(src.includes('settingsHost("backup")'), "server/device backup panel in backup section");
    assert.ok(src.includes('settingsHost("machines")'), "machines + scale panels grouped");
    assert.equal((src.match(/settingsHost\("pay"\)/g) || []).length, 2, "customer + supplier pay panels in طرق الدفع");
    assert.ok(src.includes("طرق دفع للعملاء") && src.includes("طرق دفع للموردين"), "both pay kinds labelled");
    assert.ok(src.includes('id="pmAdd"') && src.includes('id="spmAdd"'), "add buttons kept for both kinds");
    assert.ok(src.includes("pos_settings_section"), "last section remembered per device");
    const printSrc = fs.readFileSync(js("print.js"), "utf8");
    assert.ok(printSrc.includes('$("setSec-store")'), "print panel in المحل والفاتورة");
  });
  await test(L + "store logo: upload panel, resize cap, prints on receipt", () => {
    const src = fs.readFileSync(js("views", "settings.js"), "utf8");
    assert.ok(src.includes('settingsHost("store")') && src.includes("renderLogoPanel"), "logo panel in المحل والفاتورة");
    assert.ok(src.includes('accept="image/*"'), "image file picker");
    assert.ok(src.includes("LOGO_MAX_DIM = 400"), "logo resized to max 400px");
    assert.ok(src.includes("LOGO_MAX_BYTES = 180 * 1024"), "logo size capped ~180KB");
    assert.ok(src.includes('logo:""'), "logo removable");
    assert.ok(src.includes("saveStoreRecord"), "logo saved with store record (syncs)");
    const rc = fs.readFileSync(js("receipt.js"), "utf8");
    assert.ok(rc.includes('class="store-logo"') && rc.includes("store.logo"), "logo printed at receipt top");
    const css = fs.readFileSync(path.join(root.dir, "css", "app.css"), "utf8");
    assert.ok(css.includes(".receipt-v2 .store-logo"), "logo centered with fixed height for raster measure");
  });

  await test(L + "manager PIN gate: edit/delete/toggle in settings+users+roles, adds ungated", () => {
    const st = fs.readFileSync(js("views", "settings.js"), "utf8");
    const usr = fs.readFileSync(js("views", "users.js"), "utf8");
    const rol = fs.readFileSync(js("views", "roles.js"), "utf8");
    // forced PIN even when the signed-in user is the manager
    assert.ok(st.includes("requireManager(note, cb, true)"), "settings gateEdit forces PIN");
    assert.ok(usr.includes("}, true);") && rol.includes("}, true);"), "users+roles force PIN");
    for (const note of ["تعديل مستخدم", "تصفير الرقم السري", "إيقاف مستخدم", "حذف مستخدم"])
      assert.ok(usr.includes(note), "users gated: " + note);
    for (const note of ["حفظ صلاحيات الدور", "حذف دور"])
      assert.ok(rol.includes(note), "roles gated: " + note);
    for (const note of ["حفظ بيانات المحل والفاتورة", "تغيير شعار المحل", "حذف شعار المحل",
      "تعديل اسم طريقة دفع", "كاش في الدرج", "آجل على العميل", "ترتيب طرق الدفع",
      "تشغيل طريقة دفع", "حذف طريقة دفع", "تعديل اسم طريقة دفع موردين",
      "ترتيب طرق دفع الموردين", "تشغيل طريقة دفع موردين", "حذف طريقة دفع موردين",
      "تعديل اسم ماكينة", "إزالة ماكينة", "تشغيل ماكينة تاني", "حفظ إعدادات الميزان",
      "تغيير وضع التشغيل", "حفظ إعدادات الاتصال", "تعيين رقم سري لمستخدم"])
      assert.ok(st.includes(note), "settings gated: " + note);
    // adds stay ungated and build from the saved list, not unsaved DOM edits
    assert.ok(st.includes("PM.list().map(function(m){ return Object.assign({}, m); })"), "pm add from saved list");
    assert.ok(!rol.includes('requireManager("إضافة دور'), "add role ungated");
    assert.ok(!usr.includes('requireManager("إضافة مستخدم'), "add user form ungated (settings add-user keeps its gate)");
  });

  await test(L + "manager PIN gate: printer settings save forced, printing ungated", () => {
    const pr = fs.readFileSync(js("print.js"), "utf8");
    assert.ok(pr.includes('import { requireManager } from "./auth.js";'), "print imports requireManager");
    const gateAt = pr.indexOf('requireManager("حفظ إعدادات الطباعة — محتاج رقم سر المدير"');
    assert.ok(gateAt > -1, "printer save gated with note");
    const gate = pr.slice(gateAt);
    // forced PIN (true) even when the signed-in user is the manager,
    // and the save itself runs inside the PIN callback
    assert.ok(gate.includes("}, true);"), "printer save forces PIN");
    assert.ok(gate.indexOf("savePrintCfg(next)") > -1
      && gate.indexOf("savePrintCfg(next)") < gate.indexOf("}, true);"), "save runs inside PIN callback");
    // actual printing (test print / invoice) stays ungated:
    // the settings save is the only requireManager call in print.js
    assert.equal((pr.match(/requireManager\(/g) || []).length, 1, "only printer-settings save is gated");
  });

  await test(L + "build60 sections: inventory/reports/stock/purchases + users delete + roles compact", () => {
    const util = fs.readFileSync(js("util.js"), "utf8");
    assert.ok(util.includes("export function ensureSections"), "shared sections helper");
    assert.ok(util.includes("pos_section_"), "section remembered per device");
    assert.ok(util.includes("export function plainQtyInput"), "plain qty helper");
    const inv = fs.readFileSync(js("views", "inventory.js"), "utf8");
    assert.ok(inv.includes('ensureSections') && inv.includes('"inv"'), "inventory sections");
    assert.ok(inv.includes("الأصناف") && inv.includes("الأقسام"), "inventory tabs labelled");
    const rep = fs.readFileSync(js("views", "reports.js"), "utf8");
    assert.ok(rep.includes('"reports"'), "reports sections");
    assert.ok(rep.includes("فواتير المبيعات"), "invoices section");
    assert.ok(rep.includes("activeMethods"), "cards from configured methods only");
    const usr = fs.readFileSync(js("views", "users.js"), "utf8");
    assert.ok(usr.includes("pos_user_delete"), "delete user RPC");
    const stk = fs.readFileSync(js("views", "stock.js"), "utf8");
    assert.ok(stk.includes("plainQtyInput"), "stock qty plain pieces input");
    assert.ok(!stk.includes("loadExpiry"), "dead loadExpiry call removed");
    assert.ok(stk.includes("تسجيل حركة") && stk.includes("سجل الحركات"), "stock sections");
    const pur = fs.readFileSync(js("views", "purchases.js"), "utf8");
    assert.ok(pur.includes("أمر شراء جديد") && pur.includes("استلام مباشر"), "purchases sections");
    const rol = fs.readFileSync(js("views", "roles.js"), "utf8");
    assert.ok(rol.includes("perm-grid") && rol.includes("data-rolebtn"), "roles compact grid + role tabs");
    const css = fs.readFileSync(path.join(root.dir, "css", "app.css"), "utf8");
    assert.ok(css.includes('input[type="checkbox"]{width:18px'), "checkbox normal small size");
    assert.ok(css.includes("input.qty-plain"), "qty spinners hidden");
  });

  await test(L + "mobile tables: stacked cards, no letter-by-letter squeeze", () => {
    const css = fs.readFileSync(path.join(root.dir, "css", "app.css"), "utf8");
    const mobile = css.slice(css.indexOf("@media (max-width:760px)", css.indexOf("الهاتف: الجداول كروت مكدسة")));
    assert.ok(mobile.includes("grid-template-columns:minmax(0,1fr) minmax(0,1fr)"), "row becomes 2-col card grid");
    assert.ok(mobile.includes("content:attr(data-label)"), "column label above value");
    assert.ok(mobile.includes("word-break:normal"), "no letter-by-letter wrap");
    assert.ok(!mobile.includes("overflow-wrap:anywhere"), "anywhere wrap removed on mobile tables");
    const main = fs.readFileSync(js("main.js"), "utf8");
    assert.ok(main.includes('setAttribute("data-label"'), "td labelled from th text");
  });

  await test(L + "po edit/delete: stock delta math + actions per status + PIN gate", () => {
    const pur = loadFns(js("views", "purchases.js"), ["poLineNeed", "poStockDeltas"]);
    assert.deepEqual(pur.missing, [], "delta helpers present");
    const { poLineNeed, poStockDeltas } = pur.fns;
    assert.equal(poLineNeed({ milli: 2000, factor: 12 }), 24000, "carton factor applied");
    assert.equal(poLineNeed({ milli: 1500 }), 1500, "factor defaults to 1");
    /* qty up on one, product removed, product added, cost-only change */
    const d = poStockDeltas(
      [{ product_id: "a", name: "A", milli: 10000, factor: 1, unit_cost: 500 },
       { product_id: "b", name: "B", milli: 2000, factor: 12, unit_cost: 6000 },
       { product_id: "c", name: "C", milli: 3000, factor: 1, unit_cost: 100 }],
      [{ product_id: "a", name: "A", milli: 12000, factor: 1, expected_cost: 500 },
       { product_id: "c", name: "C", milli: 3000, factor: 1, expected_cost: 150 },
       { product_id: "d", name: "D", milli: 1000, factor: 6, expected_cost: 3000 }]);
    assert.equal(d.deltas.a.delta, 2000, "increase is +delta only");
    assert.equal(d.deltas.b.delta, -24000, "removed line reverses milli*factor");
    assert.equal(d.deltas.c.delta, 0, "cost-only change: no stock delta");
    assert.equal(d.deltas.d.delta, 6000, "added line applies milli*factor");
    assert.equal(d.changed, 3, "changed counts qty changes only");
    assert.equal(d.oldTotal, 5000 + 12000 + 300, "old total from unit_cost");
    assert.equal(d.newTotal, 6000 + 450 + 3000, "new total from expected_cost");
    /* duplicate lines for one product aggregate; identical edit = zero delta */
    const same = poStockDeltas(
      [{ product_id: "a", milli: 1000, factor: 1, unit_cost: 100 },
       { product_id: "a", milli: 2000, factor: 1, unit_cost: 100 }],
      [{ product_id: "a", milli: 3000, factor: 1, expected_cost: 100 }]);
    assert.equal(same.deltas.a.delta, 0, "duplicates aggregate to zero");
    assert.equal(same.changed, 0);
    const src = fs.readFileSync(js("views", "purchases.js"), "utf8");
    for (const rpc of ["pos_po_reject", "pos_po_delete", "pos_po_edit_received"])
      assert.ok(src.includes(rpc), rpc + " wired");
    assert.ok(src.includes("مرفوض/ملغي"), "cancelled badge");
    assert.equal((src.match(/requireManager\(/g) || []).length, 3,
      "edit/reject/delete PIN-gated (receive is not)");
    assert.equal((src.match(/\}, true\);/g) || []).length, 3, "force=true always asks");
    assert.ok(src.includes("لسه مش مفعّل على السيرفر"), "missing-RPC toast");
    assert.ok(src.includes("poEditCancel"), "cancel-edit affordance");
  });

  await test(L + "no Chrome save-password card on search/PIN fields", () => {
    const main = fs.readFileSync(js("main.js"), "utf8");
    assert.ok(main.includes("MutationObserver"), "guard watches JS-rendered inputs");
    assert.ok(main.includes('closest("#storeForm")'), "guard skips real store login");
    assert.ok(main.includes('"one-time-code"'), "PIN/password outside login = one-time-code");
    assert.ok(main.includes("data-lpignore") && main.includes("data-1p-ignore")
      && main.includes('data-form-type'), "search inputs ignore password managers");
    assert.ok(main.includes("armReadonly"), "search readonly-until-focus");
    const idxPath = path.join(root.dir, "index.html");
    if (!fs.existsSync(idxPath)) return; // cashier-system root has no index.html (pos/ does)
    const html = fs.readFileSync(idxPath, "utf8");
    const tagOf = (id) => {
      const m = html.match(new RegExp('<input[^>]*id="' + id + '"[^>]*>'));
      assert.ok(m, id + " present");
      return m[0];
    };
    // real store login untouched: the only username/current-password pair
    assert.ok(tagOf("storeCode").includes('autocomplete="username"'), "storeCode username kept");
    assert.ok(tagOf("storePass").includes('autocomplete="current-password"'), "storePass current-password kept");
    assert.equal((html.match(/autocomplete="username"/g) || []).length, 1, "one username field only");
    assert.equal((html.match(/autocomplete="current-password"/g) || []).length, 1, "one current-password only");
    assert.ok(html.includes('<form id="storeForm">'), "store login form has no autocomplete=off");
    // inventory search (owner screenshot) cannot trigger credential autofill
    const inv = tagOf("invSearch");
    for (const a of ['type="search"', 'name="q-invsearch"', 'autocomplete="off"',
      'autocorrect="off"', 'autocapitalize="off"', 'spellcheck="false"',
      'data-lpignore="true"', "data-1p-ignore", 'data-form-type="other"'])
      assert.ok(inv.includes(a), "invSearch " + a);
    for (const id of ["searchInput","exSearch","stkSearch","trSearch","supSearch","poSearch","dirSearch"]) {
      const t = tagOf(id);
      assert.ok(t.includes('type="search"') && t.includes('autocomplete="off"')
        && t.includes('name="q-'), id + " is a non-credential search box");
    }
    assert.ok(tagOf("searchInput").includes('autocomplete="off"'), "unified search autocomplete off");
    for (const id of ["mgrPin","userPin","uPin","pinNew","suMgrPin","suCashPin"])
      assert.ok(tagOf(id).includes('autocomplete="one-time-code"'), id + " one-time-code");
    for (const id of ["suPass","suPass2","recPass","recPass2"])
      assert.ok(tagOf(id).includes('autocomplete="new-password"'), id + " new-password (really setting)");
    const forms = html.match(/<form[^>]*>/g) || [];
    assert.ok(forms.filter(f => !f.includes('id="storeForm"'))
      .every(f => f.includes('autocomplete="off"')), "every non-login form autocomplete=off");
  });

  /* ----- build63: archive / audit EGP / user switch / machine session ----- */
  const aud = loadFns(js("views", "audit.js"), ["auditDetailsEgp"]);
  await test(L + "audit amounts shown in EGP not piasters", () => {
    assert.deepEqual(aud.missing, []);
    const f = aud.fns.auditDetailsEgp;
    assert.ok(f("أمر شراء 135000 قرش").includes("جنيه"), "135000 piasters -> EGP");
    assert.ok(!f("أمر شراء 135000 قرش").includes("135000"), "raw piasters gone");
    assert.ok(!f("أمر شراء 135000 قرش").includes("قرش"), "no قرش label");
    const both = f("تعديل أمر شراء 25000 -> 135000 قرش");
    assert.ok(!both.includes("25000") && !both.includes("135000"), "both sides converted: " + both);
    assert.equal(f("رفض أمر شراء رقم 3"), "رفض أمر شراء رقم 3", "no-amount text untouched");
  });

  await test(L + "archive unavailable products section + manager PIN + hidden from cashier list", () => {
    const inv = fs.readFileSync(js("views", "inventory.js"), "utf8");
    assert.ok(inv.includes('"archived", label:"الأصناف المؤرشفة"') || inv.includes('الأصناف المؤرشفة'), "archived section");
    assert.ok(inv.includes("data-archive") && inv.includes("أرشفة"), "archive button");
    assert.ok(inv.includes("(p.stock_milli||0)<=0"), "archive only for unavailable (out of stock)");
    assert.ok(inv.includes("data-restore") && inv.includes("استرجاع"), "restore button");
    assert.ok(inv.includes("requireManager(") && inv.includes("archiveProduct"), "manager PIN gate");
    const api = fs.readFileSync(js("api.js"), "utf8");
    assert.ok(api.includes("S.archivedProducts"), "archived split out of S.products");
    assert.ok(api.includes("return !p.archived"), "cashier list excludes archived");
  });

  await test(L + "user switch refreshes list (new/reactivated appear immediately)", () => {
    const auth = fs.readFileSync(js("auth.js"), "utf8");
    assert.ok(auth.includes("refreshUsersForSwitch"), "switch refresh exists");
    assert.ok(auth.includes("await refreshUsersForSwitch()"), "switch button refreshes first");
    assert.ok(auth.includes("pos_users_list"), "refresh from server");
    const usr = fs.readFileSync(js("views", "users.js"), "utf8");
    assert.ok(usr.includes("refreshRememberUsers()"), "remember cache updated after user changes");
  });

  await test(L + "machine picker: same-device claim silent, no mid-session picker on user switch", () => {
    const mp2 = loadFns(js("api.js"), ["machinePickerModel"], {});
    const mine = mp2.fns.machinePickerModel([
      { number: 1, name: "واحد", active: true, open_live: true, is_mine: true },
      { number: 2, name: "اتنين", active: true, open_live: false, is_mine: false }]);
    assert.equal(mine.direct, 1, "mine-open enters silently, no picker");
    const api = fs.readFileSync(js("api.js"), "utf8");
    assert.ok(api.includes("_machineEntered"), "entered flag");
    assert.ok(api.includes("if(_machineEntered)"), "active session skips picker");
    assert.ok(api.includes("same_device"), "same-device stale claim does not block");
    const auth = fs.readFileSync(js("auth.js"), "utf8");
    assert.ok(auth.includes("resetMachineEntry()"), "full logout resets, user switch does not");
  });

  /* ----- second cashier layout (switchable, remembered per device) ----- */
  await test(L + "new design default + layouts 1/2 kept switchable in settings", () => {
    const cs = fs.readFileSync(js("views", "cashier.js"), "utf8");
    assert.ok(cs.includes('localStorage.getItem("pos_design")') && cs.includes('return "new"'), "new design is default");
    assert.ok(cs.includes('localStorage.setItem("pos_layout"'), "toggle persists choice");
    assert.ok(cs.includes('"layoutBtn"') && cs.includes("التصميم الجديد") && cs.includes("التصميم الأول"), "topbar toggle button");
    const st = fs.readFileSync(js("views", "settings.js"), "utf8");
    assert.ok(st.includes("designPickerCard") && st.includes("setPosDesign"), "settings design picker keeps old designs");
    assert.ok(cs.includes('classList.toggle("pos2"'), "body.pos2 switch");
    assert.ok(cs.includes("prod2") && cs.includes("pprice2") && cs.includes("pstock2"), "layout2 product card markup");
    assert.ok(cs.includes("posLayout2() || !!q"), "layout2 grid always visible");
    const cart = fs.readFileSync(js("views", "cart.js"), "utf8");
    assert.ok(cart.includes("pos2Count"), "items count in total box");
    const css = fs.readFileSync(path.join(root.dir, "css", "app.css"), "utf8");
    assert.ok(css.includes("body.pos2 #view-pos .pos-layout"), "split-screen grid");
    assert.ok(css.includes("body.pos2 #payBlock.hidden{display:block!important}"), "payment methods always shown in layout2");
    assert.ok(css.includes(".cart-head,.pos2-count{display:none}"), "layout2 extras hidden in layout1");
  });

  /* ----- new functions .2: labels, cash moves, denominations, statement ----- */
  await test(L + "denomTotal + cashMovesNet + statementRows + barcodeBars", () => {
    const ex = loadFns(js("views", "extras.js"), ["denomTotal", "cashMovesNet", "barcodeBars"], { DENOMS: [200,100,50,20,10,5,1] });
    assert.equal(ex.fns.denomTotal({200:2, 100:1, 5:3, 1:4}), 51900);
    assert.equal(ex.fns.denomTotal({}), 0);
    const net = ex.fns.cashMovesNet([
      {kind:"expense", amount:14500}, {kind:"withdraw", amount:200000},
      {kind:"deposit", amount:150000}, {kind:"bogus", amount:999}]);
    assert.deepEqual([net.expense, net.withdraw, net.deposit, net.net, net.count], [14500, 200000, 150000, -64500, 3]);
    assert.ok(ex.fns.barcodeBars("6281007041234").length >= 20);
    const cu = loadFns(js("views", "customers.js"), ["statementRows"]);
    const rows = cu.fns.statementRows([
      {created_at:"2026-12-02", amount:-250000, kind:"payment"},
      {created_at:"2026-12-01", amount:370000, kind:"sale"},
      {created_at:"2026-12-03", amount:95000, kind:"sale"}]);
    assert.deepEqual(rows.map(r => r.running), [370000, 120000, 215000]);
    const idxPath = path.join(root.dir, "index.html");
    if (fs.existsSync(idxPath)) {
      const idx = fs.readFileSync(idxPath, "utf8");
      assert.ok(idx.includes('data-view="labels"') && idx.includes('data-view="cash"') && idx.includes('id="zDenoms"'), "nav + denom host");
    }
    const sh = fs.readFileSync(js("views", "shift.js"), "utf8");
    assert.ok(sh.includes("shiftCashMoves") && sh.includes("denom_counts"), "shift expected includes cash moves + denoms");
  });

  await test(L + "unified search box: barcode or partial name, one box all designs", () => {
    const cs = fs.readFileSync(js("views", "cashier.js"), "utf8");
    assert.ok(!cs.includes("barcodeInput"), "no separate barcode box logic");
    assert.ok(cs.includes('$("searchInput").addEventListener("keydown"'), "Enter on unified box");
    assert.ok(cs.includes("parseScaleBarcode(code, S.cfg)"), "scale label through unified box");
    assert.ok(cs.includes("hits.length === 1"), "single name hit adds on Enter");
    const idxPath = path.join(root.dir, "index.html");
    if (fs.existsSync(idxPath)) {
      const idx = fs.readFileSync(idxPath, "utf8");
      assert.ok(idx.includes('id="searchInput"') && !idx.includes('id="barcodeInput"'), "one search box in HTML");
      assert.ok(idx.includes("بحث بالاسم أو الباركود"), "unified label");
    }
  });

  await test(L + "offline shell: no CDN/fonts, archived restore visible, no Saudi demo", () => {
    const idxPath = path.join(root.dir, "index.html");
    if (fs.existsSync(idxPath)) {
      const idx = fs.readFileSync(idxPath, "utf8");
      assert.ok(!/tailwind|fonts\.googleapis|fonts\.gstatic/i.test(idx), "no Tailwind/Google Fonts");
      assert.ok(idx.includes('id="archivedJumpBtn"') && idx.includes("الأصناف المؤرشفة"), "archived restore button in products toolbar");
      assert.ok(!/العتيبي|ر\.س|ZATCA/.test(idx), "no Saudi demo in shell");
    }
    const css = fs.readFileSync(path.join(root.dir, "css", "app.css"), "utf8");
    assert.ok(!/Cairo|Tajawal/.test(css) && css.includes("system-ui"), "system fonts only");
    const sw = fs.readFileSync(path.join(root.dir, "sw.js"), "utf8");
    for (const f of ["extras.js","promotions.js","promo.js"]) assert.ok(sw.includes(f), "precache "+f);
    const inv = fs.readFileSync(js("views", "inventory.js"), "utf8");
    assert.ok(inv.includes("archivedJumpBtn") && inv.includes('invTab("archived")'), "button opens archived section");
    assert.ok(inv.includes("data-restore") && inv.includes("requireManager"), "restore with manager PIN");
  });

}

for (const root of roots) await runSuite(root);

console.log("\n" + passed + " passed, " + failed + " failed, " + skipped + " skipped");
if (failed) {
  console.log("Failures:\n  " + failures.join("\n  "));
  process.exitCode = 1;
}
