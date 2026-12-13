import { afterEach, describe, expect, it, vi } from "vitest";
import { NumberInput as NumberInputHook } from "./number_input";

interface SetupOptions {
  value?: string;
  min?: number | null;
  max?: number | null;
  step?: string;
  largeStep?: number | null;
  smallStep?: number | null;
  allowNegative?: boolean;
  allowDecimal?: boolean;
  selectOnFocus?: boolean;
  disabled?: boolean;
  readonly?: boolean;
  prefix?: string;
  suffix?: string;
}

let hook: NumberInputHook | null = null;

function setup(options: SetupOptions = {}) {
  const {
    value = "",
    min = null,
    max = null,
    step = "1",
    largeStep = null,
    smallStep = null,
    allowNegative = true,
    allowDecimal = true,
    selectOnFocus = false,
    disabled = false,
    readonly = false,
    prefix = "",
    suffix = "",
  } = options;

  document.body.innerHTML = `
    <div
      id="number-input"
      data-element="number_input"
      data-part="root"
      data-step="${step}"
      ${min !== null ? `data-min="${min}"` : ""}
      ${max !== null ? `data-max="${max}"` : ""}
      ${largeStep !== null ? `data-large-step="${largeStep}"` : ""}
      ${smallStep !== null ? `data-small-step="${smallStep}"` : ""}
      ${allowNegative ? "data-allow-negative" : ""}
      ${allowDecimal ? "data-allow-decimal" : ""}
      ${selectOnFocus ? "data-select-on-focus" : ""}
      ${disabled ? "data-disabled" : ""}
      ${readonly ? "data-readonly" : ""}
    >
      <div data-part="box">
        ${prefix ? `<span data-part="prefix">${prefix}</span>` : ""}
        <div data-part="controls" data-position="start">
          <button data-part="decrement" type="button" tabindex="-1">-</button>
        </div>
        <input
          id="control"
          data-part="control"
          type="text"
          value="${value}"
          ${disabled ? "disabled" : ""}
          ${readonly ? "readonly" : ""}
        />
        ${suffix ? `<span data-part="suffix">${suffix}</span>` : ""}
        <div data-part="controls" data-position="end">
          <button data-part="increment" type="button" tabindex="-1">+</button>
        </div>
      </div>
    </div>
  `;

  const el = document.getElementById("number-input") as HTMLElement;
  const control = document.getElementById("control") as HTMLInputElement;
  const increment = el.querySelector<HTMLButtonElement>('[data-part="increment"]')!;
  const decrement = el.querySelector<HTMLButtonElement>('[data-part="decrement"]')!;
  const view = { isDead: false, liveSocket: {} };
  const changes = { input: 0, change: 0 };

  control.addEventListener("input", () => (changes.input += 1));
  control.addEventListener("change", () => (changes.change += 1));

  hook = new NumberInputHook(view as never, el);
  hook.mounted();

  return { el, control, increment, decrement, changes };
}

function pointer(target: Element, init: MouseEventInit = {}) {
  target.dispatchEvent(
    new MouseEvent("pointerdown", {
      bubbles: true,
      cancelable: true,
      button: 0,
      ...init,
    }),
  );
}

function keydown(target: Element, key: string, init: KeyboardEventInit = {}) {
  target.dispatchEvent(
    new KeyboardEvent("keydown", {
      key,
      bubbles: true,
      cancelable: true,
      ...init,
    }),
  );
}

afterEach(() => {
  hook?.destroyed();
  hook = null;
  vi.useRealTimers();
  vi.restoreAllMocks();
  document.body.innerHTML = "";
});

describe("NumberInput hook", () => {
  it("steps with the buttons and discloses both events", () => {
    const { control, increment, decrement, changes } = setup({ value: "2" });

    pointer(increment);
    expect(control.value).toBe("3");

    pointer(decrement);
    expect(control.value).toBe("2");
    expect(changes).toEqual({ input: 2, change: 2 });
  });

  it("honors min and max and disables the button at the bound", () => {
    const { el, control, increment, decrement } = setup({ value: "9", min: 0, max: 10 });

    pointer(increment);
    expect(control.value).toBe("10");
    expect(increment.disabled).toBe(true);
    expect(el.hasAttribute("data-at-max")).toBe(true);

    pointer(increment);
    expect(control.value).toBe("10");

    pointer(decrement);
    expect(control.value).toBe("9");
    expect(increment.disabled).toBe(false);
  });

  it("starts at the minimum when the field is empty", () => {
    const { control, increment } = setup({ value: "", min: 5, max: 10 });

    pointer(increment);
    expect(control.value).toBe("5");
  });

  it("keeps decimal precision while stepping", () => {
    const { control, increment } = setup({ value: "0.2", step: "0.1" });

    pointer(increment);
    expect(control.value).toBe("0.3");
  });

  it("uses the large and small steps with Shift and Alt", () => {
    const { control, increment } = setup({
      value: "10",
      min: 0,
      max: 100,
      largeStep: 25,
      smallStep: 0.5,
    });

    pointer(increment, { shiftKey: true });
    expect(control.value).toBe("35");

    pointer(increment, { altKey: true });
    expect(control.value).toBe("35.5");
  });

  it("keeps the step precision when deriving the large step", () => {
    const { control, increment } = setup({ value: "0.29", step: "0.29", max: 10 });

    pointer(increment, { shiftKey: true });
    expect(control.value).toBe("3.19");

    control.dispatchEvent(new FocusEvent("focusout", { bubbles: true }));
    expect(control.value).toBe("3.19");
  });

  it("defaults the large and small steps from step", () => {
    const { control, increment } = setup({ value: "2", step: "2" });

    pointer(increment, { shiftKey: true });
    expect(control.value).toBe("22");

    pointer(increment, { altKey: true });
    expect(control.value).toBe("22.2");
  });

  it("steps with the keyboard and takes modifiers", () => {
    const { control } = setup({ value: "2", step: "1", min: -100, max: 100 });

    keydown(control, "ArrowUp");
    expect(control.value).toBe("3");

    keydown(control, "ArrowDown", { shiftKey: true });
    expect(control.value).toBe("-7");

    keydown(control, "ArrowUp", { altKey: true });
    expect(control.value).toBe("-6.9");

    keydown(control, "PageUp");
    expect(control.value).toBe("3.1");

    keydown(control, "End");
    expect(control.value).toBe("100");

    keydown(control, "Home");
    expect(control.value).toBe("-100");
  });

  it("rejects a minus sign and floors at zero when negative values are off", () => {
    const { control } = setup({ value: "", min: 0, allowNegative: false });

    control.value = "-4";
    control.dispatchEvent(new Event("input", { bubbles: true }));
    expect(control.value).toBe("4");

    control.value = "-";
    control.dispatchEvent(new Event("input", { bubbles: true }));
    expect(control.value).toBe("");
  });

  it("rejects a decimal point when decimals are off", () => {
    const { control } = setup({ value: "1", allowDecimal: false });

    control.value = "1.5";
    control.dispatchEvent(new Event("input", { bubbles: true }));
    expect(control.value).toBe("15");
  });

  it("normalizes on blur", () => {
    const { control } = setup({ value: "001.239", step: "0.1", min: 0, max: 10 });

    control.dispatchEvent(new FocusEvent("focusout", { bubbles: true }));

    expect(control.value).toBe("1.24");
  });

  it("keeps the precision allowed by the small step on blur", () => {
    const { control } = setup({ value: "1.1", step: "1" });

    control.dispatchEvent(new FocusEvent("focusout", { bubbles: true }));

    expect(control.value).toBe("1.1");
  });

  it("clamps and clears unfinished values on blur", () => {
    const { control } = setup({ value: "50", max: 10 });

    control.dispatchEvent(new FocusEvent("focusout", { bubbles: true }));
    expect(control.value).toBe("10");

    control.value = "-";
    control.dispatchEvent(new FocusEvent("focusout", { bubbles: true }));
    expect(control.value).toBe("");
  });

  it("updates aria-valuenow and folds the prefix and suffix into valuetext", () => {
    const { control, increment } = setup({ value: "2", prefix: "$", suffix: "kg" });

    expect(control.getAttribute("aria-valuenow")).toBe("2");
    expect(control.getAttribute("aria-valuetext")).toBe("$2kg");

    pointer(increment);
    expect(control.getAttribute("aria-valuenow")).toBe("3");
    expect(control.getAttribute("aria-valuetext")).toBe("$3kg");
  });

  it("selects the value on focus when requested", () => {
    vi.useFakeTimers();
    const { control } = setup({ value: "123", selectOnFocus: true });

    control.focus();
    control.dispatchEvent(new FocusEvent("focusin", { bubbles: true }));
    vi.runAllTimers();

    expect(control.selectionStart).toBe(0);
    expect(control.selectionEnd).toBe(3);
  });

  it("repeats while a stepper is held", () => {
    vi.useFakeTimers();
    const { control, increment } = setup({ value: "0" });

    pointer(increment);
    expect(control.value).toBe("1");

    vi.advanceTimersByTime(500);
    vi.advanceTimersByTime(80 * 4);
    expect(control.value).toBe("5");

    window.dispatchEvent(new MouseEvent("pointerup"));
    vi.advanceTimersByTime(80 * 4);
    expect(control.value).toBe("5");
  });

  it("ignores stepping when disabled or read-only", () => {
    for (const state of ["disabled", "readonly"] as const) {
      const options =
        state === "disabled" ? { value: "2", disabled: true } : { value: "2", readonly: true };
      const { control, increment } = setup(options);

      pointer(increment);
      keydown(control, "ArrowUp");
      expect(control.value).toBe("2");
    }
  });

  it("re-reads the control and bounds after a server patch", () => {
    const { el, control, increment } = setup({ value: "2", max: 10 });

    control.value = "10";
    el.setAttribute("data-max", "10");
    hook?.updated();

    expect(control.getAttribute("aria-valuenow")).toBe("10");
    expect(el.hasAttribute("data-at-max")).toBe(true);
    expect(increment.disabled).toBe(true);
  });
});
