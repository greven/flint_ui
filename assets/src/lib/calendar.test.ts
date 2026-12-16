import { describe, expect, it } from "vitest";
import {
  addDays,
  addMonths,
  addYears,
  buildMonthGrid,
  compareIso,
  daysInMonth,
  formatDate,
  formatIsoParts,
  formatRange,
  isDateDisabled,
  isMonthOutOfRange,
  isYearOutOfRange,
  isValidIso,
  isoWeekNumber,
  monthLabel,
  parseIso,
  startOfMonth,
  toIso,
  todayIso,
  weekStartIso,
  weekdayLabels,
  weekdayOf,
  yearLabel,
  type CalendarDay,
  type DisabledPattern,
  type MonthGrid,
} from "./calendar";

function day(grid: MonthGrid, iso: string): CalendarDay {
  const found = grid.weeks.flatMap((week) => week.days).find((entry) => entry.iso === iso);

  if (!found) throw new Error(`Missing day ${iso} in grid`);

  return found;
}

function gridDays(grid: MonthGrid): CalendarDay[] {
  return grid.weeks.flatMap((week) => week.days);
}

describe("ISO dates", () => {
  it("round-trips a valid date at local noon", () => {
    const date = parseIso("2026-12-07");

    expect(date).not.toBeNull();
    expect(date?.getHours()).toBe(12);
    expect(toIso(date as Date)).toBe("2026-12-07");
    expect(formatIsoParts("2026-12-07")).toEqual({ year: 2026, month: 12, day: 7 });
  });

  it("rejects malformed and impossible dates", () => {
    const invalid = [
      "2026-02-30",
      "2026-1-1",
      "2026-13-01",
      "2026-00-10",
      "2026-01-00",
      "2023-02-29",
      "07/12/2026",
      "junk",
      "",
    ];

    for (const iso of invalid) {
      expect(parseIso(iso), iso).toBeNull();
      expect(isValidIso(iso), iso).toBe(false);
      expect(formatIsoParts(iso), iso).toBeNull();
    }
  });

  it("accepts a leap day", () => {
    expect(parseIso("2024-02-29")).not.toBeNull();
    expect(isValidIso("2024-02-29")).toBe(true);
  });

  it("reports today as a valid ISO date", () => {
    const today = todayIso();

    expect(today).toMatch(/^\d{4}-\d{2}-\d{2}$/);
    expect(isValidIso(today)).toBe(true);
  });

  it("compares valid ISO dates lexicographically", () => {
    expect(compareIso("2026-01-01", "2026-01-02")).toBe(-1);
    expect(compareIso("2026-01-02", "2026-01-02")).toBe(0);
    expect(compareIso("2026-02-01", "2026-01-31")).toBe(1);
    expect(() => compareIso("2026-02-30", "2026-01-01")).toThrow(RangeError);
  });
});

describe("daysInMonth", () => {
  it("handles leap years and month lengths", () => {
    expect(daysInMonth(2024, 2)).toBe(29);
    expect(daysInMonth(2023, 2)).toBe(28);
    expect(daysInMonth(1900, 2)).toBe(28);
    expect(daysInMonth(2000, 2)).toBe(29);
    expect(daysInMonth(2026, 4)).toBe(30);
    expect(daysInMonth(2026, 12)).toBe(31);
  });
});

describe("date arithmetic", () => {
  it("adds days across month and year boundaries", () => {
    expect(addDays("2026-12-31", 1)).toBe("2027-01-01");
    expect(addDays("2024-02-28", 1)).toBe("2024-02-29");
    expect(addDays("2026-01-01", -1)).toBe("2025-12-31");
    expect(addDays("2026-03-01", -1)).toBe("2026-02-28");
  });

  it("clamps the day when adding months", () => {
    expect(addMonths("2026-01-31", 1)).toBe("2026-02-28");
    expect(addMonths("2024-01-31", 1)).toBe("2024-02-29");
    expect(addMonths("2026-08-31", 1)).toBe("2026-09-30");
    expect(addMonths("2026-12-15", 1)).toBe("2027-01-15");
    expect(addMonths("2026-01-15", -1)).toBe("2025-12-15");
    expect(addMonths("2026-03-31", -1)).toBe("2026-02-28");
    expect(addMonths("2024-03-31", -1)).toBe("2024-02-29");
  });

  it("clamps Feb 29 when adding years", () => {
    expect(addYears("2024-02-29", 1)).toBe("2025-02-28");
    expect(addYears("2024-02-29", 4)).toBe("2028-02-29");
    expect(addYears("2024-02-29", -1)).toBe("2023-02-28");
    expect(addYears("2026-12-07", 2)).toBe("2028-12-07");
  });

  it("finds the start of the month", () => {
    expect(startOfMonth("2026-12-07")).toBe("2026-12-01");
    expect(startOfMonth("2024-02-29")).toBe("2024-02-01");
  });
});

describe("weekdays and weeks", () => {
  it("numbers weekdays Monday through Sunday", () => {
    expect(weekdayOf("2026-12-07")).toBe(1);
    expect(weekdayOf("2026-12-06")).toBe(7);
    expect(weekdayOf("2026-12-05")).toBe(6);
  });

  it("finds the week start for either convention", () => {
    expect(weekStartIso("2026-12-07", 1)).toBe("2026-12-07");
    expect(weekStartIso("2026-12-07", 7)).toBe("2026-12-06");
    expect(weekStartIso("2026-12-06", 1)).toBe("2026-11-30");
  });

  it("computes ISO-8601 week numbers", () => {
    expect(isoWeekNumber("2026-01-01")).toBe(1);
    expect(isoWeekNumber("2026-12-31")).toBe(53);
    expect(isoWeekNumber("2020-12-31")).toBe(53);
    expect(isoWeekNumber("2021-01-01")).toBe(53);
    expect(isoWeekNumber("2024-01-01")).toBe(1);
    expect(isoWeekNumber("2023-01-01")).toBe(52);
    expect(isoWeekNumber("2025-12-29")).toBe(1);
  });
});

describe("buildMonthGrid", () => {
  it("builds six weeks starting on Monday", () => {
    const grid = buildMonthGrid({ year: 2026, month: 1, today: "2026-01-15" });
    const days = gridDays(grid);

    expect(grid.year).toBe(2026);
    expect(grid.month).toBe(1);
    expect(grid.weeks).toHaveLength(6);
    expect(grid.weeks.map((week) => week.days.length)).toEqual([7, 7, 7, 7, 7, 7]);
    expect(days).toHaveLength(42);
    expect(days[0]?.iso).toBe("2025-12-29");
    expect(days[41]?.iso).toBe("2026-02-08");
    expect(weekdayOf(days[0]?.iso as string)).toBe(1);
    expect(grid.weeks.map((week) => week.number)).toEqual([1, 2, 3, 4, 5, 6]);
  });

  it("builds six weeks starting on Sunday when weekStart is 7", () => {
    const grid = buildMonthGrid({ year: 2026, month: 1, weekStart: 7, today: "2026-01-15" });
    const days = gridDays(grid);

    expect(days).toHaveLength(42);
    expect(days[0]?.iso).toBe("2025-12-28");
    expect(days[41]?.iso).toBe("2026-02-07");
    expect(weekdayOf(days[0]?.iso as string)).toBe(7);
  });

  it("keeps six weeks for a month that fits in four", () => {
    const grid = buildMonthGrid({ year: 2021, month: 2, today: "2021-02-10" });

    expect(grid.weeks).toHaveLength(6);
    expect(gridDays(grid)).toHaveLength(42);
    expect(grid.weeks[0]?.days[0]?.iso).toBe("2021-02-01");
  });

  it("marks outside days", () => {
    const grid = buildMonthGrid({ year: 2026, month: 1, today: "2026-01-15" });

    expect(day(grid, "2025-12-29")).toMatchObject({ outside: true, month: 12, year: 2025 });
    expect(day(grid, "2026-01-01")).toMatchObject({ outside: false, month: 1, year: 2026 });
    expect(day(grid, "2026-02-08")).toMatchObject({ outside: true, month: 2, year: 2026 });
  });

  it("marks only the real today, never outside days", () => {
    const inside = buildMonthGrid({ year: 2026, month: 1, today: "2026-01-15" });
    const outside = buildMonthGrid({ year: 2026, month: 1, today: "2026-02-08" });

    expect(day(inside, "2026-01-15").today).toBe(true);
    expect(gridDays(inside).filter((entry) => entry.today)).toHaveLength(1);
    expect(day(outside, "2026-02-08").outside).toBe(true);
    expect(day(outside, "2026-02-08").today).toBe(false);
    expect(gridDays(outside).some((entry) => entry.today)).toBe(false);
  });

  it("marks weekends", () => {
    const grid = buildMonthGrid({ year: 2026, month: 1, today: "2026-01-15" });

    expect(day(grid, "2026-01-03")).toMatchObject({ weekend: true });
    expect(day(grid, "2026-01-04")).toMatchObject({ weekend: true });
    expect(day(grid, "2026-01-05")).toMatchObject({ weekend: false });
    expect(gridDays(grid).filter((entry) => entry.weekend)).toHaveLength(12);
  });

  it("applies inclusive min and max bounds", () => {
    const grid = buildMonthGrid({
      year: 2026,
      month: 1,
      today: "2026-01-15",
      min: "2026-01-10",
      max: "2026-01-20",
    });

    expect(day(grid, "2026-01-09").disabled).toBe(true);
    expect(day(grid, "2026-01-10").disabled).toBe(false);
    expect(day(grid, "2026-01-20").disabled).toBe(false);
    expect(day(grid, "2026-01-21").disabled).toBe(true);
  });

  it("applies each disabled pattern", () => {
    const patterns: DisabledPattern[] = [
      { type: "date", value: "2026-01-05" },
      { type: "range", start: "2026-01-10", end: "2026-01-12" },
      { type: "weekends" },
      { type: "weekday", day: 3 },
      { type: "month_day", month: 1, day: 1 },
    ];
    const grid = buildMonthGrid({
      year: 2026,
      month: 1,
      today: "2026-01-15",
      disabled: patterns,
    });

    expect(day(grid, "2026-01-05").disabled).toBe(true);
    expect(day(grid, "2026-01-10").disabled).toBe(true);
    expect(day(grid, "2026-01-11").disabled).toBe(true);
    expect(day(grid, "2026-01-12").disabled).toBe(true);
    expect(day(grid, "2026-01-03").disabled).toBe(true);
    expect(day(grid, "2026-01-04").disabled).toBe(true);
    expect(day(grid, "2026-01-01").disabled).toBe(true);
    expect(day(grid, "2026-01-07").disabled).toBe(true);
    expect(day(grid, "2026-01-06").disabled).toBe(false);
    expect(day(grid, "2026-01-09").disabled).toBe(false);
  });

  it("applies the weekdays pattern", () => {
    const grid = buildMonthGrid({
      year: 2026,
      month: 1,
      today: "2026-01-15",
      disabled: [{ type: "weekdays" }],
    });

    expect(day(grid, "2026-01-05").disabled).toBe(true);
    expect(day(grid, "2026-01-03").disabled).toBe(false);
    expect(day(grid, "2026-01-04").disabled).toBe(false);
  });

  it("treats invalid pattern values as non-matching", () => {
    const patterns: DisabledPattern[] = [
      { type: "date", value: "2026-02-30" },
      { type: "range", start: "junk", end: "2026-01-31" },
      { type: "weekday", day: 9 },
      { type: "month_day", month: 13, day: 1 },
      { type: "month_day", month: 1, day: 32 },
    ];
    const grid = buildMonthGrid({
      year: 2026,
      month: 1,
      today: "2026-01-15",
      disabled: patterns,
    });

    expect(() => grid).not.toThrow();
    expect(day(grid, "2026-01-05").disabled).toBe(false);
    expect(day(grid, "2026-01-31").disabled).toBe(false);
  });

  it("combines patterns with bounds", () => {
    const grid = buildMonthGrid({
      year: 2026,
      month: 1,
      today: "2026-01-15",
      min: "2026-01-05",
      max: "2026-01-25",
      disabled: [{ type: "weekends" }],
    });

    expect(day(grid, "2026-01-04").disabled).toBe(true);
    expect(day(grid, "2026-01-10").disabled).toBe(true);
    expect(day(grid, "2026-01-12").disabled).toBe(false);
    expect(day(grid, "2026-01-26").disabled).toBe(true);
  });
});

describe("isDateDisabled", () => {
  it("treats min and max as inclusive", () => {
    expect(isDateDisabled("2026-01-09", [], "2026-01-10", "2026-01-20")).toBe(true);
    expect(isDateDisabled("2026-01-10", [], "2026-01-10", "2026-01-20")).toBe(false);
    expect(isDateDisabled("2026-01-20", [], "2026-01-10", "2026-01-20")).toBe(false);
    expect(isDateDisabled("2026-01-21", [], "2026-01-10", "2026-01-20")).toBe(true);
  });

  it("treats an invalid date as disabled and ignores invalid bounds", () => {
    expect(isDateDisabled("2026-02-30", [])).toBe(true);
    expect(isDateDisabled("2026-01-10", [], "nope", "also-nope")).toBe(false);
  });

  it("matches a date range inclusively", () => {
    const disabled: DisabledPattern[] = [{ type: "range", start: "2026-01-10", end: "2026-01-20" }];

    expect(isDateDisabled("2026-01-09", disabled)).toBe(false);
    expect(isDateDisabled("2026-01-10", disabled)).toBe(true);
    expect(isDateDisabled("2026-01-20", disabled)).toBe(true);
    expect(isDateDisabled("2026-01-21", disabled)).toBe(false);
  });
});

describe("range helpers", () => {
  it("detects months entirely outside min and max", () => {
    expect(isMonthOutOfRange(2026, 2, "2026-03-15", "2026-09-10")).toBe(true);
    expect(isMonthOutOfRange(2026, 3, "2026-03-15", "2026-09-10")).toBe(false);
    expect(isMonthOutOfRange(2026, 9, "2026-03-15", "2026-09-10")).toBe(false);
    expect(isMonthOutOfRange(2026, 10, "2026-03-15", "2026-09-10")).toBe(true);
    expect(isMonthOutOfRange(2026, 6)).toBe(false);
  });

  it("detects years entirely outside min and max", () => {
    expect(isYearOutOfRange(2019, "2020-06-01", "2025-06-01")).toBe(true);
    expect(isYearOutOfRange(2020, "2020-06-01", "2025-06-01")).toBe(false);
    expect(isYearOutOfRange(2024, "2020-06-01", "2025-06-01")).toBe(false);
    expect(isYearOutOfRange(2025, "2020-06-01", "2025-06-01")).toBe(false);
    expect(isYearOutOfRange(2026, "2020-06-01", "2025-06-01")).toBe(true);
    expect(isYearOutOfRange(2026)).toBe(false);
  });
});

describe("labels", () => {
  it("formats month and year labels", () => {
    expect(monthLabel(2026, 12, "en-US")).toBe("December 2026");
    expect(monthLabel(2026, 1, "en-US")).toBe("January 2026");
    expect(yearLabel(2026, "en-US")).toBe("2026");
  });

  it("orders weekday labels from the requested week start", () => {
    const sundayFirst = weekdayLabels("en-US", 7, "short");

    expect(sundayFirst).toHaveLength(7);
    expect(sundayFirst.map((label) => label.short)).toEqual([
      "Sun",
      "Mon",
      "Tue",
      "Wed",
      "Thu",
      "Fri",
      "Sat",
    ]);
    expect(sundayFirst.map((label) => label.long)).toEqual([
      "Sunday",
      "Monday",
      "Tuesday",
      "Wednesday",
      "Thursday",
      "Friday",
      "Saturday",
    ]);

    const mondayFirst = weekdayLabels("en-US", 1, "short");

    expect(mondayFirst[0]?.short).toBe("Mon");
    expect(mondayFirst[6]?.short).toBe("Sun");
  });

  it("formats weekday labels as narrow, two-letter, short, or long", () => {
    expect(weekdayLabels("en-US", 7).map((label) => label.short)).toEqual([
      "Su",
      "Mo",
      "Tu",
      "We",
      "Th",
      "Fr",
      "Sa",
    ]);
    expect(weekdayLabels("en-US", 7, "short").map((label) => label.short)).toEqual([
      "Sun",
      "Mon",
      "Tue",
      "Wed",
      "Thu",
      "Fri",
      "Sat",
    ]);
    expect(weekdayLabels("en-US", 7, "narrow").map((label) => label.short)).toEqual([
      "S",
      "M",
      "T",
      "W",
      "T",
      "F",
      "S",
    ]);
    expect(weekdayLabels("en-US", 7, "two_letter").map((label) => label.short)).toEqual([
      "Su",
      "Mo",
      "Tu",
      "We",
      "Th",
      "Fr",
      "Sa",
    ]);
    expect(weekdayLabels("en-US", 7, "long")[0]).toEqual({
      short: "Sunday",
      long: "Sunday",
    });
  });

  it("falls back without throwing for invalid locales", () => {
    expect(() => monthLabel(2026, 12, "not a locale!")).not.toThrow();
    expect(monthLabel(2026, 12, "not a locale!")).not.toBe("");
    expect(() => weekdayLabels("not a locale!", 1)).not.toThrow();
    expect(() => yearLabel(2026, "not a locale!")).not.toThrow();
  });
});

describe("formatting", () => {
  it("formats dates for each style", () => {
    expect(formatDate("2026-12-07", "en-US", "short")).toBe("12/7/26");
    expect(formatDate("2026-12-07", "en-US", "medium")).toBe("Dec 7, 2026");
    expect(formatDate("2026-12-07", "en-US", "long")).toBe("December 7, 2026");
    expect(formatDate("2026-12-07", "en-US", "full")).toBe("Monday, December 7, 2026");
  });

  it("formats a range with the default and a custom separator", () => {
    expect(formatRange("2026-01-01", "2026-01-31", "en-US", "medium")).toBe(
      "Jan 1, 2026 – Jan 31, 2026",
    );
    expect(formatRange("2026-01-01", "2026-01-31", "en-US", "medium", " to ")).toBe(
      "Jan 1, 2026 to Jan 31, 2026",
    );
  });

  it("returns an empty string for an invalid date", () => {
    expect(formatDate("2026-02-30", "en-US", "short")).toBe("");
  });
});
