import { evaluateReal } from "../src/core/mathCore.ts";
import {
  Editor, deleteBack, insertTemplate, insertToken, moveRight, moveVertical, newEditor, renderResult, serialize
} from "../src/core/mathInput.ts";

let passed = 0, failed = 0;
const check = (name: string, ok: boolean, got?: unknown) => {
  if (ok) { passed++; console.log(`  [PASS] ${name}`); }
  else { failed++; console.error(`  [FAIL] ${name}${got === undefined ? "" : `  (got ${JSON.stringify(got)})`}`); }
};
const type = (ed: Editor, keys: string) => {
  for (const k of keys) {
    if (k === "/") insertTemplate(ed, "frac");
    else if (k === "r") insertTemplate(ed, "sqrt");
    else if (k === "^") insertTemplate(ed, "pow");
    else if (k === ">") moveRight(ed);
    else if (k === "<") deleteBack(ed);
    else if (k === "v") moveVertical(ed, "down");
    else if (k === "a") moveVertical(ed, "up");
    else insertToken(ed, k);
  }
  return ed;
};
const val = (keys: string) => evaluateReal(serialize(type(newEditor(), keys).root));

console.log("Natural display editor tests...");
check("1 □/□ 2 → 1/2 = 0.5", val("1/2") === 0.5);
check("frac then digits fills num then den: □/□ 3 → 4 = 0.75", val("/3>4") === 0.75);
check("1+1/2 keeps + outside the fraction = 1.5", val("1+1/2") === 1.5);
check("1/2>+1 exits the fraction = 1.5", val("1/2>+1") === 1.5);
check("2 × 1/3 > × 3 = 2", Math.abs(val("2×1/3>×3") - 2) < 1e-12);
check("nested 1/(1/2) = 2", val("1/1/2") === 2);
check("√ template: √9>+1 = 4", val("r9>+1") === 4);
check("power template: 2^3>+1 = 9", val("2^3>+1") === 9);
check("up/down switches num/den: 1/2 a 0 → 10/2 = 5", val("1/2a0") === 5);
check("DEL at denominator start unwraps the fraction", val("1/2<<") === 1 && val("12/<") === 12);
check("DEL at denominator start keeps contents in place", serialize(type(newEditor(), "1/<").root) === "1");
check("empty slot is a syntax error", (() => { try { val("1/"); return false; } catch { return true; } })());
check("result 3/4 renders stacked", renderResult("3/4").includes('class="nf"'));
check("result -√2/2 keeps sign outside", renderResult("-√2/2").startsWith("-<span"));
check("result 2π/3 stacks 2π over 3", renderResult("2π/3").includes(">2π</span>"));

console.log(`\nResult: ${passed} passed, ${failed} failed`);
if (failed) process.exit(1);
