import { afterEach, describe, expect, it, vi } from "vitest";
import { formatMasked } from "../lib/date-mask";
import { createPositioner } from "../lib/position";
import { DatePicker } from "./date_picker";

const create = vi.mocked(createPositioner);

vi.mock("../lib/position", () => ({
  createPositioner: vi.fn(() => ({
    start: vi.fn(() => Promise.resolve()),
    stop: vi.fn(),
    restore: vi.fn(),
  })),
}));

interface SetupOptions {
  selection?: "single" | "multiple" | "range";
  values?: string[];
  clearable?: boolean;
  closeOnSelect?: boolean;
  disabled?: boolean;
  readonly?: boolean;
  locale?: string;
  weekStart?: number;
  min?: string;
  max?: string;
  today?: string;
  month?: string;
  onChange?: string;
  presets?: { label: string; values: string[] }[];
  typeable?: boolean;
  inputFormat?: string;
  numberOfMonths?: number;
  weekNumbers?: boolean;
  weekdayFormat?: string;
  dayTemplates?: string;
}

const mounted: DatePicker[] = [];

function inputMarkup(selection: string, values: string[]): string {
  if (selection === "range") {
    return `<input type="hidden" data-part="input" data-role="start" name="due_on" value="${values[0] ?? ""}">
      <input type="hidden" data-part="input" data-role="end" name="until" value="${values[1] ?? ""}">`;
  }

  if (selection === "multiple") {
    const list = values.length > 0 ? values : [""];
    return list
      .map((value) => `<input type="hidden" data-part="input" name="due_on[]" value="${value}">`)
      .join("");
  }

  return `<input type="hidden" data-part="input" name="due_on" value="${values[0] ?? ""}">`;
}

function labelFor(selection: string, values: string[]): string {
  if (values.length === 0) return "Select a date";
  if (selection === "multiple") return `${values.length} dates`;
  return values.join(" – ");
}

function setup(options: SetupOptions = {}) {
  const {
    selection = "single",
    values = [],
    clearable = true,
    closeOnSelect = true,
    disabled = false,
    readonly = false,
    locale = "en-US",
    weekStart = 1,
    min,
    max,
    today = "2026-12-07",
    month,
    onChange = "",
    presets = [],
    typeable = false,
    inputFormat = "yyyy-mm-dd",
    numberOfMonths = 1,
    weekNumbers = false,
    weekdayFormat = "two_letter",
    dayTemplates = "",
  } = options;

  const empty = values.length === 0;
  const presetMarkup = presets
    .map(
      (preset) =>
        `<button data-part="preset" type="button" data-values='${JSON.stringify(preset.values)}'>${preset.label}</button>`,
    )
    .join("");
  const inputValue = values[0] ? formatMasked(values[0], inputFormat) : "";

  const typeableMarkup = typeable
    ? `<button data-part="indicator" type="button" aria-label="Open calendar" aria-expanded="false"></button>
       <input data-part="trigger" type="text" id="due-trigger" value="${inputValue}" placeholder="${inputFormat}" aria-controls="due-content">
       <button data-part="clear" type="button" aria-label="Clear" ${empty || !clearable ? "hidden" : ""}></button>`
    : `<button
          data-part="trigger"
          type="button"
          id="due-trigger"
          aria-haspopup="dialog"
          aria-expanded="false"
          aria-controls="due-content"
          ${disabled ? "disabled" : ""}
        >
          <span data-part="value">${labelFor(selection, values)}</span>
        </button>
        <button data-part="clear" type="button" aria-label="Clear" ${empty || !clearable ? "hidden" : ""}></button>`;

  document.body.innerHTML = `
    <form id="due-form">
    <div
      id="due"
      data-element="date_picker"
      data-part="root"
      data-date_picker
      data-field
      data-state="closed"
      data-selection="${selection}"
      data-values='${JSON.stringify(values)}'
      data-number-of-months="${numberOfMonths}"
      ${weekNumbers ? "data-week-numbers" : ""}
      ${typeable ? "data-typeable" : ""}
      data-input-format="${inputFormat}"
      ${month ? `data-month="${month}"` : ""}
      data-locale="${locale}"
      data-week-start="${weekStart}"
      data-weekday-format="${weekdayFormat}"
      data-today="${today}"
      data-format="medium"
      data-range-separator=" – "
      data-count-label="%{count} dates"
      data-placeholder="Select a date"
      data-close-on-select="${closeOnSelect}"
      data-placement="bottom"
      data-align="start"
      data-offset="4"
      data-disabled-dates="[]"
      ${min ? `data-min="${min}"` : ""}
      ${max ? `data-max="${max}"` : ""}
      data-name="due_on"
      data-end-name="until"
      ${onChange ? `data-on-change="${onChange}"` : ""}
      ${disabled ? "data-disabled" : ""}
      ${readonly ? "data-readonly" : ""}
      phx-hook="FlintUI.DatePicker"
    >
      <label data-part="label" id="due-label" for="due-trigger">Due date</label>
      <div data-part="control">
        ${typeableMarkup}
      </div>
      <div data-part="inputs">${inputMarkup(selection, values)}</div>
      ${dayTemplates}
      <div
        data-part="content"
        id="due-content"
        popover="manual"
        role="dialog"
        aria-labelledby="due-label"
        data-state="closed"
      >
        <div data-part="body">
          <div data-element="calendar" data-part="calendar" id="due-calendar" phx-update="ignore"></div>
          <div data-part="presets">${presetMarkup}</div>
        </div>
      </div>
    </div>
    </form>
  `;

  const el = document.getElementById("due") as HTMLElement;
  const view = {
    isDead: false,
    liveSocket: { transitions: { addAsyncTransition: () => undefined } },
    pushEvent: vi.fn(),
  };

  const hook = new DatePicker(view as never, el);
  hook.mounted();
  mounted.push(hook);

  const pushEvent = vi.spyOn(hook, "pushEvent").mockImplementation(async () => {});

  return {
    el,
    hook,
    view,
    pushEvent,
    trigger: el.querySelector<HTMLButtonElement | HTMLInputElement>('[data-part="trigger"]')!,
    indicator: el.querySelector<HTMLButtonElement>('[data-part="indicator"]'),
    value: el.querySelector<HTMLElement>('[data-part="value"]')!,
    clear: el.querySelector<HTMLButtonElement>('[data-part="clear"]')!,
    content: el.querySelector<HTMLElement>('[data-part="content"]')!,
    form: document.getElementById("due-form") as HTMLFormElement,
    inputs: () => Array.from(el.querySelectorAll<HTMLInputElement>('input[data-part="input"]')),
    open: async () => {
      const opener =
        el.querySelector<HTMLButtonElement>('[data-part="indicator"]') ??
        el.querySelector<HTMLButtonElement>('[data-part="trigger"]')!;
      opener.click();
      await new Promise((resolve) => setTimeout(resolve, 20));
    },
    day: (iso: string) =>
      el.querySelector<HTMLButtonElement>(`[data-part="day"][data-date="${iso}"]`)!,
  };
}

function click(target: Element): void {
  target.dispatchEvent(new MouseEvent("click", { bubbles: true, cancelable: true }));
}

function key(target: Element, value: string): void {
  target.dispatchEvent(
    new KeyboardEvent("keydown", { key: value, bubbles: true, cancelable: true }),
  );
}

afterEach(() => {
  mounted.splice(0).forEach((hook) => hook.destroyed());
  document.body.innerHTML = "";
});

describe("date picker", () => {
  it("opens the popup, focuses the selected day, and closes with Escape", async () => {
    const { el, trigger, content, day, open } = setup({
      values: ["2026-12-06"],
      month: "2026-12-01",
    });

    await open();

    expect(content.dataset.state).toBe("open");
    expect(el.dataset.state).toBe("open");
    expect(trigger.getAttribute("aria-expanded")).toBe("true");
    expect(document.activeElement).toBe(day("2026-12-06"));

    key(el, "Escape");

    expect(el.dataset.state).toBe("closed");
    expect(trigger.getAttribute("aria-expanded")).toBe("false");
    expect(document.activeElement).toBe(trigger);
  });

  it("keeps the leaving popup anchored when a server patch strips inline styles", async () => {
    const { el, hook, content, open } = setup({ month: "2026-12-01" });

    await open();
    const positioner = create.mock.results.at(-1)?.value as {
      restore: ReturnType<typeof vi.fn>;
    };

    key(el, "Escape");
    content.removeAttribute("style");
    hook.updated();

    expect(positioner.restore).toHaveBeenCalled();
    expect(content.dataset.state).toBe("closed");
  });

  it("selects a single date, updates the label and input, and closes", async () => {
    const { el, hook, pushEvent, trigger, value, content, day, open, form } = setup();

    await open();
    click(day("2026-12-15"));

    expect(value.textContent).toBe("Dec 15, 2026");
    expect(content.dataset.state).toBe("closed");
    expect(document.activeElement).toBe(trigger);

    const input = el.querySelector<HTMLInputElement>('input[data-part="input"]')!;
    expect(input.value).toBe("2026-12-15");
    expect(new FormData(form).get("due_on")).toBe("2026-12-15");
    expect(pushEvent).not.toHaveBeenCalled();
    expect(hook).toBeTruthy();

    key(el, "Escape");
  });

  it("commits a range only after both endpoints and shows the pending start", async () => {
    const { pushEvent, value, day, open, inputs } = setup({
      selection: "range",
      month: "2026-12-01",
      onChange: "date_changed",
    });

    await open();
    click(day("2026-12-03"));

    expect(value.textContent).toBe("Dec 3, 2026");
    expect(inputs().map((input) => input.value)).toEqual(["", ""]);
    expect(pushEvent).not.toHaveBeenCalled();

    click(day("2026-12-06"));

    expect(value.textContent).toBe("Dec 3, 2026 – Dec 6, 2026");
    expect(inputs().map((input) => input.value)).toEqual(["2026-12-03", "2026-12-06"]);
    expect(pushEvent).toHaveBeenCalledWith("date_changed", {
      id: "due",
      selection: "range",
      values: ["2026-12-03", "2026-12-06"],
    });
  });

  it("toggles multiple dates, stays open, and clears", async () => {
    const { el, pushEvent, value, clear, day, open, inputs } = setup({
      selection: "multiple",
      month: "2026-12-01",
      closeOnSelect: true,
    });

    await open();
    click(day("2026-12-03"));
    click(day("2026-12-06"));

    expect(el.dataset.state).toBe("open");
    expect(value.textContent).toBe("2 dates");
    expect(inputs().map((input) => input.value)).toEqual(["2026-12-03", "2026-12-06"]);
    expect(clear.hidden).toBe(false);

    click(clear);

    expect(value.textContent).toBe("Select a date");
    expect(inputs().map((input) => input.value)).toEqual([""]);
    expect(pushEvent).not.toHaveBeenCalled();
  });

  it("applies presets and closes for a single value", async () => {
    const { el, value, content, open, inputs } = setup({
      month: "2026-12-01",
      presets: [{ label: "Christmas", values: ["2026-12-25"] }],
    });

    await open();
    click(el.querySelector('[data-part="preset"]')!);

    expect(value.textContent).toBe("Dec 25, 2026");
    expect(inputs()[0]!.value).toBe("2026-12-25");
    expect(content.dataset.state).toBe("closed");
  });

  it("syncs a server value change onto the grid", async () => {
    const { el, hook, day } = setup({ values: ["2026-12-06"], month: "2026-12-01" });

    el.dataset.values = JSON.stringify(["2026-12-15"]);
    hook.updated();

    expect(day("2026-12-15").hasAttribute("data-selected")).toBe(true);
    expect(day("2026-12-06").hasAttribute("data-selected")).toBe(false);
  });

  it("forwards the weekday format to the popup calendar", async () => {
    const { el, open } = setup({
      month: "2026-12-01",
      weekdayFormat: "narrow",
      weekStart: 1,
    });

    await open();

    expect(
      Array.from(el.querySelectorAll('[data-part="weekday"]')).map((cell) => cell.textContent),
    ).toEqual(["M", "T", "W", "T", "F", "S", "S"]);
  });

  it("anchors the popup to the field control", async () => {
    const { el, content, open } = setup();

    await open();

    expect(createPositioner).toHaveBeenCalledWith(
      el.querySelector('[data-part="control"]'),
      content,
      expect.objectContaining({ placement: "bottom", align: "start", offset: 4 }),
    );
  });

  it("does not open while read-only", async () => {
    const { el, content, open } = setup({ readonly: true, values: ["2026-12-06"] });

    await open();

    expect(el.dataset.state).toBe("closed");
    expect(content.dataset.state).toBe("closed");
  });

  it("types dates with the mask and only the icon opens the popup", async () => {
    const { el, trigger, indicator, content, inputs, open } = setup({
      typeable: true,
      inputFormat: "dd/mm/yyyy",
    });

    expect(trigger).toBeInstanceOf(HTMLInputElement);
    expect(indicator).toBeTruthy();

    click(trigger);
    expect(el.dataset.state).toBe("closed");

    await open();
    expect(content.dataset.state).toBe("open");

    const input = trigger as HTMLInputElement;
    input.focus();
    input.value = "06122026";
    input.dispatchEvent(new Event("input", { bubbles: true }));

    expect(input.value).toBe("06/12/2026");
    expect(inputs()[0]!.value).toBe("2026-12-06");
    expect(el.hasAttribute("data-filled")).toBe(true);
  });

  it("inserts separators while typing and clears an incomplete value", () => {
    const { el, trigger, inputs } = setup({
      typeable: true,
      inputFormat: "dd/mm/yyyy",
      values: ["2026-12-06"],
    });

    const input = trigger as HTMLInputElement;
    input.value = "06/12/202";
    input.setSelectionRange(9, 9);
    input.dispatchEvent(new Event("input", { bubbles: true }));

    expect(input.value).toBe("06/12/202");
    expect(inputs()[0]!.value).toBe("");
    expect(el.hasAttribute("data-filled")).toBe(false);
  });

  it("flags an impossible typed date and removes the old value", () => {
    const { el, trigger, inputs } = setup({
      typeable: true,
      inputFormat: "dd/mm/yyyy",
      values: ["2026-12-06"],
    });

    const input = trigger as HTMLInputElement;
    input.value = "31/02/2026";
    input.dispatchEvent(new Event("input", { bubbles: true }));

    expect(el.hasAttribute("data-input-invalid")).toBe(true);
    expect(inputs()[0]!.value).toBe("");
  });

  it("backspaces over an inserted separator without getting stuck", () => {
    const { trigger, inputs } = setup({
      typeable: true,
      inputFormat: "dd/mm/yyyy",
      values: ["2026-12-06"],
    });

    const input = trigger as HTMLInputElement;
    input.focus();
    input.setSelectionRange(10, 10);
    key(input, "Backspace");

    expect(input.value).toBe("06/12/202");
    expect(inputs()[0]!.value).toBe("");
  });

  it("renders multiple months, week numbers, and custom day content", () => {
    const { el } = setup({
      month: "2026-12-01",
      numberOfMonths: 2,
      weekNumbers: true,
      dayTemplates:
        '<template data-day-content data-date="2026-12-06"><span class="price">$90</span></template>',
    });

    expect(el.querySelectorAll('[data-part="month-panel"]')).toHaveLength(2);
    expect(el.querySelectorAll('[data-part="week-number"]')).toHaveLength(12);
    expect(el.querySelector('[data-part="day"][data-date="2026-12-06"] .price')!.textContent).toBe(
      "$90",
    );
  });
});
