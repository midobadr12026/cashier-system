# Tests

Dependency-free tests, plain Node (20+). No install step:

```sh
node tests/run.mjs
```

Prints `PASS`/`FAIL`/`SKIP` per case and exits non-zero on any failure.
CI (`.github/workflows/ci.yml`) runs this plus a syntax check over every
app JS file on push and pull requests.

## How it loads app code

The app files are ES modules, but the repo has no `package.json` with
`"type": "module"`, and `js/money.js` imports `js/config.js`, which touches
`navigator` at top level — so importing the modules directly fails in Node.
Instead, `run.mjs` reads the real source files, extracts the pure function
declarations verbatim (brace-matching, string/comment/regex aware), and
evaluates them with stub globals such as `S`. Nothing is re-implemented:
if app behaviour changes, the tests see the change.

In the `cashier-system` repo the same suite runs twice — against root `js/`
and against `pos/js/` — so the two copies cannot silently diverge. (The
`2026-12-19-before-p0-backup/` snapshot is intentionally not tested.)

## Coverage

- `js/util.js` — `normAr` (ة/ه, همزات, تشكيل/تطويل, أرقام عربية وفارسية,
  ى/ي, ؤ/ئ), `parseMoney`, `parseQty`, `esc`, `isoDay`, `unitLabel`.
- `js/money.js` — `lineTotal` rounding, `calcTotals` (VAT included/added,
  discount summing and capping), `payLabel`, `salePayments`.
- `js/promo.js` — `promoActive`, `promoDiscFor` (percent/amount/bxgy/qty_break).
- CSV — `parseCsv` from `js/views/inventory.js` (quoted fields, `;`
  delimiter, BOM/CRLF) and cell escaping in `_bkCsv` (`js/api.js`).

## Guarded (SKIP until the code lands)

- `parseScaleBarcode` in `js/util.js`: skipped while absent. The spec
  example — prefix `2`, item `00123`, weight `01500` g ⇒ qty `1.5` — is
  encoded as the 13-digit `2001230015000` (prefix + 5-digit item + 6-digit
  gram value + check digit), with fallbacks for other plausible layouts.
  Exact-shape, disabled-config, wrong-prefix and price-format cases are
  asserted against the current implementation.
- A dedicated CSV cell-escape helper (`csvCell`/`escapeCsv`/…): skipped
  while absent; `_bkCsv` escaping is tested meanwhile.

## Adding a test

Add a `test("[label] name", () => { ... })` inside `runSuite` in
`run.mjs`, loading the function with `loadFns(file, [names], stubGlobals)`.
Keep tests pure: no DOM, no network, no IndexedDB.
