/** Masked date input helpers. Depends only on the calendar model; no DOM access. */

import { formatIsoParts } from "./calendar";

type TokenKind = "day" | "month" | "year";

interface MaskGroup {
  kind: TokenKind;
  length: number;
  prefix: string;
}

export interface MaskResult {
  value: string;
  iso: string | null;
  complete: boolean;
  caret: number;
}

const TWO_DIGIT_YEAR_BASE = 2000;

function pad(value: number, length = 2): string {
  return String(value).padStart(length, "0");
}

function tokenize(format: string): MaskGroup[] | null {
  const groups: MaskGroup[] = [];
  let prefix = "";
  let index = 0;

  while (index < format.length) {
    const rest = format.slice(index);
    let kind: TokenKind | null = null;
    let length = 0;

    if (rest.startsWith("yyyy")) {
      kind = "year";
      length = 4;
    } else if (rest.startsWith("yy")) {
      kind = "year";
      length = 2;
    } else if (rest.startsWith("mm")) {
      kind = "month";
      length = 2;
    } else if (rest.startsWith("dd")) {
      kind = "day";
      length = 2;
    }

    if (!kind) {
      prefix += format[index];
      index += 1;
      continue;
    }

    groups.push({ kind, length, prefix });
    prefix = "";
    index += length;
  }

  if (prefix) {
    const last = groups.at(-1);
    if (!last) return null;

    // A trailing separator is unnecessary: the mask ends after the year.
    if (prefix.trim()) return null;
  }

  const kinds = new Set(groups.map((group) => group.kind));

  if (groups.length !== 3 || !kinds.has("day") || !kinds.has("month") || !kinds.has("year")) {
    return null;
  }

  return groups;
}

function digitsOf(value: string): string {
  return value.replace(/\D/g, "");
}

function maxDigits(groups: MaskGroup[]): number {
  return groups.reduce((total, group) => total + group.length, 0);
}

function caretFor(value: string, digitCount: number): number {
  if (digitCount <= 0) return 0;

  let seen = 0;

  for (let index = 0; index < value.length; index++) {
    if (!/\d/.test(value[index]!)) continue;

    seen += 1;

    if (seen === digitCount) {
      let caret = index + 1;

      while (caret < value.length && !/\d/.test(value[caret]!)) caret += 1;

      return caret;
    }
  }

  return value.length;
}

function parseDigits(digits: string, groups: MaskGroup[]): string | null {
  let offset = 0;
  let year = 0;
  let month = 0;
  let day = 0;

  for (const group of groups) {
    const part = digits.slice(offset, offset + group.length);

    if (part.length !== group.length) return null;

    offset += group.length;

    if (group.kind === "year") {
      year = Number(part) + (group.length === 2 ? TWO_DIGIT_YEAR_BASE : 0);
    } else if (group.kind === "month") {
      month = Number(part);
    } else {
      day = Number(part);
    }
  }

  if (!Number.isInteger(year) || year < 1 || year > 9999) return null;
  if (!Number.isInteger(month) || month < 1 || month > 12) return null;

  const candidate = new Date(Date.UTC(year, month - 1, day));

  if (
    candidate.getUTCFullYear() !== year ||
    candidate.getUTCMonth() + 1 !== month ||
    candidate.getUTCDate() !== day
  ) {
    return null;
  }

  return `${pad(year, 4)}-${pad(month)}-${pad(day)}`;
}

export function isValidInputFormat(format: string): boolean {
  return tokenize(format) !== null;
}

export function inputPlaceholder(format: string): string {
  return tokenize(format) ? format : "yyyy-mm-dd";
}

export function formatMasked(iso: string, format: string): string {
  const groups = tokenize(format);
  const parts = formatIsoParts(iso);

  if (!groups || !parts) return "";

  return groups
    .map((group) => {
      const prefix = group.prefix;

      if (group.kind === "year") {
        const year = group.length === 2 ? parts.year % 100 : parts.year;
        return prefix + pad(year, group.length);
      }

      return prefix + pad(group.kind === "month" ? parts.month : parts.day, group.length);
    })
    .join("");
}

export function applyMask(raw: string, format: string, rawCaret?: number): MaskResult {
  const groups = tokenize(format);

  if (!groups) {
    return { value: raw, iso: null, complete: false, caret: rawCaret ?? raw.length };
  }

  const digits = digitsOf(raw).slice(0, maxDigits(groups));
  const digitsBefore =
    rawCaret === undefined ? digits.length : digitsOf(raw.slice(0, rawCaret)).length;
  let value = "";
  let offset = 0;

  for (let index = 0; index < groups.length; index++) {
    const group = groups[index]!;

    if (index > 0) value += group.prefix;

    const part = digits.slice(offset, offset + group.length);
    value += part;
    offset += part.length;

    if (part.length < group.length) break;

    if (offset >= digits.length && index < groups.length - 1) {
      value += groups[index + 1]!.prefix;
      break;
    }
  }

  const complete = offset >= digits.length && digits.length === maxDigits(groups);
  const iso = complete ? parseDigits(digits, groups) : null;

  return {
    value,
    iso,
    complete,
    caret: caretFor(value, Math.min(digitsBefore, digits.length)),
  };
}

/** Removes the nearest digit before `caret`, skipping separators. */
export function deleteDigitBefore(value: string, caret: number): { value: string; caret: number } {
  let index = caret - 1;

  while (index >= 0 && !/\d/.test(value[index]!)) index -= 1;

  if (index < 0) return { value, caret };

  return {
    value: value.slice(0, index) + value.slice(index + 1),
    caret: index,
  };
}

/** Removes the nearest digit at or after `caret`, skipping separators. */
export function deleteDigitAfter(value: string, caret: number): { value: string; caret: number } {
  let index = caret;

  while (index < value.length && !/\d/.test(value[index]!)) index += 1;

  if (index >= value.length) return { value, caret };

  return {
    value: value.slice(0, index) + value.slice(index + 1),
    caret,
  };
}
