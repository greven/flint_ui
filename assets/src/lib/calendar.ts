/** Pure date/calendar model for date pickers. Depends only on `Intl`; no DOM access. */

export type Selection = "single" | "multiple" | "range";

export type DateFormat = "short" | "medium" | "long" | "full";

export type DisabledPattern =
  | { type: "date"; value: string }
  | { type: "range"; start: string; end: string }
  | { type: "weekends" }
  | { type: "weekdays" }
  | { type: "weekday"; day: number }
  | { type: "month_day"; month: number; day: number };

export interface CalendarDay {
  /** `YYYY-MM-DD` */
  iso: string;
  /** 1..31 */
  day: number;
  /** 1..12 */
  month: number;
  year: number;
  /** Not part of the requested month. */
  outside: boolean;
  weekend: boolean;
  disabled: boolean;
  today: boolean;
}

export interface CalendarWeek {
  /** ISO-8601 week number. */
  number: number;
  /** Exactly 7 entries in grid order. */
  days: CalendarDay[];
}

export interface MonthGrid {
  year: number;
  /** 1..12 */
  month: number;
  /** Always 6 weeks for a stable popup. */
  weeks: CalendarWeek[];
}

export type WeekdayFormat = "short" | "narrow" | "two_letter" | "long";

export interface WeekdayLabel {
  /** The label as displayed in the header for the requested format. */
  short: string;
  /** The full weekday name, used for the header's `abbr` and accessible text. */
  long: string;
}

export interface MonthOptions {
  year: number;
  month: number;
  /** 1=Mon..7=Sun; defaults to 1. */
  weekStart?: number;
  /** Defaults to `todayIso()`. */
  today?: string;
  min?: string;
  max?: string;
  disabled?: DisabledPattern[];
}

interface IsoParts {
  year: number;
  month: number;
  day: number;
}

const ISO_PATTERN = /^(\d{4})-(\d{2})-(\d{2})$/;
const DAYS_IN_WEEK = 7;
const GRID_WEEKS = 6;
const MONTHS_IN_YEAR = 12;
const NOON = 12;
const MILLISECONDS_PER_DAY = 86_400_000;
const MIN_YEAR = 1;
const MAX_YEAR = 9999;
const MONTH_DAYS = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];

function pad(value: number, length = 2): string {
  return String(value).padStart(length, "0");
}

function isLeapYear(year: number): boolean {
  return (year % 4 === 0 && year % 100 !== 0) || year % 400 === 0;
}

function isRealYear(year: number): boolean {
  return Number.isInteger(year) && year >= MIN_YEAR && year <= MAX_YEAR;
}

function isRealMonth(month: number): boolean {
  return Number.isInteger(month) && month >= 1 && month <= MONTHS_IN_YEAR;
}

/** Local noon avoids DST gaps and keeps the calendar day stable. */
function localDate(year: number, month: number, day: number): Date {
  const date = new Date(2000, 0, 1, NOON, 0, 0, 0);
  date.setFullYear(year, month - 1, day);
  date.setHours(NOON, 0, 0, 0);
  return date;
}

function parseIsoParts(iso: string): IsoParts | null {
  const match = ISO_PATTERN.exec(iso);
  if (!match) return null;

  const year = Number(match[1]);
  const month = Number(match[2]);
  const day = Number(match[3]);

  if (!isRealYear(year) || !isRealMonth(month)) return null;
  if (day < 1 || day > daysInMonth(year, month)) return null;

  return { year, month, day };
}

function requireDate(iso: string): Date {
  const date = parseIso(iso);
  if (!date) throw new RangeError(`Invalid ISO date: ${iso}`);
  return date;
}

function assertIso(iso: string): void {
  if (!parseIso(iso)) throw new RangeError(`Invalid ISO date: ${iso}`);
}

function assertInteger(value: number, name: string): void {
  if (!Number.isInteger(value)) throw new RangeError(`${name} must be an integer`);
}

function normalizeWeekStart(weekStart: number): number {
  if (!Number.isInteger(weekStart)) return 1;
  return ((((weekStart - 1) % DAYS_IN_WEEK) + DAYS_IN_WEEK) % DAYS_IN_WEEK) + 1;
}

function isoFromParts(parts: IsoParts): string {
  return `${pad(parts.year, 4)}-${pad(parts.month)}-${pad(parts.day)}`;
}

function monthStartIso(year: number, month: number): string {
  return `${pad(year, 4)}-${pad(month)}-01`;
}

function monthEndIso(year: number, month: number): string {
  return `${pad(year, 4)}-${pad(month)}-${pad(daysInMonth(year, month))}`;
}

function resolveLocale(locale: string | undefined): string | undefined {
  if (!locale) return undefined;

  try {
    Intl.getCanonicalLocales(locale);
    return locale;
  } catch {
    return undefined;
  }
}

function createFormatter(
  locale: string | undefined,
  options: Intl.DateTimeFormatOptions,
): Intl.DateTimeFormat {
  const resolved = resolveLocale(locale);

  try {
    return new Intl.DateTimeFormat(resolved, options);
  } catch {
    return new Intl.DateTimeFormat(undefined, options);
  }
}

function formatWith(
  locale: string | undefined,
  options: Intl.DateTimeFormatOptions,
  date: Date,
): string {
  try {
    return createFormatter(locale, options).format(date);
  } catch {
    return "";
  }
}

export function todayIso(): string {
  return toIso(new Date());
}

/** Parses strict `YYYY-MM-DD`; returns `null` for junk or impossible dates. */
export function parseIso(iso: string): Date | null {
  const parts = parseIsoParts(iso);
  if (!parts) return null;

  return localDate(parts.year, parts.month, parts.day);
}

export function toIso(date: Date): string {
  if (Number.isNaN(date.getTime())) return "";

  return `${pad(date.getFullYear(), 4)}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`;
}

export function isValidIso(value: string): boolean {
  return parseIso(value) !== null;
}

export function addDays(iso: string, days: number): string {
  assertInteger(days, "days");

  const date = requireDate(iso);
  date.setDate(date.getDate() + days);

  return toIso(date);
}

/** Adds months, clamping the day to the target month (Jan 31 + 1 -> Feb 28/29). */
export function addMonths(iso: string, months: number): string {
  assertInteger(months, "months");

  const date = requireDate(iso);
  const totalMonths = date.getFullYear() * MONTHS_IN_YEAR + date.getMonth() + months;
  const year = Math.floor(totalMonths / MONTHS_IN_YEAR);
  const month = totalMonths - year * MONTHS_IN_YEAR + 1;
  const day = Math.min(date.getDate(), daysInMonth(year, month));

  return isoFromParts({ year, month, day });
}

/** Adds years, clamping Feb 29 to Feb 28 in non-leap years. */
export function addYears(iso: string, years: number): string {
  assertInteger(years, "years");

  const date = requireDate(iso);
  const year = date.getFullYear() + years;
  const month = date.getMonth() + 1;
  const day = Math.min(date.getDate(), daysInMonth(year, month));

  return isoFromParts({ year, month, day });
}

export function startOfMonth(iso: string): string {
  const date = requireDate(iso);

  return monthStartIso(date.getFullYear(), date.getMonth() + 1);
}

export function daysInMonth(year: number, month: number): number {
  if (!Number.isInteger(year) || !isRealMonth(month)) return 0;

  const days = MONTH_DAYS[month - 1];
  if (days === undefined) return 0;

  return month === 2 && isLeapYear(year) ? 29 : days;
}

export function compareIso(a: string, b: string): number {
  assertIso(a);
  assertIso(b);

  return a < b ? -1 : a > b ? 1 : 0;
}

/** 1=Mon..7=Sun. */
export function weekdayOf(iso: string): number {
  const date = requireDate(iso);
  const weekday = date.getDay();

  return weekday === 0 ? 7 : weekday;
}

/** ISO-8601 week number, Monday-based. */
export function isoWeekNumber(iso: string): number {
  const date = requireDate(iso);
  const thursday = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()));

  thursday.setUTCDate(thursday.getUTCDate() + 4 - (thursday.getUTCDay() || 7));

  const yearStart = new Date(Date.UTC(thursday.getUTCFullYear(), 0, 1));

  return Math.ceil(((thursday.getTime() - yearStart.getTime()) / MILLISECONDS_PER_DAY + 1) / 7);
}

export function weekStartIso(iso: string, weekStart: number): string {
  const weekday = weekdayOf(iso);
  const offset = (weekday - normalizeWeekStart(weekStart) + DAYS_IN_WEEK) % DAYS_IN_WEEK;

  return addDays(iso, -offset);
}

function matchesPattern(
  pattern: DisabledPattern,
  iso: string,
  parts: IsoParts,
  weekday: number,
): boolean {
  switch (pattern.type) {
    case "date":
      return isValidIso(pattern.value) && pattern.value === iso;

    case "range":
      if (!isValidIso(pattern.start) || !isValidIso(pattern.end)) return false;
      return iso >= pattern.start && iso <= pattern.end;

    case "weekends":
      return weekday >= 6;

    case "weekdays":
      return weekday <= 5;

    case "weekday":
      return Number.isInteger(pattern.day) && pattern.day === weekday;

    case "month_day":
      return (
        Number.isInteger(pattern.month) &&
        Number.isInteger(pattern.day) &&
        isRealMonth(pattern.month) &&
        pattern.month === parts.month &&
        pattern.day === parts.day
      );

    default:
      return false;
  }
}

export function isDateDisabled(
  iso: string,
  disabled: DisabledPattern[],
  min?: string,
  max?: string,
): boolean {
  const parts = parseIsoParts(iso);
  if (!parts) return true;

  if (min !== undefined && isValidIso(min) && iso < min) return true;
  if (max !== undefined && isValidIso(max) && iso > max) return true;

  const weekday = weekdayOf(iso);

  return disabled.some((pattern) => matchesPattern(pattern, iso, parts, weekday));
}

function buildDay(
  iso: string,
  year: number,
  month: number,
  today: string,
  disabled: DisabledPattern[],
  min: string | undefined,
  max: string | undefined,
): CalendarDay {
  const parts = parseIsoParts(iso);
  if (!parts) throw new RangeError(`Invalid ISO date: ${iso}`);

  const weekday = weekdayOf(iso);
  const outside = parts.year !== year || parts.month !== month;

  return {
    iso,
    day: parts.day,
    month: parts.month,
    year: parts.year,
    outside,
    weekend: weekday >= 6,
    disabled: isDateDisabled(iso, disabled, min, max),
    today: !outside && iso === today,
  };
}

export function buildMonthGrid(options: MonthOptions): MonthGrid {
  const { year, month } = options;

  if (!isRealYear(year) || !isRealMonth(month)) {
    throw new RangeError(`Invalid month: ${year}-${month}`);
  }

  const weekStart = normalizeWeekStart(options.weekStart ?? 1);
  const today = options.today ?? todayIso();
  const disabled = options.disabled ?? [];
  const gridStart = weekStartIso(monthStartIso(year, month), weekStart);
  const weeks: CalendarWeek[] = [];

  for (let weekIndex = 0; weekIndex < GRID_WEEKS; weekIndex += 1) {
    const days: CalendarDay[] = [];
    const firstIso = addDays(gridStart, weekIndex * DAYS_IN_WEEK);

    for (let dayIndex = 0; dayIndex < DAYS_IN_WEEK; dayIndex += 1) {
      const iso = addDays(firstIso, dayIndex);
      days.push(buildDay(iso, year, month, today, disabled, options.min, options.max));
    }

    weeks.push({ number: isoWeekNumber(firstIso), days });
  }

  return { year, month, weeks };
}

/** A month is out of range only when it lies entirely outside `min`/`max`. */
export function isMonthOutOfRange(
  year: number,
  month: number,
  min?: string,
  max?: string,
): boolean {
  if (!isRealYear(year) || !isRealMonth(month)) return true;

  if (min !== undefined && isValidIso(min) && monthEndIso(year, month) < min) return true;
  if (max !== undefined && isValidIso(max) && monthStartIso(year, month) > max) return true;

  return false;
}

/** A year is out of range only when it lies entirely outside `min`/`max`. */
export function isYearOutOfRange(year: number, min?: string, max?: string): boolean {
  if (!isRealYear(year)) return true;

  if (min !== undefined && isValidIso(min) && `${pad(year, 4)}-12-31` < min) return true;
  if (max !== undefined && isValidIso(max) && `${pad(year, 4)}-01-01` > max) return true;

  return false;
}

export function monthLabel(year: number, month: number, locale?: string): string {
  if (!isRealYear(year) || !isRealMonth(month)) return "";

  return formatWith(locale, { month: "long", year: "numeric" }, localDate(year, month, 1));
}

export function yearLabel(year: number, locale?: string): string {
  if (!isRealYear(year)) return "";

  return formatWith(locale, { year: "numeric" }, localDate(year, 1, 1));
}

/** Seven weekday labels in grid order, starting at `weekStart`. */
export function weekdayLabels(
  locale: string | undefined,
  weekStart = 1,
  format: WeekdayFormat = "two_letter",
): WeekdayLabel[] {
  const start = normalizeWeekStart(weekStart);
  const monday = localDate(2024, 1, 1);
  const labelFormatter = createFormatter(locale, {
    weekday: format === "long" ? "long" : format === "narrow" ? "narrow" : "short",
  });
  const shortFormatter = createFormatter(locale, { weekday: "short" });
  const longFormatter = createFormatter(locale, { weekday: "long" });
  const labels: WeekdayLabel[] = [];

  for (let index = 0; index < DAYS_IN_WEEK; index += 1) {
    const weekdayIndex = (start - 1 + index) % DAYS_IN_WEEK;
    const date = new Date(monday.getTime());
    date.setDate(monday.getDate() + weekdayIndex);
    const label =
      format === "two_letter"
        ? Array.from(shortFormatter.format(date)).slice(0, 2).join("")
        : labelFormatter.format(date);

    labels.push({
      short: label,
      long: longFormatter.format(date),
    });
  }

  return labels;
}

export function formatDate(iso: string, locale: string | undefined, format: DateFormat): string {
  const date = parseIso(iso);
  if (!date) return "";

  return formatWith(locale, { dateStyle: format }, date);
}

export function formatRange(
  startIso: string,
  endIso: string,
  locale: string | undefined,
  format: DateFormat,
  separator = " – ",
): string {
  const start = formatDate(startIso, locale, format);
  const end = formatDate(endIso, locale, format);

  if (!start) return end;
  if (!end) return start;

  return `${start}${separator}${end}`;
}

export function formatIsoParts(iso: string): { year: number; month: number; day: number } | null {
  return parseIsoParts(iso);
}
