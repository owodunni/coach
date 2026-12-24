import assert from "node:assert/strict";
import { test } from "node:test";
import { uncheckedDefinitions } from "./unchecked.ts";

const spec = `---- MODULE Door ----
VARIABLE open
vars == <<open>>
steps == open
Init == open = FALSE
Open(by) ==
  /\\ open' = TRUE
Close ==
  LET
    shut == FALSE
  IN open' = shut
Next == Open("Close") \\/ Close
Spec == Init /\\ [][Next]_vars /\\ WF_steps(Next) /\\ SF_<<open>>(Close)
TypeOK == open \\in BOOLEAN
====
`;
const config = "SPECIFICATION Spec\nINVARIANT TypeOK\n";

void test("accepts a spec that is checked in full", () => {
  assert.deepEqual(
    uncheckedDefinitions({ "Door.tla": spec, "Door.cfg": config }),
    [],
  );
});

void test("finds a promise that no configuration lists", () => {
  const files = { "Door.tla": spec, "Door.cfg": "SPECIFICATION Spec" };
  assert.deepEqual(uncheckedDefinitions(files), ["Door.tla: TypeOK"]);
  assert.deepEqual(
    uncheckedDefinitions({ ...files, "Door.windy.cfg": config }),
    [],
  );
});

void test("finds a step that is missing from Next", () => {
  const files = {
    "Door.tla": spec.replace(" \\/ Close", ""),
    "Door.cfg": config,
  };
  assert.deepEqual(uncheckedDefinitions(files), ["Door.tla: Close"]);
});

void test("does not count what is only in a comment", () => {
  for (const comment of ["\\* TypeOK", "(* one (* TypeOK *) \n TypeOK *)"]) {
    assert.deepEqual(
      uncheckedDefinitions({
        "Door.tla": spec.replace("Init ==", `${comment}\nInit ==`),
        "Door.cfg": `SPECIFICATION Spec\n${comment}`,
      }),
      ["Door.tla: TypeOK"],
    );
  }
});

void test("keeps specs apart, unless one uses the other", () => {
  const other = "---- MODULE Lock ----\nTypeOK == TRUE\n====";
  assert.deepEqual(
    uncheckedDefinitions({
      "Door.tla": spec,
      "Door.cfg": config,
      "Lock.tla": other,
    }),
    ["Lock.tla: TypeOK"],
  );
  assert.deepEqual(
    uncheckedDefinitions({
      "Door.tla": spec.replace("VARIABLE", "EXTENDS Lock\nVARIABLE"),
      "Door.cfg": config,
      "Lock.tla": other.replace("TypeOK", "Locked"),
    }),
    ["Lock.tla: Locked"],
  );
});
