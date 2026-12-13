import { describe, expect, it } from "vitest";
import {
  applyMask,
  deleteDigitAfter,
  deleteDigitBefore,
  formatMasked,
  inputPlaceholder,
  isValidInputFormat,
} from "./date-mask";

describe("date mask", () => {
  it("formats a date with the requested token order", () => {
    expect(formatMasked("2026-12-06", "dd/mm/yyyy")).toBe("06/12/2026");
    expect(formatMasked("2026-12-06", "mm-dd-yy")).toBe("12-06-26");
    expect(formatMasked("2026-12-06", "yyyy.mm.dd")).toBe("2026.12.06");
  });

  it("inserts separators while typing", () => {
    expect(applyMask("0", "dd/mm/yyyy").value).toBe("0");
    expect(applyMask("06", "dd/mm/yyyy").value).toBe("06/");
    expect(applyMask("061", "dd/mm/yyyy").value).toBe("06/1");
    expect(applyMask("0612", "dd/mm/yyyy").value).toBe("06/12/");
    expect(applyMask("06122026", "dd/mm/yyyy").value).toBe("06/12/2026");
  });

  it("reports a complete ISO date and rejects impossible dates", () => {
    const complete = applyMask("06/12/2026", "dd/mm/yyyy");
    expect(complete.complete).toBe(true);
    expect(complete.iso).toBe("2026-12-06");

    const invalid = applyMask("31/02/2026", "dd/mm/yyyy");
    expect(invalid.complete).toBe(true);
    expect(invalid.iso).toBeNull();
  });

  it("keeps the caret after the filled date and its separator", () => {
    expect(applyMask("06", "dd/mm/yyyy").caret).toBe(3);
    expect(applyMask("061", "dd/mm/yyyy").caret).toBe(4);
    expect(applyMask("06/12/2026", "dd/mm/yyyy").caret).toBe(10);
  });

  it("deletes digits around separators", () => {
    expect(deleteDigitBefore("06/", 3)).toEqual({ value: "0/", caret: 1 });
    expect(deleteDigitBefore("06/12/2026", 10)).toEqual({
      value: "06/12/202",
      caret: 9,
    });
    expect(deleteDigitAfter("06/12/2026", 2)).toEqual({
      value: "06/12/2026".replace("1", ""),
      caret: 2,
    });
  });

  it("validates and describes the format", () => {
    expect(isValidInputFormat("dd/mm/yyyy")).toBe(true);
    expect(isValidInputFormat("yyyy-mm-dd")).toBe(true);
    expect(isValidInputFormat("dd/mm")).toBe(false);
    expect(inputPlaceholder("dd/mm/yyyy")).toBe("dd/mm/yyyy");
  });
});
