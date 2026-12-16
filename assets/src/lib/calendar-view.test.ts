import { afterEach, describe, expect, it, vi } from "vitest";
import { CalendarView, type CalendarViewConfig } from "./calendar-view";

const mounted: CalendarView[] = [];

function setup(overrides: Partial<CalendarViewConfig> = {}, templates = "") {
  document.body.innerHTML = `
    <div id="calendar" data-element="calendar" data-part="root">
      <div data-part="view"></div>
      ${templates}
    </div>
  `;

  const el = document.getElementById("calendar") as HTMLElement;
  const onSelect = vi.fn();
  const view = new CalendarView(el, {
    selection: "single",
    values: [],
    month: "2026-12-01",
    locale: "en-US",
    today: "2026-12-07",
    onSelect,
    ...overrides,
  });

  mounted.push(view);

  return { el, view, onSelect };
}

function click(target: Element): void {
  target.dispatchEvent(new MouseEvent("click", { bubbles: true, cancelable: true }));
}

function key(target: Element, value: string, init: KeyboardEventInit = {}): void {
  target.dispatchEvent(
    new KeyboardEvent("keydown", { key: value, bubbles: true, cancelable: true, ...init }),
  );
}

function day(el: HTMLElement, iso: string): HTMLButtonElement {
  return el.querySelector<HTMLButtonElement>(`[data-part="day"][data-date="${iso}"]`)!;
}

afterEach(() => {
  mounted.splice(0).forEach((view) => view.destroy());
  document.body.innerHTML = "";
});

describe("calendar view", () => {
  it("renders a six-week grid with weekday headers and today", () => {
    const { el } = setup();

    expect(el.querySelectorAll('[data-part="week"]')).toHaveLength(6);
    expect(el.querySelectorAll('[data-part="day"]')).toHaveLength(42);
    expect(el.querySelectorAll('[data-part="weekday"]')).toHaveLength(7);
    expect(day(el, "2026-12-07").hasAttribute("data-today")).toBe(true);
    expect(day(el, "2026-12-01").hasAttribute("data-outside")).toBe(false);
    expect(day(el, "2026-11-30").hasAttribute("data-outside")).toBe(true);
  });

  it("selects a day and reports it", () => {
    const { el, onSelect } = setup();

    click(day(el, "2026-12-15"));

    expect(onSelect).toHaveBeenCalledWith(["2026-12-15"]);
    expect(day(el, "2026-12-15").hasAttribute("data-selected")).toBe(true);
  });

  it("moves between months and years through the header", () => {
    const { el } = setup();

    click(el.querySelector('[data-part="next"]')!);

    expect(el.querySelector('[data-part="level"]')!.textContent).toBe("January 2027");
    expect(day(el, "2027-01-15")).not.toBeNull();

    click(el.querySelector('[data-part="level"]')!);

    expect(el.querySelectorAll('[data-part="month"]')).toHaveLength(12);

    click(el.querySelector('[data-part="month"][data-month="3"]')!);

    expect(el.querySelector('[data-part="level"]')!.textContent).toBe("March 2027");
    expect(day(el, "2027-03-15")).not.toBeNull();

    click(el.querySelector('[data-part="level"]')!);
    click(el.querySelector('[data-part="level"]')!);

    expect(el.querySelectorAll('[data-part="year"]')).toHaveLength(12);
  });

  it("tracks a range with a preview and reports the completed pair", () => {
    const { el, onSelect } = setup({ selection: "range" });

    click(day(el, "2026-12-03"));

    expect(onSelect).toHaveBeenLastCalledWith(["2026-12-03"]);

    day(el, "2026-12-06").dispatchEvent(new PointerEvent("pointerover", { bubbles: true }));

    expect(day(el, "2026-12-04").hasAttribute("data-preview")).toBe(true);
    expect(day(el, "2026-12-05").hasAttribute("data-preview")).toBe(true);
    expect(day(el, "2026-12-04").closest("[data-part=week]")?.hasAttribute("data-range")).toBe(
      true,
    );

    click(day(el, "2026-12-06"));

    expect(onSelect).toHaveBeenLastCalledWith(["2026-12-03", "2026-12-06"]);
    expect(day(el, "2026-12-04").hasAttribute("data-in-range")).toBe(true);
    expect(day(el, "2026-12-03").hasAttribute("data-range-start")).toBe(true);
    expect(day(el, "2026-12-06").hasAttribute("data-range-end")).toBe(true);

    const row = day(el, "2026-12-04").closest<HTMLElement>("[data-part=week]")!;
    expect(row.style.getPropertyValue("--_fl-calendar-range-start")).toBeTruthy();
    expect(row.style.getPropertyValue("--_fl-calendar-range-end")).toBeTruthy();
  });

  it("marks today in the month and year views", () => {
    const { el } = setup({ today: "2026-12-07" });

    click(el.querySelector('[data-part="level"]')!);

    expect(
      el.querySelector('[data-part="month"][data-month="12"]')?.hasAttribute("data-today"),
    ).toBe(true);
    expect(
      el.querySelector('[data-part="month"][data-month="11"]')?.hasAttribute("data-today"),
    ).toBe(false);

    click(el.querySelector('[data-part="level"]')!);

    expect(
      el.querySelector('[data-part="year"][data-year="2026"]')?.hasAttribute("data-today"),
    ).toBe(true);
  });

  it("toggles multiple values", () => {
    const { el, onSelect } = setup({ selection: "multiple" });

    click(day(el, "2026-12-03"));
    click(day(el, "2026-12-06"));

    expect(onSelect).toHaveBeenLastCalledWith(["2026-12-03", "2026-12-06"]);

    click(day(el, "2026-12-03"));

    expect(onSelect).toHaveBeenLastCalledWith(["2026-12-06"]);
  });

  it("moves focus with the keyboard and skips disabled days", () => {
    const { el, onSelect } = setup({
      disabled: [{ type: "date", value: "2026-12-08" }],
    });

    const view = mounted[0]!;
    view.focus();

    expect(document.activeElement).toBe(day(el, "2026-12-07"));

    key(document.activeElement!, "ArrowRight");

    expect(document.activeElement).toBe(day(el, "2026-12-09"));

    key(document.activeElement!, "Enter");

    expect(onSelect).toHaveBeenLastCalledWith(["2026-12-09"]);
  });

  it("crosses a month boundary with the arrow keys", () => {
    const { el } = setup();

    const last = day(el, "2026-12-31");
    last.focus();
    key(last, "ArrowRight");

    expect(document.activeElement).toBe(day(el, "2027-01-01"));
    expect(el.querySelector('[data-part="level"]')!.textContent).toBe("January 2027");
  });

  it("disables the header move when the next month is out of range", () => {
    const { el } = setup({ max: "2026-12-31" });

    expect(el.querySelector<HTMLButtonElement>('[data-part="next"]')!.disabled).toBe(true);
  });

  it("hides outside days when asked", () => {
    const { el } = setup({ hideOutsideDays: true });

    expect(el.querySelectorAll('[data-part="day"]').length).toBeLessThan(42);
  });

  it("follows the requested week start with the default two-letter labels", () => {
    const { el } = setup({ weekStart: 7 });

    expect(el.querySelector('[data-part="weekday"]')!.textContent).toBe("Su");
  });

  it("abbreviates weekday headers with the requested format", () => {
    const narrow = setup({ weekStart: 7, weekdayFormat: "narrow" });
    expect(
      Array.from(narrow.el.querySelectorAll('[data-part="weekday"]')).map(
        (cell) => cell.textContent,
      ),
    ).toEqual(["S", "M", "T", "W", "T", "F", "S"]);

    narrow.el.remove();
    mounted.splice(0).forEach((view) => view.destroy());

    const twoLetter = setup({ weekStart: 7, weekdayFormat: "two_letter" });
    const cell = twoLetter.el.querySelector('[data-part="weekday"]')!;
    expect(cell.textContent).toBe("Su");
    expect(cell.getAttribute("abbr")).toBe("Sunday");
  });

  it("renders consecutive months and pages the window", () => {
    const { el } = setup({ numberOfMonths: 2 });

    expect(el.querySelectorAll('[data-part="month-panel"]')).toHaveLength(2);
    expect(el.querySelector('[data-part="level"]')!.textContent).toBe(
      "December 2026 – January 2027",
    );
    expect(day(el, "2026-12-15")).not.toBeNull();
    expect(day(el, "2027-01-15")).not.toBeNull();

    click(el.querySelector('[data-part="next"]')!);

    expect(el.querySelector('[data-part="level"]')!.textContent).toBe(
      "January 2027 – February 2027",
    );
    expect(day(el, "2027-01-15")).not.toBeNull();
    expect(day(el, "2027-02-15")).not.toBeNull();
  });

  it("keeps a focused month visible in a multi-month window", () => {
    const { el, view } = setup({ numberOfMonths: 2 });

    view.focus();
    const last = day(el, "2026-12-31");
    last.focus();
    key(last, "ArrowRight");

    expect(document.activeElement).toBe(day(el, "2027-01-01"));
    expect(el.querySelectorAll('[data-part="month-panel"]')).toHaveLength(2);
    expect(el.querySelector('[data-part="level"]')!.textContent).toBe(
      "December 2026 – January 2027",
    );

    key(document.activeElement!, "PageDown");

    expect(el.querySelector('[data-part="level"]')!.textContent).toBe(
      "January 2027 – February 2027",
    );
  });

  it("adds ISO week numbers and offsets the grid", () => {
    const { el } = setup({ weekNumbers: true, weekStart: 1 });

    expect(el.querySelectorAll('[data-part="week-number"]')).toHaveLength(6);
    expect(el.querySelector('[data-part="week-number"]')!.textContent).toBe("49");
    expect(day(el, "2026-12-07").parentElement!.style.gridColumn).toBe("2");
    expect(el.querySelectorAll('[data-part="weekday"]')).toHaveLength(7);
  });

  it("offsets the range track past the week-number column", () => {
    const { el } = setup({ selection: "range", weekNumbers: true, weekStart: 1 });

    click(day(el, "2026-12-03"));
    click(day(el, "2026-12-06"));

    const row = day(el, "2026-12-04").closest<HTMLElement>("[data-part=week]")!;

    expect(row.style.getPropertyValue("--_fl-calendar-range-start")).toBe("5");
    expect(row.style.getPropertyValue("--_fl-calendar-range-end")).toBe("9");
  });

  it("copies custom day content into matching cells", () => {
    const { el } = setup(
      { month: "2026-12-01" },
      '<template data-day-content data-date="2026-12-06"><span class="price">$90</span></template>',
    );

    const custom = day(el, "2026-12-06");

    expect(custom.hasAttribute("data-custom")).toBe(true);
    expect(custom.querySelector('[data-part="day-content"] .price')!.textContent).toBe("$90");
    expect(day(el, "2026-12-07").textContent).toBe("7");
  });
});
