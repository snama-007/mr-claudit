/**
 * Mr. Claudit smoke-test fixture — intentionally terrible JavaScript.
 *
 * Each issue below is tagged with the agent that should catch it and the
 * biome/knip rule that should fire. The smoke-test.sh script asserts every
 * tagged rule is actually reported by the toolchain.
 *
 * DO NOT "FIX" THIS FILE — the ugliness is the point.
 */

// Mr. Clean / biome lint/correctness/noUnusedImports
import { readFileSync } from "fs";
import { join } from "path";

// Mr. Shield / biome lint/suspicious/noGlobalEval
function runUserCode(userInput) {
  return eval(userInput);
}

// Mr. Clean / biome lint/correctness/noUnusedVariables
function unusedLocalExample() {
  const unusedVariable = 42;
  const alsoUnused = "never referenced";
  return null;
}

// Mr. Muscle / biome lint/style/useConst — let used where const suffices
function reassignmentNeverHappens() {
  let shouldBeConst = 100;
  return shouldBeConst + 1;
}

// Mr. Shield / biome lint/suspicious/noDebugger
function withDebugger() {
  debugger;
  return 1;
}

// Mr. Shield / biome lint/suspicious/noDoubleEquals
function looseEquality(a, b) {
  return a == b;
}

// Mr. Clean / knip — exported but never imported anywhere
export function deadExport() {
  return "I am never imported by any other file";
}

// Mr. Shield / biome lint/security/noDangerouslySetInnerHtml-ish
function unsafeInnerHTML(el, raw) {
  el.innerHTML = raw;
}

// Mr. Muscle — tight loop doing string concat (perf smell)
function slowConcat(items) {
  let result = "";
  for (let i = 0; i < items.length; i++) {
    result = result + items[i];
  }
  return result;
}
