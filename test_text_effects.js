// Tests for the Corrupted text and Text scrambler effects (Format menu).
// Run with: node test_text_effects.js   (from the folder that holds Blimpuf-Paperwork-Studio.html).
// The effect functions are cut out of the HTML by their banner comments and run in a Node
// sandbox, so no browser is needed.
// When APP_VERSION changes, update the version check below.

const fs = require("fs");
const vm = require("vm");
const assert = require("assert");

const html = fs.readFileSync(__dirname + "/Blimpuf-Paperwork-Studio.html", "utf8");

// The HTML is laid out for people to read, so checks against its source text use squash(): runs of
// spaces and line breaks become one space, spaces next to { } : ; , > = ( ) are dropped, and so is
// the optional ";" before "}". So hasCode('a b{c:d}') also matches "a b {\n  c: d;\n}".
const squash = s => s
  .replace(/\s+/g, " ")
  .replace(/ ?([{}:;,>=()]) ?/g, "$1")
  .replace(/;}/g, "}");
const flatHtml = squash(html);
const hasCode = snippet => flatHtml.includes(squash(snippet));

// Cut the effects section out of the app script, between its two banner comments.
const start = html.indexOf("/* ---------------- Unicode text effects ---------------- */");
const end = html.indexOf("/* ---------------- Wire up ---------------- */", start);
assert(start > 0 && end > start, "Could not locate the text effects section");

// Minimal stand-in for the app's parseMarkup: it separates text from [tags], so corruptMarkup can
// leave the tags alone.
function parseMarkup(s) {
  const out = [];
  const tagPattern = /\[[a-zA-Z][^\]]*\]|\[\/[a-zA-Z][^\]]*\]/g;
  let last = 0;
  let m;
  while ((m = tagPattern.exec(s))) {
    if (m.index > last) out.push({ t: "text", v: s.slice(last, m.index) });
    out.push({ t: "open", raw: m[0] });
    last = tagPattern.lastIndex;
  }
  if (last < s.length) out.push({ t: "text", v: s.slice(last) });
  return out;
}

const ctx = { parseMarkup };
vm.createContext(ctx);
vm.runInContext(html.slice(start, end) + "\nthis.fx = { corruptPlain, corruptMarkup };", ctx);
const { corruptPlain, corruptMarkup } = ctx.fx;

// A fixed random source that always returns 0, so results are exact: the first mark is always
// chosen and every letter is affected.
const rng = () => 0;

// ---- Corrupted (light) and the scrambler ----

// Letters gain marks, other characters are untouched, and removing the marks gives back the text.
const light = corruptPlain("Hello 123!", "corrupt", 0, rng);
assert.equal(light.replace(/[\u0300-\u036f]/g, ""), "Hello 123!");
assert.equal(Array.from(corruptPlain("HELLO", "corrupt", 0, rng)).length, 10,
  "Light should add one mark to each letter with the fixed random source");

// The scrambler replaces letters but keeps digits and punctuation.
assert.equal(corruptPlain("Hi 123!", "scramble", 1, rng), "## 123!");

// On markup, the scrambler keeps every tag intact.
const src = "[color=#ff0000][bold]HELLO[/bold] [form] 123[/color]";
const out = corruptMarkup(src, "scramble", 1, rng);
for (const tag of ["[color=#ff0000]", "[bold]", "[/bold]", "[form]", "[/color]"]) {
  assert(out.includes(tag), "Scrambler changed a tag: " + tag);
}
assert(out.includes("#####") && out.includes("123"));

// The page has the controls and the current version.
assert(html.includes('id="corruptBtn"'), "Format > Corrupted menu item is missing");
assert(html.includes('id="scrambleBtn"'), "Format > Text scrambler menu item is missing");
assert(html.includes('id="corruptApply"'), "Apply button is missing");
assert(html.includes('const APP_VERSION = "1.8.0"'), "Expected app version 1.8.0");
console.log("PASS: Corrupted (light), scrambling, preserved markup, UI controls");

// ---- Corrupted (medium) ----

// With the fixed random source every letter gets two marks.
const medium = corruptPlain("HELLO", "corrupt", 0, () => 0, "medium");
assert.equal(Array.from(medium).length, 15,
  "Medium should add two marks to each letter with the fixed random source");
assert.equal(medium.replace(/[\u0300-\u036f]/g, ""), "HELLO");
assert(html.includes("Corrupted…") && html.includes('id="corruptLevel"'));
console.log("PASS: Corrupted light/medium selector and labels");

// ---- Regression checks ----

// The preview is readable in every theme, and controls that do not apply to the current mode stay
// hidden.
assert(hasCode("#corruptPreview{background:var(--panel2);color:var(--text);"),
  "Preview must use theme-aware contrast");
assert(hasCode("#corruptPop [hidden]{display:none!important}"),
  "Hidden mode controls must not appear");
console.log("PASS: theme-aware preview contrast and mode control visibility");
