import { test } from "node:test";
import assert from "node:assert/strict";
import { calculateLine } from "./gst.ts";

const base = { unitPaise: 12490000, qty: 1, rateBp: 1800, inclusive: false };
test("intra-state exclusive with discount", () =>
  assert.deepEqual(calculateLine({ ...base, discountPaise: 624500 }, "03", "03"),
    { taxable: 11865500, cgst: 1067895, sgst: 1067895, igst: 0, total: 14001290 }));
test("inter-state inclusive", () =>
  assert.deepEqual(calculateLine({ ...base, unitPaise: 11800, inclusive: true }, "03", "07"),
    { taxable: 10000, cgst: 0, sgst: 0, igst: 1800, total: 11800 }));
test("rejects excess discount", () =>
  assert.throws(() => calculateLine({ ...base, discountPaise: 99999999 }, "03", "03")));
