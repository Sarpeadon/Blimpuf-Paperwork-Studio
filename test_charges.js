#!/usr/bin/env node
"use strict";

// Tests for the charge calculator, the report generators, and a few app-wide checks.
// Run with: node test_charges.js   (from the folder that holds Blimpuf-Paperwork-Studio.html).
// No browser is needed. The calculator is cut out of the HTML by its banner comments and run in a
// Node sandbox, so these tests read the real app code. Later sections are named after the version
// that introduced the feature.
// When APP_VERSION changes, update the version check near the top of this file.

const assert = require("assert");
const fs = require("fs");
const vm = require("vm");
const path = require("path");

// Load the app file, and check this is the build these tests describe.
const htmlPath = path.join(__dirname, "Blimpuf-Paperwork-Studio.html");
const html = fs.readFileSync(htmlPath, "utf8");

// The HTML is laid out for people to read, so checks against its source text use squash(): runs of
// spaces and line breaks become one space, spaces next to { } : ; , > = ( ) are dropped, and so is
// the optional ";" before "}". So hasCode('a b{c:d}') also matches "a b {\n  c: d;\n}".
const squash = s => s
  .replace(/\s+/g, " ")
  .replace(/ ?([{}:;,>=()]) ?/g, "$1")
  .replace(/;}/g, "}");
const flatHtml = squash(html);
const hasCode = snippet => flatHtml.includes(squash(snippet));

// The bundled documents, read by running their definition from the app's source.
function loadDocs(source) {
  const from = source.indexOf("const BLIMPUF_DOCS = [");
  const to = source.indexOf("\n];\n", from);
  assert(from >= 0 && to > from, "Could not locate BLIMPUF_DOCS");
  return vm.runInNewContext(source.slice(from, to + 3) + "\nBLIMPUF_DOCS;");
}
const DOCS = loadDocs(html);
assert(html.includes('const APP_VERSION = "1.8.0";'), "Expected app version 1.8.0");
assert(html.includes('id="chgReport"'), "Create charge report button is missing");
assert(!html.includes("=================== END FILE:"), "Bundle marker leaked into HTML");

// Cut the stamp area and the calculator out of the app script, from the Stamp area banner to the
// Find and replace banner.
const start = html.indexOf("/* ---------------- Stamp area");
const end = html.indexOf("/* Find and replace */", start);
assert(start >= 0 && end > start, "Could not locate the stamp area and charge calculator");
const chargeSource = html.slice(start, end);

// Run it in a sandbox. dividerLine and centerMarkupLine need the page, so simple stand-ins are
// provided.
const context = vm.createContext({ console });

// The names the tests need from inside the sandbox.
const exposed = [
  "altChargesMarkup", "reductionLines", "actionLines", "RAW_CHARGES", "CHARGES", "CHARGE_DUP_CODES",
  "parseChargeRange", "expandChargeRange", "computeCharges", "chargeSummaryText",
  "chargeReportMarkup", "compareCharges", "chargeMinMax", "SECURITY_BLUE", "STAMP_LABEL",
  "STAMP_BLANK_LINES", "stampAreaLines", "buildFooter", "withStampArea"
];
const expose = `\nthis.api={${exposed.join(",")}};`;
const standIns =
  'function dividerLine(){return "────────────────";}\n' +
  "function centerMarkupLine(s){return s;}\n";
vm.runInContext(
  standIns
    + chargeSource
    + expose,
  context,
  { filename: "charge-calculator.js" });
const api = context.api;

// Source of truth: every charge with the code, name, and range printed on Lady Liliana's Criminal
// Charges form.
const expected = [
  ["1-00", "Handling Tier 1 Contraband", "W - 3"],
  ["2-00", "Handling Tier 2 Contraband", "W - 5"],
  ["3-00", "Handling Tier 3 Contraband", "3 - 8"],
  ["4-00", "Handling Tier 4 Contraband", "4 - 12"],
  ["5-00", "Handling Tier 5 Contraband", "10 - E"],
  ["2-01", "Endangerment", "2 - 5"],
  ["3-01", "Manslaughter", "5 - 10"],
  ["4-01", "Murder", "5 - 15"],
  ["5-01", "Mass Murder", "20 - E"],
  ["5-02", "Prevention of Revival", "15 - E"],
  ["2-02", "Assault", "1 - 4"],
  ["3-02", "Major Assault", "2 - 7"],
  ["1-03", "Disturbance", "W - 3"],
  ["2-03", "Rioting", "2 - 5"],
  ["3-03", "Sedition", "3 - 10"],
  ["4-03", "Treason", "P - E"],
  ["5-05", "Refusal of Mental Shielding", "P - E"],
  ["1-04", "Vandalism", "W - 2"],
  ["2-04", "Destruction of Property", "1 - 5"],
  ["4-04", "Mass Destruction", "5 - 10"],
  ["5-04", "Terrorism", ""],
  ["1-05", "Trespass", "W - 2"],
  ["3-05", "Secure Trespass", "2 - 8"],
  ["1-06", "Petty Theft", "W - 3"],
  ["3-06", "Grand Theft", "2 - 6"],
  ["1-07", "Petty Fraud", "W - 5"],
  ["2-07", "Fraud", "1 - 6"],
  ["2-06", "Animal Cruelty", "W - 5"],
  ["2-05", "Bribery", "2 - 4"],
  ["3-04", "Breach of Arrest", "2 - 8"],
  ["3-07", "Breach of Custody", "3 - 10"],
  ["4-02", "Unlawful Detainment", "4 - 13"],
  ["4-05", "Cannibalism", "4 - 8"],
  ["4-03", "Corporate Negligence", "5 - P"]
];

// Data shape: all 34 source charges exist and have hover text. The layout, severity colors, and
// legend are present.
assert.strictEqual(api.RAW_CHARGES.length, 34, "Expected all 34 source charge entries");
assert(
  api.RAW_CHARGES.every(c => typeof c.description === "string" && c.description.length >= 30),
  "Every charge needs a useful hover description or example");
assert(
  hasCode('grid-template-columns:repeat(5,minmax(0,1fr))'),
  "Desktop charge list must use five compact code columns");
assert(
  hasCode('.sev-1{--sev:#3f9b69}') && hasCode('.sev-5{--sev:#8054c7}'),
  "Charge severity color endpoints are missing");
const chargeDialog = html.slice(
  html.indexOf('<div id="chgPop"'),
  html.indexOf('<div id="findPop"'));
assert(
  chargeDialog.includes('<b>W</b> Warning')
    && chargeDialog.includes('<b>P</b> Permanent confinement')
    && chargeDialog.includes('<b>E</b> Execution'),
  "Compact W/P/E legend is missing");
assert(
  !chargeDialog.includes('Verified against') && !chargeDialog.includes('source assigns'),
  "Long source paragraphs should not appear above the charge list");

// Every charge matches the source form exactly.
for (const [code, name, range] of expected) {
  const matches = api.RAW_CHARGES.filter(c => c.code === code && c.name === name);
  assert.strictEqual(matches.length, 1, `Missing or duplicated charge ${code} ${name}`);
  assert.strictEqual(matches[0].range, range, `Wrong source range for ${code} ${name}`);
}

// Source quirks are kept on purpose: 4-03 is used twice, and Terrorism has no listed range (it is
// never guessed).
assert.strictEqual(
  api.CHARGE_DUP_CODES["4-03"],
  2,
  "The duplicate 4-03 source code must be preserved");
assert.strictEqual(
  api.CHARGES.find(c => c.name === "Terrorism").range,
  "",
  "Terrorism's missing source range must not be guessed");

// The list is sorted by code number.
for (let i = 1; i < api.CHARGES.length; i++) {
  assert(
    api.compareCharges(api.CHARGES[i - 1], api.CHARGES[i]) <= 0,
    "Charge list is not sorted by code");
}

// Linked charges: within one chain only the most severe counts. Charges that are not linked, even
// in the same category, stay independent.
const byName = name => api.RAW_CHARGES.find(c => c.name === name);
const calc = names => api.computeCharges(names.map(byName));
let r = calc([
  "Handling Tier 1 Contraband", "Handling Tier 2 Contraband", "Handling Tier 3 Contraband",
  "Handling Tier 4 Contraband", "Handling Tier 5 Contraband"
]);
assert.strictEqual(
  Array.from(r.counted, c => c.name).join("|"),
  "Handling Tier 5 Contraband",
  "Nested contraband tiers should keep only the most severe");
assert.strictEqual(r.dropped.length, 4);
for (const chain of new Set(api.RAW_CHARGES.filter(c => c.chain).map(c => c.chain))) {
  const members = api.RAW_CHARGES.filter(c => c.chain === chain);
  r = api.computeCharges(members);
  const highest = members.slice().sort((a, b) => b.rank - a.rank)[0];
  assert.strictEqual(
    Array.from(r.counted, c => c.name).join("|"),
    highest.name,
    `Wrong most-severe result for linked lineage ${chain}`);
}
r = calc(["Treason", "Refusal of Mental Shielding"]);
assert.strictEqual(r.counted.length, 2, "Independent charges in one category must both count");
r = calc(["Mass Murder", "Prevention of Revival"]);
assert.strictEqual(r.counted.length, 2, "Independent charges in Deadly Crime must both count");
r = calc(["Mass Destruction", "Terrorism"]);
assert.strictEqual(
  r.counted.length,
  2,
  "An independent charge must not merge with a linked charge in the same category");
assert.strictEqual(r.unknown.length, 1);

// Wording of the combined result (chargeSummaryText), including permanent and execution outcomes
// and the missing-range case.
r = calc(["Vandalism", "Bribery"]);
assert.strictEqual(api.chargeSummaryText(r), "2 - 6 minutes");
r = calc(["Disturbance", "Vandalism"]);
assert.strictEqual(api.chargeSummaryText(r), "Warning to 5 minutes");
r = calc(["Treason"]);
assert.strictEqual(
  api.chargeSummaryText(r),
  "Recommended range: 4-03 Treason: Permanent confinement to Execution");
r = calc(["Bribery", "Treason"]);
assert(api.chargeSummaryText(r).includes("Numeric subtotal: 2 - 4 minutes"));
assert(api.chargeSummaryText(r).includes("Permanent confinement to Execution"));
r = calc(["Terrorism"]);
assert(api.chargeSummaryText(r).startsWith("No complete combined recommendation"));
assert(!api.chargeSummaryText(r).match(/\b0\s*-\s*0\b/));

// The generated report: charges in code order with a Details field each, fill, sign, and date
// fields, and exactly five blank lines under the stamp label (stamps and signatures are applied
// below that label in game).
r = calc(["Handling Tier 1 Contraband", "Handling Tier 3 Contraband", "Bribery"]);
const report = api.chargeReportMarkup(r);
assert(report.includes("[head=2]Applied Charges[/head]"));
assert(report.includes("3-00 — Handling Tier 3 Contraband (3 - 8)"));
assert(report.includes("2-05 — Bribery (2 - 4)"));
assert(
  report.includes("2-05 — Bribery (2 - 4) — [italic]Details:[/italic] [form]"),
  "Each applied charge needs its own details fill field");
assert.strictEqual(
  (report.match(/\[italic\]Details:\[\/italic\] \[form\]/g) || []).length,
  r.counted.length,
  "Report needs exactly one details field per applied charge");
assert(
  report.indexOf("2-05 — Bribery") < report.indexOf("3-00 — Handling Tier 3 Contraband"),
  "Report charges must be code-sorted");
assert(report.includes("Not separately sentenced"));
assert(report.includes("1-00 — Handling Tier 1 Contraband"));
assert((report.match(/\[form\]/g) || []).length >= 7, "Report needs interactive fill fields");
assert((report.match(/\[signature\]/g) || []).length >= 1, "Report needs a signature field");
assert(
  (report.match(/\[datetime\]/g) || []).length >= 2,
  "Report needs report and signature dates");
// The report must end with the stamp label followed by exactly five line breaks and nothing else.
// (In this sandbox the stand-in for centerMarkupLine leaves the italic tags in place.)
assert(
  /Place for Stamps and\/or Signatures(\[\/italic\])?\n{5}$/.test(report),
  "The report must end with the stamp label and exactly five line breaks");

// The generated report must pass the app's own markup validator with no issues. The validator is
// cut out of the HTML the same way.
const validatorStart = html.indexOf('const STYLE_TAGS = new Set(');
const validatorEnd = html.indexOf('// Fluent (.ftl) parser', validatorStart);
assert(validatorStart >= 0 && validatorEnd > validatorStart, "Could not locate markup validator");
const validatorContext = vm.createContext({ console });
vm.runInContext(
  html.slice(validatorStart, validatorEnd) + '\nthis.validate=validateMarkup;',
  validatorContext,
  { filename: "markup-validator.js" });
const markupIssues = Array.from(validatorContext.validate(report, 10000));
assert.strictEqual(
  markupIssues.length,
  0,
  `Generated report has markup issues: ${JSON.stringify(markupIssues)}`);
console.log(
  "PASS: 34 charges, compact five-column layout, tooltips, severity colors, verified ranges, "
    + "non-stacking logic, per-charge fields, report spacing, and markup validation.");

// 1.6.4: Minimum - Maximum, time reductions, and officer signature fields
const pick = (...names) => names.map(n => {
  const m = api.CHARGES.filter(c => c.name === n);
  assert.strictEqual(m.length, 1, n);
  return m[0];
});
const mm = (...names) => api.chargeMinMax(api.computeCharges(pick(...names)));
assert.strictEqual(mm("Petty Theft"), "Warning - 3 min");
assert.strictEqual(mm("Petty Theft", "Animal Cruelty"), "Warning - 8 min");
assert.strictEqual(mm("Petty Theft", "Assault"), "1 min - 7 min");
assert.strictEqual(mm("Treason"), "Permanent confinement - Execution");
assert.strictEqual(mm("Corporate Negligence"), "5 min - Permanent confinement");

// The exact combination from the 1.6.3 screenshot: numeric 7 - 25, plus Prevention of Revival 15 -
// E
assert.strictEqual(
  mm("Petty Theft", "Animal Cruelty", "Major Assault", "Mass Destruction", "Prevention of Revival"),
  "22 min - Execution");

// Linked charges still collapse before stacking: Murder supersedes Endangerment
assert.strictEqual(mm("Endangerment", "Murder"), "5 min - 15 min");
assert.strictEqual(mm("Terrorism"), "Range not listed (no listed range: 5-04 Terrorism)");
assert.strictEqual(mm("Terrorism", "Assault"), "1 min - 4 min (no listed range: 5-04 Terrorism)");
const rep2 = api.chargeReportMarkup(
  api.computeCharges(pick("Petty Theft", "Prevention of Revival")));
for (const want of [
  "Reporting Officer: [signature]", "[bold]Suggested Sentencing:[/bold] 15 min - Execution",
  "[bold]Time Reductions:[/bold]", "[check] Good behavior", "[check] Turned self in",
  "[check] Cooperated with Security", "[check] Pleaded guilty", "[check] Other: [form]",
  "[bold]Time reduced by:[/bold] [form]", "[bold]Details:[/bold] [form]",
  "[bold]Witnesses:[/bold] [form]"
])
  assert(rep2.includes(want), "Report is missing: " + want);
assert(
  !rep2.includes("Incident Details and Evidence") && !rep2.includes("Sentencing guidance"),
  "Old report wording is still present");
assert(
  !html.includes("Sentencing guidance"),
  "Sentencing guidance wording remains somewhere in the app");
assert(
  !html.includes("From: [form]"),
  "An NT Security header still uses a fill field for the officer");

// Two places: the Alt. form generator, and the header of the bundled Criminal Charges (Fillable)
// form.
assert.strictEqual(
  (html.match(/From: \[signature\]/g) || []).length,
  2,
  "Expected the Alt. form generator and the Fillable form header to use a signature field");
console.log("1.6.4 checks passed");

// ---- 1.6.5: Lady Liliana report style ----
{
  const fs2 = require("fs");
  const html = fs2.readFileSync(__dirname + "/Blimpuf-Paperwork-Studio.html", "utf8");
  const docs = DOCS;
  const fnSrc = html.match(/function lilianaChargesMarkup[\s\S]*?\n}\n/)[0];
  const lil = new Function(fnSrc + "return lilianaChargesMarkup;")();
  const ok2 = (c, m) => {
    if (!c) {
      console.error("FAIL: " + m);
      process.exitCode = 1;
    }
    else console.log("ok - " + m);
  };
  ok2(
    /id="chgStyle"/.test(html) && /value="liliana-fill"/.test(html) && /value="liliana"/.test(html),
    "report style dropdown exists");
  for (const [fill, name] of [[true, "Criminal Charges (Fillable)"], [false, "Criminal Charges"]]) {
    const d = docs.find(x => x.group === "Security Forms" && x.name === name);
    ok2(!!d, name + " bundled");
    // Every charge must be findable on her form.
    const all = { counted: api.CHARGES };
    const res = lil(all, d.text, fill);
    ok2(
      res.missed.length === 0,
      name
        + ": all "
        + api.CHARGES.length
        + " charges tickable"
        + (res.missed.length ? " (missed " + res.missed.join("; ") + ")" : ""));
    const one = lil({ counted: [api.CHARGES[0]] }, d.text, fill);
    const diff = one.text.split("\n").filter((l, i) => l !== d.text.split("\n")[i]);
    ok2(
      diff.length === 1 && diff[0].includes(fill ? "✔" : "\\[X]"),
      name + ": exactly one line changed when one charge ticked");
  }
}

// ---- 1.6.6: Suggested Sentencing, aligned reductions, Actions Taken, Alt. form ----
{
  const h = require("fs").readFileSync(__dirname + "/Blimpuf-Paperwork-Studio.html", "utf8");
  const docs = DOCS;
  const fill = docs.find(x => x.name === "Criminal Charges (Fillable)").text;
  const t = (c, m) => {
    if (!c) {
      console.error("FAIL: " + m);
      process.exitCode = 1;
    }
    else console.log("ok - " + m);
  };
  const by = code => api.CHARGES.find(c => c.code === code);
  const rep = api.chargeReportMarkup(
    api.computeCharges([by("3-02")]),
    { actions: [1, 5], reductions: [0] });
  t(
    !rep.includes("Minimum - Maximum") && rep.includes("[bold]Suggested Sentencing:[/bold]"),
    "Suggested Sentencing label");
  t(
    api
      .reductionLines()
      .slice(1, 6)
      .every(l => /^\[check\] [^\[]+/.test(l) && !/   \[check\]/.test(l)),
    "one reduction box per line");
  t(
    rep.includes("✔ Searched")
      && rep.includes("✔ Arrested for Sentencing")
      && rep.includes("[check] Let go with a warning")
      && rep.includes("✔ Turned self in")
      && rep.includes("[check] Good behavior"),
    "actions and reductions pre-ticked from picks");
  const alt = api.altChargesMarkup(api.computeCharges([by("3-02"), by("1-07")]), fill, [2]).text;
  t(
    alt.includes("Violent Crime")
      && alt.includes("Fraud")
      && !alt.includes("Deadly Crime")
      && !alt.includes("Handling Contraband")
      && !alt.includes("Additional Crimes"),
    "Alt keeps only charged sections");
  t(
    alt.includes("3-02 ✔ Major Assault")
      && alt.includes("1-07 ✔ Petty Fraud")
      && alt.includes("✔ Fined for [form] Credits")
      && alt.includes("Actions Taken")
      && alt.includes("From: [signature]"),
    "Alt ticks charges and actions");
  t(
    /id="chgActions"/.test(h) && /id="chgReds"/.test(h) && /value="alt"/.test(h),
    "popup has Actions, Reductions, and Alt option");
}

// ---- 1.6.7: used/all display, Lethals used, signature and stamp area ----
{
  const h = require("fs").readFileSync(__dirname + "/Blimpuf-Paperwork-Studio.html", "utf8");
  const fill = DOCS.find(x => x.name === "Criminal Charges (Fillable)").text;
  const t = (c, m) => {
    if (!c) {
      console.error("FAIL: " + m);
      process.exitCode = 1;
    }
    else console.log("ok - " + m);
  };
  const by = code => api.CHARGES.find(c => c.code === code);
  const r = api.computeCharges([by("2-02"), by("3-05"), by("4-02")]);
  const used = api.altChargesMarkup(r, fill, [4], "used").text;
  t(
    !used.includes("[check] Major Assault")
      && !used.includes("Trespass (W - 2)")
      && !used.includes("Bribery")
      && used.includes("[bullet]3-05 ✔ Secure Trespass"),
    "Alt used: only charged lines, re-bulleted");
  t(
    used.includes("✔ Lethals used")
      && !used.includes("Non-lethals used")
      && !used.includes("Stunned using non-lethals"),
    "Alt uses new action list");
  const tail = used.split("\n");
  const st = tail.findIndex(l => l.includes("Place for Stamps"));
  t(
    used.includes("Officer Signature:[/bold] [signature]")
      && st > 0
      && tail.slice(st + 1).length === 5
      && tail.slice(st + 1).every(l => l === ""),
    "Alt has signature and exactly 5 blank lines under stamp label");
  const all = api.altChargesMarkup(r, fill, [], "all").text;
  t(
    all.includes("Handling Contraband")
      && all.includes("[check] Major Assault")
      && all.includes("2-02 ✔ Assault"),
    "Alt all: every section and charge");
  const repAll = api.chargeReportMarkup(r, { display: "all" });
  t(
    repAll.includes("[bullet]✔ 2-02 — Assault")
      && repAll.includes("[bullet][check] 1-00 — Handling Tier 1 Contraband")
      && (repAll.match(/\[bullet\]/g) || []).length === 34,
    "Report all: 34 charges with applied ticked");
  t(!api.chargeReportMarkup(r, {}).includes("[check] 1-00"), "Report used: only applied charges");
  t(/id="chgDisplay"/.test(h), "Show dropdown exists");
}

// ---- 1.6.8: used mode hides unpicked actions and reductions ----
{
  const h = require("fs").readFileSync(__dirname + "/Blimpuf-Paperwork-Studio.html", "utf8");
  const fill = DOCS.find(x => x.name === "Criminal Charges (Fillable)").text;
  const t = (c, m) => {
    if (!c) {
      console.error("FAIL: " + m);
      process.exitCode = 1;
    }
    else console.log("ok - " + m);
  };
  const r = api.computeCharges([api.CHARGES.find(c => c.code === "3-02")]);
  const u = api.chargeReportMarkup(r, { display: "used", actions: [0, 5], reductions: [] });
  t(
    u.includes("✔ Let go with a warning")
      && u.includes("✔ Arrested for Sentencing")
      && !u.includes("[check] Searched")
      && !u.includes("Lethals"),
    "used: only picked actions");
  t(
    !u.includes("Time Reductions") && !u.includes("Time reduced by"),
    "used: no reductions section when none picked");
  t(!/\n\n\n/.test(u.split("Place for Stamps")[0]), "used: no doubled blank lines");
  const n = api.chargeReportMarkup(r, { display: "used" });
  t(
    !n.includes("Actions Taken") && !n.includes("Time Reductions"),
    "used: both sections omitted when nothing picked");
  const a = api.chargeReportMarkup(r, { display: "all", actions: [0], reductions: [3] });
  t(
    a.includes("[check] Searched")
      && a.includes("✔ Good behavior")
      && a.includes("[check] Pleaded guilty"),
    "all: every item shown");
  const alt = api.altChargesMarkup(r, fill, [3], "used").text;
  t(
    alt.includes("✔ Non-lethals used") && !alt.includes("[check] Searched"),
    "Alt used: only picked actions");
  t(
    !api.altChargesMarkup(r, fill, [], "used").text.includes("Actions Taken"),
    "Alt used: no actions section when none picked");
}

// ---- 1.6.9: notice when Show does not apply ----
{
  const h = require("fs").readFileSync(__dirname + "/Blimpuf-Paperwork-Studio.html", "utf8");
  const t = (c, m) => {
    if (!c) {
      console.error("FAIL: " + m);
      process.exitCode = 1;
    }
    else console.log("ok - " + m);
  };
  t(
    /id="chgNote"[^>]*hidden/.test(h)
      && /chgStyleSync/.test(h)
      && /\$\("chgDisplay"\)\.disabled=orig/.test(squash(h)),
    "Show disabled with a notice for Liliana's originals");
}

// ---- 1.7.0: ordering, Other lines, Alt fill on ticked charges, readable dropdowns ----
{
  const h = require("fs").readFileSync(__dirname + "/Blimpuf-Paperwork-Studio.html", "utf8");
  const fill = DOCS.find(x => x.name === "Criminal Charges (Fillable)").text;
  const t = (c, m) => {
    if (!c) {
      console.error("FAIL: " + m);
      process.exitCode = 1;
    }
    else console.log("ok - " + m);
  };
  const by = code => api.CHARGES.find(c => c.code === code);
  const all = api.chargeReportMarkup(api.computeCharges([by("3-02")]), { display: "all" });
  const order = (list, from = 0) => list
    .map(x => all.indexOf("[check] " + x, from))
    .every((v, i, a) => v > 0 && (!i || v > a[i - 1]));
  t(order([
    "Let go with a warning", "Searched", "Fined for [form] Credits", "Non-lethals used",
    "Lethals used", "Arrested for Sentencing", "Other: [form]"
  ]), "actions ordered by escalation, with Other");
  t(order([
    "Turned self in", "Cooperated with Security", "Pleaded guilty", "Good behavior", "Other: [form]"
  ], all.indexOf("Time Reductions")), "reductions ordered, with Other");
  const r = api.computeCharges([by("3-05"), by("2-02")]);
  const u = api.altChargesMarkup(r, fill, [], "used").text;
  t(
    u.includes("[bullet]3-05 ✔ Secure Trespass (2 - 8): [form]")
      && u.includes("2-02 ✔ Assault (1 - 4): [form]"),
    "Alt used: colon and fill on ticked charges");
  const a = api.altChargesMarkup(r, fill, [], "all").text;
  t(
    a.includes("3-05 ✔ Secure Trespass (2 - 8): [form]")
      && a.includes("[check] Major Assault (2 - 7)\n"),
    "Alt all: fill only on ticked charges");
  t(
    /\.chgstyle select\{[^}]*color:var\(--text\)/.test(squash(h))
      && /flex-direction:column/.test(squash(h))
      && h.includes("<b>Suggested Sentencing:</b>"),
    "readable dropdowns, vertical lists, popup label");
}

// ---- 1.7.1: Alt shows Suggested Sentencing ----
{
  const h = require("fs").readFileSync(__dirname + "/Blimpuf-Paperwork-Studio.html", "utf8");
  const fill = DOCS.find(x => x.name === "Criminal Charges (Fillable)").text;
  const t = (c, m) => {
    if (!c) {
      console.error("FAIL: " + m);
      process.exitCode = 1;
    }
    else console.log("ok - " + m);
  };
  const r = api.computeCharges(
    ["5-01", "2-02", "1-07"].map(c => api.CHARGES.find(q => q.code === c)));
  for (const d of ["used", "all"]) {
    const x = api.altChargesMarkup(r, fill, [], d).text;
    const i = x.indexOf("Suggested Sentencing:[/head] " + api.chargeMinMax(r));
    t(
      i > 0 && i < x.indexOf("Actions Taken") || i > 0 && !x.includes("Actions Taken"),
      "Alt " + d + ": Suggested Sentencing above Actions Taken (" + api.chargeMinMax(r) + ")");
  }
}

// ---- 1.8.0: Security blue, five lines under the stamp label, size controls, Decorations ----
{
  const t = (ok, message) => {
    if (!ok) {
      console.error("FAIL: " + message);
      process.exitCode = 1;
    } else console.log("ok - " + message);
  };
  const by = code => api.CHARGES.find(c => c.code === code);
  const label = "Place for Stamps and/or Signatures";

  // Security blue: the report and the bundled Criminal Charges forms use #2C6682, not #02cfe0
  const reportText = api.chargeReportMarkup(api.computeCharges([by("3-02")]), {});
  t(
    reportText.includes("[color=#2C6682]░█▄▄█░") && !/02cfe0/i.test(reportText),
    "Charge report header uses Security blue #2C6682");
  for (const name of ["Criminal Charges", "Criminal Charges (Fillable)"]) {
    const text = DOCS.find(x => x.name === name).text;
    t(
      text.includes("[color=#2C6682]░█▄▄█░") && !/02cfe0/i.test(text),
      name + " header uses Security blue #2C6682");
  }
  const fillable = DOCS.find(x => x.name === "Criminal Charges (Fillable)").text;
  const altText = api.altChargesMarkup(api.computeCharges([by("3-02")]), fillable, [], "used").text;
  t(
    altText.includes("[color=#2C6682]") && !/02cfe0/i.test(altText),
    "Criminal Charges (Alt.) uses Security blue #2C6682");
  t(
    hasCode('["Security", "#02cfe0"]') && hasCode('["Security blue (CDSW)", "#2C6682"]'),
    "Color popup keeps the game's Security color and adds the CDSW blue");

  // The stamp area is a divider, the label, and exactly five blank lines, with nothing after
  const ending = new RegExp(label + "(\\[/italic\\])?\\n{5}$");
  const area = api.stampAreaLines();
  t(
    area.length === 2 + 5 && area.slice(2).every(line => line === ""),
    "stampAreaLines is the divider, the label, and five blank lines");
  t(api.STAMP_BLANK_LINES === 5, "The stamp area is five blank lines");
  t(
    ending.test(area.join("\n")),
    "stampAreaLines ends with the label and exactly five line breaks");
  t(ending.test(api.altChargesMarkup(api.computeCharges([by("3-02")]), fillable, [], "all").text),
    "Criminal Charges (Alt.) ends with the label and exactly five line breaks");

  // Insert > Stamp area adds the stamp area to the end, and never more than one
  const once = api.withStampArea("Report text");
  t(once.startsWith("Report text\n") && ending.test(once), "Stamp area is added to the end");
  t(api.withStampArea(once) === once, "Adding the stamp area twice gives the same text");
  t(
    api.withStampArea("Body\n\n\n\n") === api.withStampArea("Body"),
    "Blank lines at the end are not kept in front of the stamp area");
  const tenLines = "Body\n────────\n[italic]" + label + "[/italic]" + "\n".repeat(11);
  t(
    api.withStampArea(tenLines) === api.withStampArea("Body"),
    "An old stamp area (ten blank lines) is replaced, not added to");
  const brailleLabel = "Body\n   ────────\n\u2800      [italic]" + label + "[/italic]\n\n\n";
  t(
    api.withStampArea(brailleLabel) === api.withStampArea("Body"),
    "A label that starts with the invisible braille blank is recognised too");
  t(api.withStampArea("") === area.join("\n"), "An empty document gets just the stamp area");
  const sentence = "The label reads " + label + " in the template.";
  t(
    api.withStampArea(sentence).startsWith(sentence + "\n"),
    "A sentence that only mentions the label is kept, not removed");

  // New from template: the footer is the same stamp area
  t(
    ending.test(api.buildFooter({ stamp: true }).join("\n")),
    "Template footer ends with the stamp area");
  t(
    !api.buildFooter({ sign: true, stamp: false }).join("\n").includes(label),
    "Template footer without a stamp area has no label");
  const both = api.buildFooter({ sign: true, stamp: true });
  t(
    both[both.findIndex(line => line.includes("Signed:")) + 1] === "",
    "One blank line separates the Signed line from the stamp area");

  // Every bundled document with a stamp label has exactly five lines below it. CC (Fake) is the
  // one exception: it has two stamp boxes printed under the label (ten lines).
  const exceptions = { "CC Communication (Fake)": 10 };
  const wrong = [];
  let withLabel = 0;
  for (const d of DOCS) {
    const lines = d.text.split("\n");
    const at = lines.findIndex(line => line.includes(label));
    if (at < 0) continue;
    withLabel++;
    const below = lines.length - 1 - at;
    if (below !== (exceptions[d.name] || 5)) wrong.push(d.name + " (" + below + ")");
  }
  t(
    withLabel >= 18 && wrong.length === 0,
    "Bundled documents: five lines below the label " + wrong);

  // The page: no stamp dialog any more, and the new size controls and Decorations menu exist
  t(
    !html.includes('id="footPop"') && !/id="(ftAbove|ftBelow|ftLabel|ftSign)"/.test(html),
    "Insert > Stamp area has no dialog");
  t(
    hasCode("withStampArea(src.value)") && hasCode("replaceRange(0, src.value.length, updated)"),
    "Insert > Stamp area adds the stamp area to the end of the document");
  t(
    !/id="(bdAbove|bdBelow|bdLabel)"/.test(html),
    "New from template has no stamp space or label boxes");
  t(
    ["winWidth", "widthReset", "winHeight", "fitText", "defaultSize"]
      .every(id => html.includes('id="' + id + '"')) && !html.includes('id="gameHeight"'),
    "Size controls: width reset, height, fit to text, and default size replace Game height");
  t(
    hasCode('<input id="winHeight" type="range" min="150" max="1000" step="1" value="660">'),
    "Height slider runs from 150 to 1000 and starts at 660");
  t(
    hasCode("const DEFAULT_PAPER_WIDTH = 510;") && hasCode("const DEFAULT_PAPER_HEIGHT = 660;"),
    "Default paper size is 510 by 660");
  t(html.includes('id="decoBtn"') && html.includes('id="decoPop"'), "Insert > Decorations exists");

  // Decorations: cut out of the page and run with simple stand-ins for the page
  const decoStart = html.indexOf("/* ---------------- Decorations");
  const decoEnd = html.indexOf("/* My templates (stored in this browser) */", decoStart);
  assert(decoStart > 0 && decoEnd > decoStart, "Could not locate the Decorations section");
  const decoContext = vm.createContext({ console });
  // Stand-ins: every character is 8 pixels wide (tags take no room), the paper is 478 pixels wide,
  // and centering is skipped so the lines can be checked as they are.
  const decoStandIns = [
    "const wrapWidth = () => 478;",
    "const measureMarkupWidth = s => s.replace(/\\[[^\\]]*\\]/g, \"\").length * 8;",
    "const centerMarkupLine = s => s;"
  ].join("\n");
  vm.runInContext(
    decoStandIns + "\n" + html.slice(decoStart, decoEnd)
      + "\nthis.deco = { DECORATIONS, repeatToWidth, decorationLine };",
    decoContext,
    { filename: "decorations.js" });
  const deco = decoContext.deco;
  const textWidth = line => line.replace(/\[[^\]]*\]/g, "").length * 8;
  const plainOpts = { pct: 100, color: "", title: "" };

  const names = deco.DECORATIONS.map(d => d.name);
  t(new Set(names).size === names.length, "Every decoration has its own name");
  t(
    deco.DECORATIONS.every(d => (d.repeat ? 1 : 0) + (d.fixed ? 1 : 0) === 1),
    "Every decoration has either a repeating pattern or a fixed shape");
  // The ones shown to the user when this was planned must be there
  const classic = {
    "Thin line": "─",
    "Double line": "═",
    "Dotted line": "…",
    "Double and thin": "══──"
  };
  t(
    Object.entries(classic).every(([name, pattern]) =>
      deco.DECORATIONS.some(d => d.name === name && d.repeat === pattern)),
    "The classic lines are there: thin, double, dotted, and double-and-thin");
  // Characters outside plain keyboard ones must be ones the game's own documents contain, unless
  // the decoration is marked untested (and is then in the Symbols group)
  const gameCharacters = "─═…•█▀▄░";
  const notKeyboardOrGame = ch => ch.charCodeAt(0) > 127 && !gameCharacters.includes(ch);
  const unsafe = deco.DECORATIONS.filter(
    d => !d.untested && [...(d.repeat || d.fixed)].some(notKeyboardOrGame));
  t(
    unsafe.length === 0,
    "Only game-document characters outside the keyboard set: " + unsafe.map(d => d.name));
  t(
    deco.DECORATIONS.every(d => !!d.untested === d.group.includes("test in game")),
    "Decorations with untested characters are all in the Symbols group");
  t(
    deco.DECORATIONS.every(d => !(d.repeat || d.fixed).endsWith("\\")),
    "No decoration ends with a backslash (it would swallow the closing color tag)");
  const tooWide = deco.DECORATIONS.filter(d => textWidth(deco.decorationLine(d, plainOpts)) > 478);
  t(tooWide.length === 0, "Every decoration fits the paper width: " + tooWide.map(d => d.name));
  const waves = deco.DECORATIONS.find(d => d.name === "Waves");
  t(
    textWidth(deco.decorationLine(waves, { ...plainOpts, pct: 50 }))
      < textWidth(deco.decorationLine(waves, plainOpts)) / 1.5,
    "A smaller width percent gives a shorter line");
  const titled = deco.decorationLine(waves, { ...plainOpts, title: "Notes" });
  t(
    /^~+ Notes ~+$/.test(titled) && textWidth(titled) <= 478,
    "A title sits in the middle of the line");
  const colored = deco.decorationLine(waves, { pct: 100, color: "#2C6682", title: "Notes" });
  t(
    /^\[color=#2C6682\]~+\[\/color\] Notes \[color=#2C6682\]~+\[\/color\]$/.test(colored),
    "Color is put on the pattern, not on the title");
  const cat = deco.DECORATIONS.find(d => d.name === "Little cat");
  t(
    deco.decorationLine(cat, { ...plainOpts, title: "Ignored" }) === cat.fixed,
    "A fixed ornament ignores the title");
  t(deco.repeatToWidth("ab", 5) === "ab", "A pattern is always used at least once");
}
