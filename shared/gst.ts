// Money is in integer paise. Rates are in basis points (18% = 1800) and come from configuration.
export type Line = { unitPaise: number; qty: number; discountPaise?: number; rateBp: number; inclusive: boolean };

const int = (n: number) => Number.isSafeInteger(n) && n >= 0;
const divRound = (a: number, b: number) => Math.floor((2 * a + b) / (2 * b));

// The caller decides the place of supply under GST rules; it is not always the store's state.
export function calculateLine(l: Line, supplierState: string, placeOfSupply: string) {
  const discount = l.discountPaise ?? 0;
  if (![l.unitPaise, l.qty, discount, l.rateBp].every(int) || discount > l.unitPaise * l.qty)
    throw new RangeError("invalid line");
  const amount = l.unitPaise * l.qty - discount;
  const taxable = l.inclusive ? divRound(amount * 10000, 10000 + l.rateBp) : amount;
  const tax = l.inclusive ? amount - taxable : divRound(amount * l.rateBp, 10000);
  const intra = supplierState === placeOfSupply;
  const cgst = intra ? divRound(tax, 2) : 0;
  return { taxable, cgst, sgst: intra ? tax - cgst : 0, igst: intra ? 0 : tax, total: taxable + tax };
}
