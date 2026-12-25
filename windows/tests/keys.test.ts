// Presses real keys: bundles the app, loads it in jsdom and clicks the keypad.
import { build } from "esbuild";
import { readFileSync } from "node:fs";
import { JSDOM } from "jsdom";
import { TOPICS } from "../src/core/help.ts";
import { VI, translate } from "../src/core/i18n.ts";

const js = (await build({
  entryPoints: ["src/main.ts"], bundle: true, write: false, format: "iife", loader: { ".css": "empty" }
})).outputFiles[0].text;

let passed = 0, failed = 0;
const eq = (name: string, got: unknown, want: unknown) => {
  if (got === want) { passed++; console.log(`  [PASS] ${name}`); }
  else { failed++; console.error(`  [FAIL] ${name}  (got ${JSON.stringify(got)}, want ${JSON.stringify(want)})`); }
};

// Keys: a digit, a data-act name, "~Key" for the hardware keyboard, "#id" or "[sel]" for a click.
function press(keys: string) {
  const dom = new JSDOM(`<div id="app"></div>`, { runScripts: "outside-only", url: "http://localhost/" });
  const { window } = dom, { document } = window;
  window.eval(js);
  const go = (seq: string) => {
    for (const k of seq.split(" ").filter(Boolean)) {
      if (k[0] === "~") { window.dispatchEvent(new window.KeyboardEvent("keydown", { key: k.slice(1) })); continue; }
      const sel = k[0] === "#" || k[0] === "[" ? k : /^\d$/.test(k) ? `[data-num="${k}"]` : `[data-act="${k}"]`;
      const el = document.querySelector<HTMLElement>(sel);
      if (!el) throw new Error(`no key ${k}`);
      el.click();
    }
    return api;
  };
  const text = (sel: string) => (document.querySelector(sel)?.textContent ?? "").replace(/\s+/g, " ").trim();
  const api = {
    go, text, document, window,
    mode: () => text(".lcd-mode"), expr: () => text(".calc-expr"), ans: () => text(".calc-ans"),
    hist: () => document.querySelectorAll("[data-hist]").length,
    val: (id: string) => document.querySelector<HTMLInputElement>(id)!.value,
    type: (id: string, v: string) => {
      const el = document.querySelector<HTMLInputElement>(id)!;
      el.value = v; el.dispatchEvent(new window.Event("input", { bubbles: true })); return api;
    }
  };
  return go(keys);
}
// Recall: STO/ALPHA share the variable keys (neg = A, drg = B, mplus = M, lp = x, rp = y).
const recall = (keys: string, v: string) => press(`${keys} ac alpha ${v} eq`).ans();

console.log("Key sequence tests...");
// AC / ON / Esc leave every screen and clear everything pending
for (const [name, seq] of [
  ["STO STO", "5 eq sto sto"], ["SHIFT STO", "5 eq shift sto"], ["CONST", "shift 7"], ["CONV", "shift 8"],
  ["MATRIX", "shift 4"], ["STO armed", "5 eq sto"], ["hyp", "hyp"], ["SHIFT", "shift"], ["ALPHA", "alpha"],
  ["SOLVE", "varx sq sub 4 shift calc eq"], ["CALC", "varx calc"], ["error", "5 div 0 eq"], ["MODE", "mode"]
]) for (const key of ["ac", "on", "~Escape"]) {
  const p = press(`${seq} ${key}`);
  eq(`${name} → ${key}`, [p.mode(), p.expr(), p.ans(), p.hist(), p.document.querySelectorAll(".badge.inv").length].join("|"), "COMP||0|0|1");
  eq(`${name} → ${key} → sin`, p.go("sin").expr(), "sin(");
}
eq("AC keeps variables", recall("5 eq sto neg", "neg"), "5");
eq("AC keeps Ans", press("5 eq ac ans eq").ans(), "5");
eq("▲ after AC recalls the last expression", press("1 add 2 eq ac up").expr(), "1+2");
eq("keyboard ▲ does the same", press("1 add 2 eq ac ~ArrowUp").expr(), "1+2");
eq("S⇔D after AC does not bring back the old result", press("5 eq ac sd").ans(), "0");
eq("+ after AC does not type Ans", press("5 eq ac add").expr(), "+");
eq("+ after = types Ans", press("5 eq add").expr(), "Ans+");
eq("AC from the variable screen returns to CMPLX", press("shift 2 1 eq shift sto ac").mode(), "CMPLX");
eq("history reappears for new results only", press("1 eq ac 2 eq").hist(), 1);

// STO / M+ / FACT use what is on screen, not an older result
eq("5= AC 7 STO B", recall("5 eq ac 7 sto drg", "drg"), "7");
eq("5= 7 STO B", recall("5 eq 7 sto drg", "drg"), "7");
eq("4= STO A 3 STO A", recall("4 eq sto neg 3 sto neg", "neg"), "3");
eq("5= AC 7 M+", recall("5 eq ac 7 mplus", "mplus"), "7");
eq("5 M+ then 2 M−", recall("5 mplus 2 shift mplus", "mplus"), "3");
eq("5= STO A stores the result", recall("5 eq sto neg", "neg"), "5");
eq("5= DEL 8 STO A", recall("5 eq del 8 sto neg", "neg"), "8");
eq("5= ◄ STO A", recall("5 eq left sto neg", "neg"), "5");
eq("AC STO A stores Ans", recall("5 eq ac sto neg", "neg"), "5");
eq("error does not overwrite a variable", recall("8 eq sto neg 1 div 0 eq sto neg", "neg"), "8");
eq("unevaluated error does not overwrite either", recall("8 eq sto neg 1 div 0 sto neg", "neg"), "8");
eq("variable screen STO uses the typed expression", recall("5 eq 7 shift sto [data-sto=\"A\"]", "neg"), "7");
eq("variable screen lists y and z", press("5 eq sto rp shift sto").text(".lcd-body").includes("y=5"), true);
eq("recalled history stores its own result", (() => {
  const p = press("5 eq ans add 1 eq 1 eq"); (p.document.querySelectorAll<HTMLElement>("[data-hist]")[0]).click();
  return p.go("sto neg ac alpha neg eq").ans();
})(), "6");
eq("12= AC 7 FACT", press("1 2 eq ac 7 #btnFact").ans(), "7");
eq("FACT of a non-integer", press("2 dot 5 eq #btnFact").ans(), "Math ERROR");
eq("typing clears the old result", press("5 eq 7").ans(), "0");

// CALC / SOLVE accept the keypad
{
  const p = press("varx sq calc 1 2");
  eq("CALC keypad entry stays in CALC", p.val("#solveInitIn"), "12");
  eq("CALC DEL", p.go("del").val("#solveInitIn"), "1");
  eq("CALC x=1.5 → x²", p.go("dot 5 eq").text(".solve-out"), "Result = 9/4");
  eq("CALC negative", press("varx sq calc neg 3 eq").text(".solve-out"), "Result = 9");
  eq("CALC fraction key", press("varx calc 1 frac 2 eq").text(".solve-out"), "Result = 1/2");
}
eq("= uses the edited equation", press("shift calc").type("#solveEqIn", "x=7").go("eq").text(".solve-out"), "X = 7");
eq("reopening SOLVE clears the old answer", press("varx sub 2 shift calc eq ac varx shift calc").text(".solve-out"), "");

// Keys whose labels did nothing
eq("Pol(3,4)", press("shift add 3 shift rp 4 rp eq").ans(), "r=5, θ=53.13010235");
eq("Pol stores y", recall("shift add 3 shift rp 4 rp eq", "rp"), "53.13010235");
eq("Pol survives S⇔D", press("shift add 3 shift rp 4 rp eq sd").ans(), "r=5, θ=53.13010235");
eq("Rec(2,30)", press("shift sub 2 shift rp 3 0 rp eq sd").ans(), "x=1.732050808, y=1");
eq("Rnd", press("shift 0").expr(), "Rnd(");
eq("INS then √", press("9 left shift del sqrt right eq").ans(), "3");
eq("INS is cancelled by AC", press("shift del ac 9 left sqrt").document.querySelectorAll(".nslot").length, 1);

eq("triple root is grouped", (() => {
  const p = press("shift 6"); const s = p.document.querySelector<HTMLSelectElement>("#eqSubSel")!;
  s.value = "poly3"; s.dispatchEvent(new p.window.Event("change"));
  ["1", "-3", "3", "-1"].forEach((v, i) => p.type(`[data-poly="${i}"]`, v));
  return p.go("#eqSolveBtn").text(".lcd-body").includes("x1 = x2 = x3 = 1");
})(), true);

// Lookup screens
{
  const p = press("2 mode [data-open=\"ELEM\"]").type("#elemQ", "vang");
  eq("element search narrows the list", p.text("#elemList"), "79 AuGold196.97");
  p.document.querySelector<HTMLElement>("#elemList .look-row")!.click();
  eq("inserting returns to COMP", [p.mode(), p.expr()].join("|"), "COMP|2(196.97)");
  eq("2 then Au = 2 × 196.97", p.go("eq sd").ans(), "393.94");
}
// CONST as on the fx-580VN X: SHIFT 7, category, item; the constant is one symbol in the expression
{
  const p = press("shift 7 1 1 mul shift 7 1 3 eq");
  eq("h × c", [p.expr(), p.ans()].join("|"), "h×c₀|1.986445857×10^-25");
  eq("manual example: 1 ÷ √(ε₀μ₀)", press("1 frac sqrt shift 7 1 4 shift 7 1 5 eq sd").ans(), "299792458");
  eq("picked by letter key (D = μₚ)", press("shift 7 3 sin").expr(), "μₚ");
  eq("picked by M", press("shift 7 3 mplus").expr(), "μμ");
  eq("picked by x", press("shift 7 3 varx").expr(), "mτ");
  eq("picked on the hardware keyboard", press("shift 7 ~3 ~d").expr(), "μₚ");
  eq("no item under that key", press("shift 7 6 9").mode(), "CONST");
  eq("DEL removes the whole constant", press("2 shift 7 1 1 del").expr(), "2");
  eq("2c₀ multiplies", press("2 shift 7 1 3 eq sd").ans(), "599584916");
  eq("a fraction takes the constant as numerator", press("shift 7 5 1 frac 2 eq sd").ans(), "4.903325");
  eq("elementary charge is not Euler's e", press("shift 7 2 3 eq").ans(), "1.602176634×10^-19");
  eq("negative constant after minus", press("5 sub shift 7 3 cos eq sd").ans(), "5");
  eq("◀ goes back to the categories", press("shift 7 1 left 5 1").expr(), "g");
  eq("hardware ← goes back", press("shift 7 1 ~ArrowLeft 5 1").expr(), "g");
  eq("the menu starts at the categories again", press("shift 7 1 1 shift 7 5 1").expr(), "hg");
  eq("click a row", press("shift 7 [data-pick='1'] [data-pick='3']").expr(), "c₀");
  eq("AC leaves the menu", press("shift 7 1 ac").mode(), "COMP");
  eq("STO still works after a constant", recall("shift 7 5 1 sto neg", "neg"), "9.80665");
  eq("constants return to CMPLX", press("shift 2 shift 7 1 3").mode(), "CMPLX");
}
// Conversions as on the fx-880BTG: a command typed after the number
{
  const p = press("5 shift 8 1 2 eq");
  eq("manual example: 5cm▸in", [p.expr(), p.text(".calc-ans")].join("|"), "5cm▸in|1.968503937");
  eq("100 km/h in m/s", press("1 0 0 shift 8 5 1 eq").ans(), "27.77777778");
  eq("S⇔D gives the exact fraction", p.go("sd sd").text(".calc-ans"), "250127");
  eq("DEL removes the whole command", press("5 shift 8 1 2 del").expr(), "5");
  eq("10th command is on A", press("1 shift 8 1 neg").expr(), "1m▸n mile");
  eq("a command after a result uses Ans", press("5 eq shift 8 1 1 eq sd").expr(), "Ansin▸cm");
  eq("−40 °F", press("neg 4 0 shift 8 9 1 eq").ans(), "-40");
  eq("no number before the command", press("shift 8 1 1 eq").ans(), "Syntax ERROR");
}
// The free converter keeps the pairs that Casio has no command for
{
  const p = press("shift 8 1");
  eq("starts with the first pair", p.text("#convOut"), "= 254 cm");
  eq("swap direction", p.go("#convSwap").text("#convOut"), "= 39.37007874 in");
  eq("live update", p.go("#convSwap").type("#convIn", "1/2").text("#convOut"), "= 1.27 cm");
  eq("bad input", p.type("#convIn", "abc)").text("#convOut"), "—");
  eq("insert the converted value", p.type("#convIn", "2").go("#convIns").expr(), "(5.08)");
}

// Guide: every example is pressed and must give the printed result
for (const topic of TOPICS) for (const ex of topic.examples ?? []) {
  const p = press(ex.keys), flat = (s: string) => s.replace(/[\s/]/g, "");
  eq(`guide ${topic.id}: ${ex.keys}`, flat(p.text(".solve-out") || p.ans()), flat(ex.out));
}
{
  const ids = [...press("mode").document.querySelectorAll<HTMLElement>("[data-open]")].map(m => m.dataset.open!);
  eq("every mode has a topic", ids.filter(id => !TOPICS.some(x => x.id === id)).join(), "");
  const openTopic = (p: ReturnType<typeof press>) => [...p.document.querySelectorAll<HTMLElement>(".help details[open]")].map(d => d.dataset.topic).join();
  eq("each screen opens its own topic", ids.filter(id => openTopic(press(`2 mode [data-open="${id}"] #btnHelp`)) !== id).join(), "");
  eq("a fresh calculator opens Start here", openTopic(press("#btnHelp")), "HOME");
  eq("SOLVE opens its topic", openTopic(press("varx shift calc #btnHelp")), "SOLVE");
  const p = press("1 add 2 #btnHelp ~5 ~Escape");
  eq("Esc closes the guide and keeps the expression", [p.document.querySelectorAll(".help").length, p.expr()].join("|"), "0|1+2");
  eq("Close button", press("#btnHelp #helpClose").document.querySelectorAll(".help").length, 0);
  eq("no raw key names", [...press("#btnHelp").document.querySelectorAll(".help kbd")].filter(k => /^#|^[a-z]{2,}\d*$/.test(k.textContent!) && !["sin", "log", "hyp"].includes(k.textContent!)).length, 0);
  const texts = TOPICS.flatMap(x => [x, ...(x.notes ?? []), ...(x.examples ?? [])]);
  eq("guide: English has no Vietnamese, and each text has its own translation",
    texts.filter(x => /[ăâđêôơưạảấầẩẫậắằẳẵặẹẻẽếềểễệỉịọỏốồổỗộớờởỡợụủứừửữựỳỵỷỹ]/i.test(x.en) || x.en === x.vi).map(x => x.en).join("|"), "");
}

// Languages: visit every screen, run it, try every option, and look at all visible text
function sweep(vi: boolean): Set<string> {
  const seen = new Set<string>();
  const modes = press("mode").document.querySelectorAll<HTMLElement>("[data-open]");
  const screens = [...[...modes].map(m => `mode [data-open="${m.dataset.open}"]`), "5 eq sto sto", ..."123456".split("").map(n => `shift 7 ${n}`), ..."123456789".split("").map(n => `shift 8 ${n}`), "varx calc eq", "shift calc eq", "1 div 0 eq", "tiY"];
  for (const seq of screens) {
    const p = press((vi ? "#btnLang " : "") + seq);
    const look = () => {
      for (const el of p.document.querySelectorAll<HTMLElement>(".lcd *, .header *, .lcd input")) {
        for (const n of el.childNodes) if (n.nodeType === 3 && n.textContent!.trim()) seen.add(n.textContent!.trim());
        for (const at of ["title", "placeholder"]) if (el.getAttribute(at)) seen.add(el.getAttribute(at)!);
      }
    };
    const run = () => { p.document.querySelectorAll<HTMLElement>('.lcd .lcd-btn:not(.sec):not(#closeSolve):not(#convIns):not(#gPlotBtn)').forEach(b => p.document.getElementById(b.id)?.click()); look(); };
    look(); run();
    for (const id of [...p.document.querySelectorAll<HTMLSelectElement>(".lcd select")].map(x => x.id)) {
      const n = p.document.querySelector<HTMLSelectElement>(`#${id}`)?.options.length ?? 0;
      for (let i = 0; i < n; i++) {
        const sel = p.document.querySelector<HTMLSelectElement>(`#${id}`);
        if (!sel) break;
        sel.selectedIndex = i; sel.dispatchEvent(new p.window.Event("change", { bubbles: true })); run();
      }
    }
  }
  return seen;
}
{
  const en = sweep(false), vi = sweep(true);
  if (process.env.SHOW) console.log("EN:", [...en].join(" | "), "\nVI:", [...vi].join(" | "));
  const vietnamese = /[ăâđêôơưàáảãạằắẳẵặầấẩẫậèéẻẽẹềếểễệìíỉĩịòóỏõọồốổỗộờớởỡợùúủũụừứửữựỳýỷỹỵ]/i;
  eq("English mode shows no Vietnamese", [...en].filter(s => vietnamese.test(s) && s !== "English / Tiếng Việt").join(" | "), "");
  const same = new Set(Object.values(VI));
  eq("Vietnamese mode shows no untranslated text", [...vi].filter(s => translate("vi", s) !== s && !same.has(s)).join(" | "), "");
}
{
  const src = ["mathCore", "solvers"].map(f => readFileSync(`src/core/${f}.ts`, "utf8")).join("");
  const msgs = [...new Set([...src.matchAll(/new Error\("([^"]+)"\)/g)].map(m => m[1]))];
  const plainDetail = /^(Math ERROR: (ln\(0\)|tan|det = 0))$/;
  eq("every error message is translated", msgs.filter(m => {
    const [head, ...rest] = m.split(": ");
    return !VI[head] || (rest.length > 0 && !VI[rest.join(": ")] && !plainDetail.test(m));
  }).join(" | "), "");
}
{
  const p = press("1 div 0 eq #btnLang");
  eq("switching translates what is already on screen", p.ans(), "Lỗi phép tính");
  eq("switching keeps the expression", p.expr(), "1÷0");
  eq("switching back", p.go("#btnLang").ans(), "Math ERROR");
  eq("limit without a value", press("#btnLang mode [data-open=\"LIMIT\"]").type("#lExpr", "sin(1/x)").go("#lRun").text(".lcd-body").includes("Không tồn tại"), true);
  eq("the choice is remembered", press("#btnLang").window.localStorage.getItem("CasioSim.lang"), "vi");
  eq("element names follow the language", press("#btnLang mode [data-open=\"ELEM\"]").type("#elemQ", "gold").text("#elemList"), "79 AuVàng196.97");
}

console.log(`\nKeys: ${passed} passed, ${failed} failed`);
if (failed) process.exit(1);
