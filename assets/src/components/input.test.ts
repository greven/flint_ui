import { afterEach, describe, expect, it, vi } from "vitest";
import { Input as InputHook } from "./input";

interface SetupOptions {
  value?: string;
  disabled?: boolean;
  readonly?: boolean;
}

let hook: InputHook | null = null;

function setup(options: SetupOptions = {}) {
  const { value = "", disabled = false, readonly = false } = options;

  document.body.innerHTML = `
    <div
      id="input"
      data-element="input"
      data-part="root"
      data-clearable
      ${disabled ? "data-disabled" : ""}
      ${readonly ? "data-readonly" : ""}
    >
      <div data-part="row">
        <label data-part="label">
          <input
            id="control"
            data-part="control"
            type="text"
            value="${value}"
            ${disabled ? "disabled" : ""}
            ${readonly ? "readonly" : ""}
          />
        </label>
        <button data-part="clear" type="button" aria-label="Clear" hidden></button>
      </div>
    </div>
  `;

  const el = document.getElementById("input") as HTMLElement;
  const view = { isDead: false, liveSocket: {} };
  const changes = { input: 0, change: 0 };

  el.addEventListener("input", () => (changes.input += 1));
  el.addEventListener("change", () => (changes.change += 1));

  hook = new InputHook(view as never, el);
  hook.mounted();

  return {
    el,
    control: document.getElementById("control") as HTMLInputElement,
    clear: el.querySelector<HTMLButtonElement>('[data-part="clear"]')!,
    changes,
  };
}

afterEach(() => {
  hook?.destroyed();
  hook = null;
  document.body.innerHTML = "";
  vi.restoreAllMocks();
});

describe("Input hook", () => {
  it("reveals the clear button while the control has a value", () => {
    const { control, clear } = setup({ value: "accessibility" });

    expect(clear.hasAttribute("hidden")).toBe(false);

    control.value = "";
    control.dispatchEvent(new Event("input", { bubbles: true }));
    expect(clear.hasAttribute("hidden")).toBe(true);

    control.value = "typed";
    control.dispatchEvent(new Event("change", { bubbles: true }));
    expect(clear.hasAttribute("hidden")).toBe(false);
  });

  it("clears the control and dispatches input and change through it", () => {
    const { control, clear, changes } = setup({ value: "accessibility" });

    clear.dispatchEvent(new MouseEvent("click", { bubbles: true, cancelable: true }));

    expect(control.value).toBe("");
    expect(clear.hasAttribute("hidden")).toBe(true);
    expect(document.activeElement).toBe(control);
    expect(changes).toEqual({ input: 1, change: 1 });
  });

  it("hides the button and ignores clicks while disabled or read-only", () => {
    for (const state of ["disabled", "readonly"] as const) {
      const { control, clear, changes } = setup(
        state === "disabled"
          ? { value: "accessibility", disabled: true }
          : { value: "accessibility", readonly: true },
      );

      expect(clear.hasAttribute("hidden")).toBe(true);
      expect(clear.disabled).toBe(true);

      clear.dispatchEvent(new MouseEvent("click", { bubbles: true, cancelable: true }));

      expect(control.value).toBe("accessibility");
      expect(changes).toEqual({ input: 0, change: 0 });
    }
  });

  it("re-reads the control after a server patch", () => {
    const { control, clear } = setup({ value: "accessibility" });

    control.value = "";
    hook?.updated();
    expect(clear.hasAttribute("hidden")).toBe(true);

    control.value = "patched";
    hook?.updated();
    expect(clear.hasAttribute("hidden")).toBe(false);
  });
});
