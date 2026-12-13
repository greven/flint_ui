import { afterEach, describe, expect, it, vi } from "vitest";
import { PinInput as PinInputHook } from "./pin_input";

interface SetupOptions {
  length?: number;
  type?: "alphanumeric" | "numeric" | "regex";
  pattern?: string;
  value?: string;
  required?: boolean;
  requiredMessage?: string;
  disabled?: boolean;
  readonly?: boolean;
}

let hook: PinInputHook | null = null;

function setup(options: SetupOptions = {}) {
  const {
    length = 4,
    type = "alphanumeric",
    pattern = "",
    value = "",
    required = false,
    requiredMessage = "Please complete the code.",
    disabled = false,
    readonly = false,
  } = options;

  const chars = Array.from(value).slice(0, length);
  const cells = Array.from({ length }, (_, index) => {
    const char = chars[index] ?? "";
    return `<input
      data-part="input"
      data-field-control
      type="text"
      data-index="${index}"
      value="${char}"
      aria-label="Character ${index + 1} of ${length}"
      ${disabled ? "disabled" : ""}
      ${readonly ? "readonly" : ""}
    />`;
  }).join("");

  document.body.innerHTML = `
    <div
      id="pin"
      data-element="pin_input"
      data-part="root"
      data-type="${type}"
      data-length="${length}"
      data-pattern="${pattern}"
      ${required ? `data-required data-required-message="${requiredMessage}"` : ""}
      ${disabled ? "data-disabled" : ""}
      ${readonly ? "data-readonly" : ""}
    >
      <div data-part="group">
        ${cells}
        <input data-part="hidden_input" type="hidden" name="code" value="${value}" />
      </div>
    </div>
  `;

  const el = document.getElementById("pin") as HTMLElement;
  const inputs = Array.from(el.querySelectorAll<HTMLInputElement>('[data-part="input"]'));
  const hidden = el.querySelector<HTMLInputElement>('[data-part="hidden_input"]')!;
  const view = { isDead: false, liveSocket: {} };

  const changes = { hiddenInput: 0, hiddenChange: 0, complete: 0 };
  const completions: string[] = [];
  el.addEventListener("input", (event) => {
    if (event.target === hidden) changes.hiddenInput += 1;
  });
  el.addEventListener("change", (event) => {
    if (event.target === hidden) changes.hiddenChange += 1;
  });
  el.addEventListener("fl:pin_input:complete", (event) => {
    changes.complete += 1;
    completions.push((event as CustomEvent<{ value: string }>).detail.value);
  });

  hook = new PinInputHook(view as never, el);
  hook.mounted();

  return { el, inputs, hidden, changes, completions };
}

function type(input: HTMLInputElement, value: string) {
  input.value = value;
  input.dispatchEvent(new Event("input", { bubbles: true }));
}

function paste(input: HTMLInputElement, text: string) {
  const event = new Event("paste", { bubbles: true, cancelable: true });
  Object.defineProperty(event, "clipboardData", {
    value: { getData: () => text },
  });
  input.dispatchEvent(event);
}

afterEach(() => {
  hook?.destroyed();
  hook = null;
  document.body.innerHTML = "";
  vi.restoreAllMocks();
});

describe("PinInput hook", () => {
  it("mirrors typed characters into the hidden input and advances focus", () => {
    const { inputs, hidden, changes } = setup();

    type(inputs[0]!, "1");

    expect(inputs[0]!.value).toBe("1");
    expect(hidden.value).toBe("1");
    expect(document.activeElement).toBe(inputs[1]);
    expect(changes.hiddenInput).toBe(1);
    expect(changes.hiddenChange).toBe(1);
    expect(inputs[0]!.hasAttribute("data-filled")).toBe(true);
    expect(inputs[1]!.hasAttribute("data-filled")).toBe(false);
  });

  it("filters characters the type does not allow and keeps focus", () => {
    const { inputs, hidden, changes } = setup({ type: "numeric" });

    type(inputs[0]!, "a");

    expect(inputs[0]!.value).toBe("");
    expect(hidden.value).toBe("");
    expect(document.activeElement).toBe(inputs[0]);
    expect(changes.hiddenInput).toBe(0);
  });

  it("applies a regex pattern", () => {
    const { inputs } = setup({ type: "regex", pattern: "[0-3]" });

    type(inputs[0]!, "4");
    expect(inputs[0]!.value).toBe("");

    type(inputs[0]!, "3");
    expect(inputs[0]!.value).toBe("3");
  });

  it("fills the cells from a multi-character input", () => {
    const { inputs, hidden } = setup();

    type(inputs[0]!, "1234");

    expect(inputs.map((input) => input.value)).toEqual(["1", "2", "3", "4"]);
    expect(hidden.value).toBe("1234");
    expect(document.activeElement).toBe(inputs[3]);
  });

  it("treats a multi-character fill on a later cell as a whole code", () => {
    const { inputs, hidden } = setup();

    // A password manager may choose any one-time-code cell as its target.
    type(inputs[2]!, "9876");

    expect(inputs.map((input) => input.value)).toEqual(["9", "8", "7", "6"]);
    expect(hidden.value).toBe("9876");
    expect(document.activeElement).toBe(inputs[3]);
  });

  it("pastes from the focused cell and overwrites the cells", () => {
    const { inputs, hidden } = setup({ value: "12" });

    paste(inputs[0]!, "9-8");

    expect(inputs.map((input) => input.value)).toEqual(["9", "8", "", ""]);
    expect(hidden.value).toBe("98");
    expect(document.activeElement).toBe(inputs[2]);
  });

  it("clears the focused cell on Backspace and shifts later characters left", () => {
    const { inputs, hidden } = setup({ value: "1234" });
    inputs[1]!.focus();

    inputs[1]!.dispatchEvent(
      new KeyboardEvent("keydown", { key: "Backspace", bubbles: true, cancelable: true }),
    );

    expect(inputs.map((input) => input.value)).toEqual(["1", "3", "4", ""]);
    expect(hidden.value).toBe("134");
    expect(document.activeElement).toBe(inputs[1]);
  });

  it("moves back and clears the previous cell when the focused cell is empty", () => {
    const { inputs } = setup({ value: "12" });
    inputs[2]!.focus();

    inputs[2]!.dispatchEvent(
      new KeyboardEvent("keydown", { key: "Backspace", bubbles: true, cancelable: true }),
    );

    expect(inputs.map((input) => input.value)).toEqual(["1", "", "", ""]);
    expect(document.activeElement).toBe(inputs[1]);
  });

  it("moves focus with the arrow keys and Home/End", () => {
    const { inputs } = setup();

    inputs[0]!.focus();
    inputs[0]!.dispatchEvent(
      new KeyboardEvent("keydown", { key: "ArrowRight", bubbles: true, cancelable: true }),
    );
    expect(document.activeElement).toBe(inputs[1]);

    inputs[1]!.dispatchEvent(
      new KeyboardEvent("keydown", { key: "ArrowLeft", bubbles: true, cancelable: true }),
    );
    expect(document.activeElement).toBe(inputs[0]);

    inputs[0]!.dispatchEvent(
      new KeyboardEvent("keydown", { key: "End", bubbles: true, cancelable: true }),
    );
    expect(document.activeElement).toBe(inputs[3]);

    inputs[3]!.dispatchEvent(
      new KeyboardEvent("keydown", { key: "Home", bubbles: true, cancelable: true }),
    );
    expect(document.activeElement).toBe(inputs[0]);
  });

  it("announces completion once when the last cell is filled", () => {
    const { inputs, completions, changes } = setup();

    type(inputs[0]!, "1");
    type(inputs[1]!, "2");
    type(inputs[2]!, "3");
    expect(changes.complete).toBe(0);

    type(inputs[3]!, "4");
    expect(completions).toEqual(["1234"]);

    // Replacing a character inside a complete code does not fire again.
    type(inputs[2]!, "9");
    expect(completions).toEqual(["1234"]);
  });

  it("redraws the cells when the server patches the hidden value", () => {
    const { inputs, hidden } = setup();

    hidden.value = "9876";
    hook?.updated();

    expect(inputs.map((input) => input.value)).toEqual(["9", "8", "7", "6"]);
    expect(hook?.el.hasAttribute("data-complete")).toBe(true);
  });

  it("keeps the user's cells when a patch arrives while focused", () => {
    const { inputs, hidden } = setup();
    type(inputs[0]!, "1");
    inputs[1]!.focus();

    hidden.value = "";
    hook?.updated();

    expect(inputs.map((input) => input.value)).toEqual(["1", "", "", ""]);
    expect(hidden.value).toBe("1");
  });

  it("blocks submission until a required code is complete", () => {
    const { inputs } = setup({ required: true });
    const first = inputs[0]!;

    expect(first.validationMessage).toBe("Please complete the code.");

    type(inputs[0]!, "1");
    type(inputs[1]!, "2");
    type(inputs[2]!, "3");
    expect(first.validationMessage).toBe("Please complete the code.");

    type(inputs[3]!, "4");
    expect(first.validationMessage).toBe("");
  });

  it("uses the custom required message", () => {
    const { inputs } = setup({ required: true, requiredMessage: "Enter the whole code" });

    expect(inputs[0]!.validationMessage).toBe("Enter the whole code");
  });

  it("ignores input while disabled or read-only", () => {
    for (const options of [{ disabled: true }, { readonly: true }]) {
      const { inputs, hidden, changes } = setup(options);

      type(inputs[0]!, "1");

      expect(hidden.value).toBe("");
      expect(document.activeElement).not.toBe(inputs[1]);
      expect(changes.hiddenInput).toBe(0);
    }
  });
});
