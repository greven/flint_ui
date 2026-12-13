import { afterEach, describe, expect, it, vi } from "vitest";
import { ToggleGroup } from "./toggle_group";

interface ItemOptions {
  value: string;
  disabled?: boolean;
  on?: boolean;
}

interface SetupOptions {
  multiple?: boolean;
  value?: string;
  values?: string[];
  orientation?: "horizontal" | "vertical";
  loop?: boolean;
  disabled?: boolean;
  name?: string;
  onChange?: string;
  items?: ItemOptions[];
}

const mounted: ToggleGroup[] = [];

function setup(options: SetupOptions = {}) {
  const {
    multiple = false,
    value = "a",
    values = [],
    orientation = "horizontal",
    loop = true,
    disabled = false,
    name = "choice",
    onChange,
    items = [
      { value: "a", on: multiple ? values.includes("a") : value === "a" },
      { value: "b", on: multiple ? values.includes("b") : value === "b" },
      { value: "c", on: multiple ? values.includes("c") : value === "c" },
    ],
  } = options;

  const rootValue = multiple
    ? `data-multiple data-values='${JSON.stringify(values)}'`
    : `data-value="${value}"`;
  const formName = multiple && name ? `${name}[]` : name;

  document.body.innerHTML = `
    <div
      id="group"
      data-element="toggle_group"
      data-part="root"
      ${rootValue}
      data-orientation="${orientation}"
      data-loop="${loop}"
      ${disabled ? "data-disabled" : ""}
      ${formName ? `data-name="${formName}"` : ""}
      ${onChange ? `data-on-change="${onChange}"` : ""}
    >
      ${items
        .map(
          (item) => `
        <button
          type="button"
          data-part="item"
          data-toggle-group-item
          data-value="${item.value}"
          data-state="${item.on ? "on" : "off"}"
          ${item.disabled ? "disabled data-disabled" : ""}
          ${multiple ? `aria-pressed="${item.on}"` : `role="radio" aria-checked="${item.on}"`}
          tabindex="${item.on ? "0" : "-1"}"
        >${item.value}</button>
      `,
        )
        .join("")}
      ${
        name
          ? multiple
            ? values
                .map(
                  (item) =>
                    `<input data-toggle-group-input type="hidden" name="${formName}" value="${item}" />`,
                )
                .join("")
            : `<input data-toggle-group-input type="hidden" name="${name}" value="${value}" />`
          : ""
      }
    </div>
  `;

  const el = document.getElementById("group") as HTMLElement;
  const view = {
    isDead: false,
    liveSocket: { transitions: { addAsyncTransition: vi.fn() } },
    pushHookEvent: vi.fn(() => Promise.resolve({ reply: null, ref: 0 })),
  };

  const hook = new ToggleGroup(view as never, el);
  hook.mounted();
  mounted.push(hook);

  return { el, hook, view };
}

function item(el: HTMLElement, value: string): HTMLElement {
  return el.querySelector(`[data-toggle-group-item][data-value="${value}"]`) as HTMLElement;
}

function inputs(el: HTMLElement): HTMLInputElement[] {
  return Array.from(el.querySelectorAll<HTMLInputElement>("[data-toggle-group-input]"));
}

function state(el: HTMLElement, value: string): string | null {
  return item(el, value).getAttribute("data-state");
}

function press(el: HTMLElement, value: string): MouseEvent {
  const event = new MouseEvent("click", { bubbles: true, cancelable: true });
  item(el, value).dispatchEvent(event);
  return event;
}

afterEach(() => {
  for (const hook of mounted.splice(0)) hook.destroyed();
  document.body.innerHTML = "";
  vi.restoreAllMocks();
});

describe("ToggleGroup hook", () => {
  it("reflects the server selection and mirrors it into one hidden input", () => {
    const { el } = setup();

    expect(state(el, "a")).toBe("on");
    expect(item(el, "a").getAttribute("aria-checked")).toBe("true");
    expect(item(el, "a").getAttribute("tabindex")).toBe("0");
    expect(item(el, "b").getAttribute("tabindex")).toBe("-1");

    expect(inputs(el)).toHaveLength(1);
    expect(inputs(el)[0]!.name).toBe("choice");
    expect(inputs(el)[0]!.value).toBe("a");
  });

  it("selects one option on click, updates ARIA, and pushes the change", () => {
    const { el, view } = setup({ onChange: "choice_changed" });
    const change = vi.fn();
    el.addEventListener("fl:toggle-group:change", change);

    press(el, "b");

    expect(state(el, "a")).toBe("off");
    expect(state(el, "b")).toBe("on");
    expect(item(el, "b").getAttribute("aria-checked")).toBe("true");
    expect(item(el, "b").getAttribute("tabindex")).toBe("0");
    expect(item(el, "a").getAttribute("tabindex")).toBe("-1");
    expect(inputs(el)[0]!.value).toBe("b");
    expect(change).toHaveBeenCalledTimes(1);
    expect(change.mock.calls[0]![0].detail).toEqual({
      id: "group",
      value: "b",
      previous: "a",
    });
    expect(view.pushHookEvent).toHaveBeenCalledWith(el, null, "choice_changed", {
      id: "group",
      value: "b",
    });
  });

  it("does not deselect or push when the selected single option is clicked", () => {
    const { el, view } = setup();

    press(el, "a");

    expect(state(el, "a")).toBe("on");
    expect(view.pushHookEvent).not.toHaveBeenCalled();
  });

  it("toggles several options and mirrors them as name[] inputs", () => {
    const { el, view } = setup({
      multiple: true,
      values: ["a", "b"],
      name: "format",
      onChange: "format_changed",
    });

    expect(inputs(el).map((input) => input.name)).toEqual(["format[]", "format[]"]);
    expect(inputs(el).map((input) => input.value)).toEqual(["a", "b"]);

    press(el, "c");
    expect(item(el, "c").getAttribute("aria-pressed")).toBe("true");
    expect(inputs(el).map((input) => input.value)).toEqual(["a", "b", "c"]);

    press(el, "a");
    expect(item(el, "a").getAttribute("aria-pressed")).toBe("false");
    expect(inputs(el).map((input) => input.value)).toEqual(["b", "c"]);

    expect(view.pushHookEvent).toHaveBeenLastCalledWith(el, null, "format_changed", {
      id: "group",
      value: ["b", "c"],
    });
  });

  it("moves focus and selects with the arrow keys in single mode", () => {
    const { el, view } = setup({ onChange: "choice_changed" });
    item(el, "a").focus();

    item(el, "a").dispatchEvent(new KeyboardEvent("keydown", { key: "ArrowRight", bubbles: true }));

    expect(state(el, "b")).toBe("on");
    expect(item(el, "b").getAttribute("tabindex")).toBe("0");
    expect(document.activeElement).toBe(item(el, "b"));
    expect(view.pushHookEvent).toHaveBeenCalledWith(el, null, "choice_changed", {
      id: "group",
      value: "b",
    });
  });

  it("moves focus without selecting with the arrow keys in multiple mode", () => {
    const { el, view } = setup({ multiple: true, values: ["a"] });
    item(el, "a").focus();

    item(el, "a").dispatchEvent(new KeyboardEvent("keydown", { key: "ArrowRight", bubbles: true }));

    expect(state(el, "a")).toBe("on");
    expect(state(el, "b")).toBe("off");
    expect(document.activeElement).toBe(item(el, "b"));
    expect(item(el, "b").getAttribute("tabindex")).toBe("0");
    expect(view.pushHookEvent).not.toHaveBeenCalled();
  });

  it("wraps with the arrow keys and clamps when loop is false", () => {
    const wrapped = setup();
    item(wrapped.el, "c").focus();
    item(wrapped.el, "c").dispatchEvent(
      new KeyboardEvent("keydown", { key: "ArrowRight", bubbles: true }),
    );
    expect(state(wrapped.el, "a")).toBe("on");

    const clamped = setup({ loop: false });
    item(clamped.el, "c").focus();
    item(clamped.el, "c").dispatchEvent(
      new KeyboardEvent("keydown", { key: "ArrowRight", bubbles: true }),
    );
    expect(state(clamped.el, "c")).toBe("on");
  });

  it("uses the vertical axis and Home/End", () => {
    const { el } = setup({ orientation: "vertical" });
    item(el, "a").focus();

    item(el, "a").dispatchEvent(new KeyboardEvent("keydown", { key: "ArrowDown", bubbles: true }));
    expect(state(el, "b")).toBe("on");

    item(el, "b").dispatchEvent(new KeyboardEvent("keydown", { key: "End", bubbles: true }));
    expect(state(el, "c")).toBe("on");

    item(el, "c").dispatchEvent(new KeyboardEvent("keydown", { key: "Home", bubbles: true }));
    expect(state(el, "a")).toBe("on");
  });

  it("skips disabled options", () => {
    const { el } = setup({
      items: [{ value: "a", on: true }, { value: "b", disabled: true }, { value: "c" }],
    });

    item(el, "a").focus();
    item(el, "a").dispatchEvent(new KeyboardEvent("keydown", { key: "ArrowRight", bubbles: true }));

    expect(state(el, "c")).toBe("on");
    expect(document.activeElement).toBe(item(el, "c"));
  });

  it("ignores clicks while disabled", () => {
    const { el, view } = setup({ disabled: true, onChange: "choice_changed" });

    const event = press(el, "b");

    expect(event.defaultPrevented).toBe(true);
    expect(state(el, "a")).toBe("on");
    expect(view.pushHookEvent).not.toHaveBeenCalled();
  });

  it("applies a changed server value and keeps a local selection across a patch", () => {
    const { el, hook } = setup();

    press(el, "b");
    hook.updated();
    expect(state(el, "b")).toBe("on");

    el.setAttribute("data-value", "c");
    hook.updated();
    expect(state(el, "c")).toBe("on");
    expect(state(el, "b")).toBe("off");
  });

  it("does not create hidden inputs without a name", () => {
    const { el } = setup({ name: "" });

    expect(inputs(el)).toHaveLength(0);
  });
});
