import {
  addDays,
  addMonths,
  addYears,
  buildMonthGrid,
  formatDate,
  isDateDisabled,
  isMonthOutOfRange,
  monthLabel,
  parseIso,
  startOfMonth,
  todayIso,
  weekdayLabels,
  weekdayOf,
  yearLabel,
  type DisabledPattern,
  type Selection,
  type WeekdayFormat,
} from "./calendar";

export type CalendarViewName = "day" | "month" | "year";

export interface CalendarViewConfig {
  selection: Selection;
  values: string[];
  month?: string;
  locale?: string;
  weekStart?: number;
  weekdayFormat?: WeekdayFormat;
  today?: string;
  min?: string;
  max?: string;
  disabled?: DisabledPattern[];
  hideOutsideDays?: boolean;
  numberOfMonths?: number;
  weekNumbers?: boolean;
  dayContentRoot?: ParentNode;
  view?: CalendarViewName;
  onSelect: (values: string[]) => void;
  onViewChange?: (view: CalendarViewName) => void;
}

const YEAR_PAGE = 12;
const MAX_MONTHS = 4;
let calendarCounter = 0;

type AttrValue = string | boolean | null | undefined;

function h<K extends keyof HTMLElementTagNameMap>(
  tag: K,
  attrs: Record<string, AttrValue> = {},
  children: (Node | string)[] = [],
): HTMLElementTagNameMap[K] {
  const node = document.createElement(tag);

  for (const [name, value] of Object.entries(attrs)) {
    if (value === false || value === null || value === undefined) continue;
    node.setAttribute(name, value === true ? "" : value);
  }

  node.append(...children);
  return node;
}

function chevron(direction: "left" | "right"): SVGSVGElement {
  const svg = document.createElementNS("http://www.w3.org/2000/svg", "svg");
  svg.setAttribute("viewBox", "0 0 24 24");
  svg.setAttribute("fill", "none");
  svg.setAttribute("width", "16");
  svg.setAttribute("height", "16");
  svg.setAttribute("aria-hidden", "true");

  const path = document.createElementNS("http://www.w3.org/2000/svg", "path");
  path.setAttribute("d", direction === "left" ? "m15 18-6-6 6-6" : "m9 6 6 6-6 6");
  path.setAttribute("stroke", "currentColor");
  path.setAttribute("stroke-width", "2");
  path.setAttribute("stroke-linecap", "round");
  path.setAttribute("stroke-linejoin", "round");
  svg.append(path);

  return svg;
}

function localeWeekStart(locale: string | undefined): number {
  if (!locale) return 1;

  try {
    const intl = new Intl.Locale(locale) as Intl.Locale & {
      weekInfo?: { firstDay: number };
      getWeekInfo?: () => { firstDay: number };
    };
    const info = intl.weekInfo ?? intl.getWeekInfo?.();
    return info?.firstDay ?? 1;
  } catch {
    return 1;
  }
}

function sameValues(left: string[], right: string[]): boolean {
  return left.length === right.length && left.every((value, index) => value === right[index]);
}

function sortPair(left: string, right: string): [string, string] {
  return left <= right ? [left, right] : [right, left];
}

function monthIndex(iso: string): number {
  return Number(iso.slice(0, 4)) * 12 + Number(iso.slice(5, 7)) - 1;
}

function normalizeMonths(value: number | undefined): number {
  if (value === undefined || !Number.isInteger(value)) return 1;

  return Math.min(MAX_MONTHS, Math.max(1, value));
}

function monthName(year: number, month: number, locale: string | undefined): string {
  const date = new Date(year, month - 1, 1);

  try {
    return new Intl.DateTimeFormat(locale || undefined, { month: "long" }).format(date);
  } catch {
    return new Intl.DateTimeFormat(undefined, { month: "long" }).format(date);
  }
}

function isoMonth(iso: string): string {
  return startOfMonth(iso);
}

/** Renders and drives the calendar grid inside a container. */
export class CalendarView {
  private el: HTMLElement;
  private view: HTMLElement;
  private config: CalendarViewConfig;
  private selection: Selection;
  private values: string[];
  private anchor: string;
  private viewState: CalendarViewName;
  private viewYear: number;
  private decadeStart: number;
  private focusedIso: string;
  private focusedMonth: number;
  private focusedYear: number;
  private rangeStart: string | null = null;
  private preview: string | null = null;
  private shouldFocus = false;
  private headingId: string;
  private controller = new AbortController();
  private locale: string | undefined;
  private weekStart: number;
  private weekdayFormat: WeekdayFormat;
  private today: string;
  private min: string | undefined;
  private max: string | undefined;
  private disabled: DisabledPattern[];
  private hideOutsideDays: boolean;
  private numberOfMonths: number;
  private weekNumbers: boolean;
  private dayContent = new Map<string, DocumentFragment>();

  constructor(el: HTMLElement, config: CalendarViewConfig) {
    this.el = el;
    this.config = config;
    this.selection = config.selection;
    this.values = [...config.values];
    this.locale = config.locale;
    this.weekStart = config.weekStart ?? localeWeekStart(config.locale);
    this.weekdayFormat = config.weekdayFormat ?? "two_letter";
    this.today = config.today ?? todayIso();
    this.min = config.min;
    this.max = config.max;
    this.disabled = config.disabled ?? [];
    this.hideOutsideDays = config.hideOutsideDays ?? false;
    this.numberOfMonths = normalizeMonths(config.numberOfMonths);
    this.weekNumbers = config.weekNumbers ?? false;
    this.viewState = config.view ?? "day";
    this.readDayContent();

    const firstValue = this.values[0];
    const start = parseIso(config.month ?? firstValue ?? this.today) ?? parseIso(this.today)!;
    const year = start.getFullYear();
    const month = start.getMonth() + 1;
    this.anchor = startOfMonth(
      `${String(year).padStart(4, "0")}-${String(month).padStart(2, "0")}-01`,
    );
    this.viewYear = year;
    this.decadeStart = Math.floor(year / YEAR_PAGE) * YEAR_PAGE;
    this.rangeStart =
      this.selection === "range" && this.values.length === 1 ? this.values[0]! : null;
    this.focusedIso = this.values[0] ?? this.today;
    this.focusedMonth = month;
    this.focusedYear = year;

    if (
      isDateDisabled(this.focusedIso, this.disabled, this.min, this.max) ||
      isoMonth(this.focusedIso) !== this.anchor
    ) {
      this.focusedIso = this.firstEnabledInMonth(this.anchor);
    }

    if (this.viewState === "year") {
      this.decadeStart = Math.floor(year / YEAR_PAGE) * YEAR_PAGE;
      this.focusedYear = year;
    }

    const existing = el.querySelector<HTMLElement>('[data-part="view"]');
    this.view = existing ?? h("div", { "data-part": "view" });
    if (!existing) el.append(this.view);

    this.headingId = `${el.id || `fl-calendar-${++calendarCounter}`}-heading`;
    el.addEventListener("click", this.handleClick, { signal: this.controller.signal });
    el.addEventListener("pointerover", this.handlePointerOver, { signal: this.controller.signal });
    el.addEventListener("pointerleave", this.handlePointerLeave, {
      signal: this.controller.signal,
    });
    el.addEventListener("focusin", this.handleFocusIn, { signal: this.controller.signal });
    el.addEventListener("keydown", this.handleKeydown, { signal: this.controller.signal });

    this.render();
  }

  getValues(): string[] {
    return [...this.values];
  }

  getMonth(): string {
    return this.anchor;
  }

  getView(): CalendarViewName {
    return this.viewState;
  }

  getViewElement(): HTMLElement {
    return this.view;
  }

  refreshDayContent(): void {
    this.readDayContent();
    if (this.viewState === "day") this.render();
  }

  setValues(values: string[]): void {
    if (sameValues(values, this.values)) return;

    this.values = [...values];
    this.rangeStart = this.selection === "range" && values.length === 1 ? values[0]! : null;
    this.preview = null;

    if (values[0]) {
      this.focusedIso = values[0];
      this.anchor = isoMonth(values[0]);
      this.viewYear = Number(this.anchor.slice(0, 4));
    }

    this.render();
  }

  setMonth(month: string): void {
    const parsed = parseIso(month);
    if (!parsed) return;

    this.anchor = startOfMonth(month);
    this.viewYear = parsed.getFullYear();

    if (this.viewState === "year") {
      this.decadeStart = Math.floor(this.viewYear / YEAR_PAGE) * YEAR_PAGE;
    }

    if (isoMonth(this.focusedIso) !== this.anchor) {
      this.focusedIso = this.firstEnabledInMonth(this.anchor);
    }

    this.render();
  }

  focus(): void {
    this.shouldFocus = true;
    this.focusCurrent();
  }

  destroy(): void {
    this.controller.abort();
    this.view.replaceChildren();
  }

  private emit(): void {
    this.config.onSelect([...this.values]);
  }

  private readDayContent(): void {
    this.dayContent.clear();
    const root = this.config.dayContentRoot ?? this.el;

    for (const template of root.querySelectorAll<HTMLTemplateElement>(
      "template[data-day-content]",
    )) {
      const iso = template.dataset.date;
      if (!iso || !parseIso(iso)) continue;

      this.dayContent.set(iso, template.content.cloneNode(true) as DocumentFragment);
    }
  }

  private year(): number {
    return Number(this.anchor.slice(0, 4));
  }

  private monthOfAnchor(): number {
    return Number(this.anchor.slice(5, 7));
  }

  private levelLabel(): string {
    switch (this.viewState) {
      case "month":
        return yearLabel(this.viewYear, this.locale);
      case "year":
        return `${this.decadeStart} – ${this.decadeStart + YEAR_PAGE - 1}`;
      default:
        if (this.numberOfMonths === 1) {
          return monthLabel(this.year(), this.monthOfAnchor(), this.locale);
        }

        return `${monthLabel(this.year(), this.monthOfAnchor(), this.locale)} – ${monthLabel(
          Number(addMonths(this.anchor, this.numberOfMonths - 1).slice(0, 4)),
          Number(addMonths(this.anchor, this.numberOfMonths - 1).slice(5, 7)),
          this.locale,
        )}`;
    }
  }

  private canShift(delta: number): boolean {
    const minYear = this.min ? Number(this.min.slice(0, 4)) : null;
    const maxYear = this.max ? Number(this.max.slice(0, 4)) : null;

    switch (this.viewState) {
      case "month": {
        const year = this.viewYear + delta;
        if (minYear !== null && year < minYear) return false;
        if (maxYear !== null && year > maxYear) return false;
        return true;
      }
      case "year": {
        const start = this.decadeStart + delta * YEAR_PAGE;
        const end = start + YEAR_PAGE - 1;
        if (maxYear !== null && start > maxYear) return false;
        if (minYear !== null && end < minYear) return false;
        return true;
      }
      default: {
        const next = addMonths(this.anchor, delta);
        return !isMonthOutOfRange(
          Number(next.slice(0, 4)),
          Number(next.slice(5, 7)),
          this.min,
          this.max,
        );
      }
    }
  }

  private shift(delta: number): void {
    switch (this.viewState) {
      case "month":
        this.viewYear += delta;
        this.focusedYear = this.viewYear;
        break;
      case "year":
        this.decadeStart += delta * YEAR_PAGE;
        this.focusedYear = this.decadeStart;
        break;
      default:
        this.anchor = addMonths(this.anchor, delta);
        this.focusedIso = this.firstEnabledInMonth(this.anchor);
        break;
    }

    this.shouldFocus = true;
    this.render();
  }

  private firstEnabledInMonth(month: string): string {
    const year = Number(month.slice(0, 4));
    const monthNumber = Number(month.slice(5, 7));
    const grid = buildMonthGrid({
      year,
      month: monthNumber,
      weekStart: this.weekStart,
      today: this.today,
      min: this.min,
      max: this.max,
      disabled: this.disabled,
    });

    for (const week of grid.weeks) {
      for (const day of week.days) {
        if (!day.outside && !day.disabled) return day.iso;
      }
    }

    return month;
  }

  private findEnabled(iso: string, step: number): string {
    let current = iso;

    for (let index = 0; index < 370; index++) {
      if (!isDateDisabled(current, this.disabled, this.min, this.max)) return current;
      current = addDays(current, step);
    }

    return iso;
  }

  private moveFocus(target: string): void {
    if (isDateDisabled(target, this.disabled, this.min, this.max)) {
      const forward = target >= this.focusedIso;
      target = this.findEnabled(target, forward ? 1 : -1);
    }

    const targetMonth = isoMonth(target);
    this.revealMonth(targetMonth);
    this.focusedIso = target;
    this.shouldFocus = true;
    this.render();
  }

  private revealMonth(month: string): void {
    const anchorIndex = monthIndex(this.anchor);
    const targetIndex = monthIndex(month);
    const lastIndex = anchorIndex + this.numberOfMonths - 1;

    if (targetIndex < anchorIndex) {
      this.anchor = addMonths(this.anchor, targetIndex - anchorIndex);
    } else if (targetIndex > lastIndex) {
      this.anchor = addMonths(this.anchor, targetIndex - lastIndex);
    }

    this.viewYear = Number(this.anchor.slice(0, 4));
  }

  private focusCurrent(): void {
    const target = this.view.querySelector<HTMLElement>("[data-focused]");

    try {
      target?.focus();
    } catch {
      // The view may have been replaced between the query and the call.
    }

    this.shouldFocus = false;
  }

  private select(iso: string): void {
    if (isDateDisabled(iso, this.disabled, this.min, this.max)) return;
    if (this.selection === "single" && this.values.length === 1 && this.values[0] === iso) return;

    this.focusedIso = iso;
    this.revealMonth(isoMonth(iso));

    if (this.selection === "single") {
      this.values = [iso];
    } else if (this.selection === "multiple") {
      this.values = this.values.includes(iso)
        ? this.values.filter((value) => value !== iso)
        : [...this.values, iso];
    } else if (this.rangeStart) {
      this.values = sortPair(this.rangeStart, iso);
      this.rangeStart = null;
      this.preview = null;
    } else {
      this.rangeStart = iso;
      this.values = [iso];
      this.preview = null;
    }

    if (this.selection === "range" && this.values.length === 1) {
      this.rangeStart = this.values[0]!;
    }

    this.shouldFocus = true;
    this.render();
    this.emit();
  }

  private selectMonth(month: number): void {
    this.anchor = startOfMonth(
      `${String(this.viewYear).padStart(4, "0")}-${String(month).padStart(2, "0")}-01`,
    );
    this.focusedMonth = month;
    this.focusedIso = this.firstEnabledInMonth(this.anchor);
    this.viewState = "day";
    this.config.onViewChange?.(this.viewState);
    this.shouldFocus = true;
    this.render();
  }

  private selectYear(year: number): void {
    this.viewYear = year;
    this.focusedYear = year;
    this.viewState = "month";
    this.config.onViewChange?.(this.viewState);
    this.shouldFocus = true;
    this.render();
  }

  private cycleView(): void {
    if (this.viewState === "day") {
      this.viewYear = this.year();
      this.viewState = "month";
    } else if (this.viewState === "month") {
      this.decadeStart = Math.floor(this.viewYear / YEAR_PAGE) * YEAR_PAGE;
      this.viewState = "year";
    } else {
      this.viewState = "day";
    }

    this.config.onViewChange?.(this.viewState);
    this.shouldFocus = true;
    this.render();
  }

  private header(): HTMLElement {
    const label = h("button", {
      "data-part": "level",
      type: "button",
      id: this.headingId,
      "aria-live": "polite",
    });
    label.textContent = this.levelLabel();

    const prev = h(
      "button",
      {
        "data-part": "prev",
        type: "button",
        "aria-label": this.prevLabel(),
        disabled: !this.canShift(-1),
      },
      [chevron("left")],
    );

    const next = h(
      "button",
      {
        "data-part": "next",
        type: "button",
        "aria-label": this.nextLabel(),
        disabled: !this.canShift(1),
      },
      [chevron("right")],
    );

    return h("div", { "data-part": "header" }, [prev, label, next]);
  }

  private prevLabel(): string {
    if (this.viewState === "day") return "Previous month";
    if (this.viewState === "month") return "Previous year";
    return "Previous years";
  }

  private nextLabel(): string {
    if (this.viewState === "day") return "Next month";
    if (this.viewState === "month") return "Next year";
    return "Next years";
  }

  private rangeBounds(): [string, string] | null {
    if (this.selection !== "range") return null;
    if (this.rangeStart && this.preview) return sortPair(this.rangeStart, this.preview);
    if (this.values.length === 2) return sortPair(this.values[0]!, this.values[1]!);
    if (this.rangeStart) return [this.rangeStart, this.rangeStart];
    return null;
  }

  private isSelected(iso: string): boolean {
    return this.values.includes(iso);
  }

  private dayFlags(iso: string): {
    selected: boolean;
    inRange: boolean;
    rangeStart: boolean;
    rangeEnd: boolean;
    preview: boolean;
  } {
    const bounds = this.rangeBounds();
    return {
      selected: this.isSelected(iso),
      inRange: Boolean(bounds && iso > bounds[0] && iso < bounds[1]),
      rangeStart: Boolean(bounds && iso === bounds[0]),
      rangeEnd: Boolean(bounds && iso === bounds[1]),
      preview: Boolean(
        this.preview && this.rangeStart && bounds && iso >= bounds[0] && iso <= bounds[1],
      ),
    };
  }

  private updateWeekTrack(row: HTMLElement): void {
    const bounds = this.rangeBounds();
    const preview = Boolean(this.preview && this.rangeStart);
    let start: number | null = null;
    let end: number | null = null;

    if (bounds) {
      const cells = row.querySelectorAll<HTMLElement>(":scope > [role='gridcell']");

      cells.forEach((cell, index) => {
        const iso = cell.querySelector<HTMLElement>('[data-part="day"]')?.dataset.date;

        if (iso && iso >= bounds[0] && iso <= bounds[1]) {
          const column = index + (this.weekNumbers ? 2 : 1);
          start ??= column;
          end = column + 1;
        }
      });
    }

    row.toggleAttribute("data-range", start !== null);
    row.toggleAttribute("data-range-preview", preview && start !== null);

    if (start !== null && end !== null) {
      row.style.setProperty("--_fl-calendar-range-start", String(start));
      row.style.setProperty("--_fl-calendar-range-end", String(end));
    }
  }

  private updateRangeTracks(): void {
    for (const row of this.view.querySelectorAll<HTMLElement>('[data-part="week"]')) {
      this.updateWeekTrack(row);
    }
  }

  private dayView(): HTMLElement {
    const panels = h("div", { "data-part": "month-panels" });

    for (let index = 0; index < this.numberOfMonths; index++) {
      const monthIso = addMonths(this.anchor, index);
      panels.append(this.monthPanel(monthIso, index));
    }

    return panels;
  }

  private monthPanel(monthIso: string, index: number): HTMLElement {
    const year = Number(monthIso.slice(0, 4));
    const month = Number(monthIso.slice(5, 7));
    const panel = h("div", {
      "data-part": "month-panel",
      "data-month": monthIso,
    });

    let labelledBy = this.headingId;

    if (this.numberOfMonths > 1) {
      const titleId = `${this.headingId}-${index + 1}`;
      const title = h("div", { "data-part": "month-title", id: titleId }, [
        monthLabel(year, month, this.locale),
      ]);
      title.setAttribute("aria-hidden", "true");
      panel.append(title);
      labelledBy = titleId;
    }

    panel.append(this.monthGrid(year, month, labelledBy));
    return panel;
  }

  private monthGrid(year: number, month: number, labelledBy: string): HTMLElement {
    const grid = buildMonthGrid({
      year,
      month,
      weekStart: this.weekStart,
      today: this.today,
      min: this.min,
      max: this.max,
      disabled: this.disabled,
    });

    const labels = weekdayLabels(this.locale, this.weekStart, this.weekdayFormat);
    const header = h("div", { "data-part": "weekdays", role: "row" });

    if (this.weekNumbers) {
      const weekHeader = h(
        "div",
        {
          "data-part": "week-number-header",
          role: "columnheader",
          "aria-label": "Week number",
        },
        ["Wk"],
      );
      header.append(weekHeader);
    }

    labels.forEach((label, index) => {
      const cell = h("div", {
        "data-part": "weekday",
        role: "columnheader",
        abbr: label.long,
      });
      cell.textContent = label.short;
      cell.style.gridColumn = String(index + (this.weekNumbers ? 2 : 1));
      header.append(cell);
    });

    const container = h("div", { "data-part": "grid", role: "grid" }, [header]);
    container.setAttribute("aria-labelledby", labelledBy);

    if (this.selection !== "single") {
      container.setAttribute("aria-multiselectable", "true");
    }

    for (const week of grid.weeks) {
      const row = h("div", { "data-part": "week", role: "row" });

      if (this.weekNumbers) {
        const number = h(
          "div",
          {
            role: "rowheader",
            "data-part": "week-number",
            "data-week-number": String(week.number),
            "aria-label": `Week ${week.number}`,
          },
          [String(week.number)],
        );
        number.style.gridColumn = "1";
        row.append(number);
      }

      week.days.forEach((day, index) => {
        if (this.hideOutsideDays && day.outside) {
          const empty = h("div", { role: "gridcell", "aria-hidden": "true" });
          empty.style.gridColumn = String(index + (this.weekNumbers ? 2 : 1));
          row.append(empty);
          return;
        }

        const flags = this.dayFlags(day.iso);
        const isFocused = day.iso === this.focusedIso && !day.disabled;

        const cell = h("div", {
          role: "gridcell",
          "data-date": day.iso,
          "aria-selected": flags.selected || flags.inRange ? "true" : "false",
        });
        cell.style.gridColumn = String(index + (this.weekNumbers ? 2 : 1));

        const button = h("button", {
          "data-part": "day",
          "data-date": day.iso,
          type: "button",
          tabindex: isFocused ? "0" : "-1",
          "aria-label": formatDate(day.iso, this.locale, "full"),
          "aria-current": day.today ? "date" : null,
          "aria-disabled": day.disabled ? "true" : null,
          "data-outside": day.outside,
          "data-today": day.today,
          "data-selected": flags.selected,
          "data-in-range": flags.inRange,
          "data-range-start": flags.rangeStart,
          "data-range-end": flags.rangeEnd,
          "data-preview": flags.preview,
          "data-disabled": day.disabled,
          "data-focused": isFocused,
        });

        const custom = this.dayContent.get(day.iso);
        if (custom) {
          button.setAttribute("data-custom", "");
          const wrapper = h("span", { "data-part": "day-content" });
          wrapper.append(custom.cloneNode(true));
          button.append(wrapper);
        } else {
          button.textContent = String(day.day);
        }

        cell.append(button);
        row.append(cell);
      });

      this.updateWeekTrack(row);
      container.append(row);
    }

    return container;
  }

  private monthView(): HTMLElement {
    const container = h("div", { "data-part": "months", role: "grid" });

    for (let month = 1; month <= 12; month++) {
      const label = monthName(this.viewYear, month, this.locale);
      const focused = month === this.focusedMonth;
      const cell = h("div", { role: "gridcell" });
      const today = parseIso(this.today);
      const isToday = Boolean(
        today && today.getFullYear() === this.viewYear && today.getMonth() + 1 === month,
      );
      const button = h("button", {
        "data-part": "month",
        type: "button",
        "data-month": String(month),
        "data-year": String(this.viewYear),
        tabindex: focused ? "0" : "-1",
        "aria-label": `${label} ${this.viewYear}`,
        "aria-selected": this.monthSelected(month) ? "true" : "false",
        "data-today": isToday,
        "data-focused": focused,
      });
      button.textContent = label;
      cell.append(button);
      container.append(cell);
    }

    container.setAttribute("aria-labelledby", this.headingId);
    return container;
  }

  private monthSelected(month: number): boolean {
    return this.values.some((iso) => {
      const parts = parseIso(iso);
      return (
        parts !== null && parts.getFullYear() === this.viewYear && parts.getMonth() + 1 === month
      );
    });
  }

  private yearView(): HTMLElement {
    const container = h("div", { "data-part": "years", role: "grid" });

    for (let index = 0; index < YEAR_PAGE; index++) {
      const year = this.decadeStart + index;
      const focused = year === this.focusedYear;
      const cell = h("div", { role: "gridcell" });
      const today = parseIso(this.today);
      const button = h("button", {
        "data-part": "year",
        type: "button",
        "data-year": String(year),
        tabindex: focused ? "0" : "-1",
        "aria-label": yearLabel(year, this.locale),
        "aria-selected": this.yearSelected(year) ? "true" : "false",
        "data-today": Boolean(today && today.getFullYear() === year),
        "data-focused": focused,
      });
      button.textContent = String(year);
      cell.append(button);
      container.append(cell);
    }

    container.setAttribute("aria-labelledby", this.headingId);
    return container;
  }

  private yearSelected(year: number): boolean {
    return this.values.some((iso) => Number(iso.slice(0, 4)) === year);
  }

  private render(): void {
    this.el.dataset.selection = this.selection;
    this.el.dataset.view = this.viewState;
    this.el.dataset.numberOfMonths = String(this.numberOfMonths);
    this.el.toggleAttribute("data-week-numbers", this.weekNumbers);

    const body =
      this.viewState === "month"
        ? this.monthView()
        : this.viewState === "year"
          ? this.yearView()
          : this.dayView();

    this.view.replaceChildren(this.header(), body);

    if (this.shouldFocus) this.focusCurrent();
  }

  private refreshDays(): void {
    if (this.viewState !== "day") return;

    for (const button of this.view.querySelectorAll<HTMLButtonElement>('[data-part="day"]')) {
      const iso = button.dataset.date;
      if (!iso) continue;

      const flags = this.dayFlags(iso);
      button.toggleAttribute("data-selected", flags.selected);
      button.toggleAttribute("data-in-range", flags.inRange);
      button.toggleAttribute("data-range-start", flags.rangeStart);
      button.toggleAttribute("data-range-end", flags.rangeEnd);
      button.toggleAttribute("data-preview", flags.preview);
      button.tabIndex = iso === this.focusedIso ? 0 : -1;

      const cell = button.parentElement;
      if (cell) {
        cell.setAttribute("aria-selected", flags.selected || flags.inRange ? "true" : "false");
      }
    }

    this.updateRangeTracks();
  }

  private handleClick = (event: MouseEvent): void => {
    const target = event.target;
    if (!(target instanceof Element)) return;

    const day = target.closest<HTMLElement>('[data-part="day"]');
    if (day) {
      event.preventDefault();
      const iso = day.dataset.date;
      if (iso) this.select(iso);
      return;
    }

    if (target.closest('[data-part="prev"]')) {
      event.preventDefault();
      this.shift(-1);
      return;
    }

    if (target.closest('[data-part="next"]')) {
      event.preventDefault();
      this.shift(1);
      return;
    }

    if (target.closest('[data-part="level"]')) {
      event.preventDefault();
      this.cycleView();
      return;
    }

    const month = target.closest<HTMLElement>('[data-part="month"]');
    if (month) {
      event.preventDefault();
      const value = Number(month.dataset.month);
      if (value) this.selectMonth(value);
      return;
    }

    const year = target.closest<HTMLElement>('[data-part="year"]');
    if (year) {
      event.preventDefault();
      const value = Number(year.dataset.year);
      if (value) this.selectYear(value);
    }
  };

  private handlePointerOver = (event: PointerEvent): void => {
    if (this.selection !== "range" || !this.rangeStart) return;

    const target = event.target;
    if (!(target instanceof Element)) return;

    const day = target.closest<HTMLElement>('[data-part="day"]');
    const iso = day?.dataset.date;
    if (!iso || iso === this.preview) return;
    if (isDateDisabled(iso, this.disabled, this.min, this.max)) return;

    this.preview = iso;
    this.refreshDays();
  };

  private handlePointerLeave = (): void => {
    if (!this.preview) return;

    this.preview = null;
    this.refreshDays();
  };

  private handleFocusIn = (event: FocusEvent): void => {
    const target = event.target;
    if (!(target instanceof Element)) return;

    const day = target.closest<HTMLElement>('[data-part="day"]');
    const iso = day?.dataset.date;
    if (!iso) return;

    this.focusedIso = iso;

    if (this.selection === "range" && this.rangeStart && iso !== this.preview) {
      this.preview = iso;
      this.refreshDays();
    }
  };

  private handleKeydown = (event: KeyboardEvent): void => {
    const target = event.target;
    if (!(target instanceof Element)) return;

    if (this.viewState === "day") {
      this.handleDayKeydown(event, target);
      return;
    }

    this.handleGridKeydown(event, target);
  };

  private handleDayKeydown(event: KeyboardEvent, target: Element): void {
    if (!target.closest('[data-part="day"]')) return;

    const iso = this.focusedIso;
    let next: string | null = null;

    switch (event.key) {
      case "ArrowLeft":
        next = addDays(iso, -1);
        break;
      case "ArrowRight":
        next = addDays(iso, 1);
        break;
      case "ArrowUp":
        next = addDays(iso, -7);
        break;
      case "ArrowDown":
        next = addDays(iso, 7);
        break;
      case "Home": {
        const offset = (weekdayOf(iso) - this.weekStart + 7) % 7;
        next = addDays(iso, -offset);
        break;
      }
      case "End": {
        const offset = (weekdayOf(iso) - this.weekStart + 7) % 7;
        next = addDays(iso, 6 - offset);
        break;
      }
      case "PageUp":
        next = event.shiftKey ? addYears(iso, -1) : addMonths(iso, -1);
        break;
      case "PageDown":
        next = event.shiftKey ? addYears(iso, 1) : addMonths(iso, 1);
        break;
      case "Enter":
      case " ":
        event.preventDefault();
        this.select(this.focusedIso);
        return;
      default:
        return;
    }

    event.preventDefault();
    this.moveFocus(next);
  }

  private handleGridKeydown(event: KeyboardEvent, target: Element): void {
    const button = target.closest<HTMLElement>('[data-part="month"], [data-part="year"]');
    if (!button) return;

    const direction =
      event.key === "ArrowLeft"
        ? -1
        : event.key === "ArrowRight"
          ? 1
          : event.key === "ArrowUp"
            ? -4
            : event.key === "ArrowDown"
              ? 4
              : 0;

    if (event.key === "Enter" || event.key === " ") {
      event.preventDefault();

      if (this.viewState === "month") {
        const month = Number(button.dataset.month);
        if (month) this.selectMonth(month);
      } else {
        const year = Number(button.dataset.year);
        if (year) this.selectYear(year);
      }

      return;
    }

    if (direction === 0) return;
    event.preventDefault();

    if (this.viewState === "month") {
      const month = Number(button.dataset.month);
      let target = month + direction;

      if (target < 1) {
        this.viewYear -= 1;
        target = 12;
      } else if (target > 12) {
        this.viewYear += 1;
        target = 1;
      }

      this.focusedMonth = target;
    } else if (this.viewState === "year") {
      const year = Number(button.dataset.year) + direction;

      if (year < this.decadeStart) {
        this.decadeStart -= YEAR_PAGE;
        this.focusedYear = this.decadeStart + YEAR_PAGE - 1;
      } else if (year > this.decadeStart + YEAR_PAGE - 1) {
        this.decadeStart += YEAR_PAGE;
        this.focusedYear = this.decadeStart;
      } else {
        this.focusedYear = year;
      }
    }

    this.shouldFocus = true;
    this.render();
  }
}
