import { afterEach, beforeEach, describe, expect, it, vi, type Mock } from "vitest";
import { dispatchCommand } from "../lib/core";
import { createPositioner } from "../lib/position";
import { Select } from "./select";

vi.mock("../lib/position", () => ({ createPositioner: vi.fn() }));

const create = vi.mocked(createPositioner);

interface SetupOptions {
  multiple?: boolean;
  display?: "text" | "tags";
  max?: number;
  searchThreshold?: number;
  searchMode?: "inline" | "popup";
  searchLabel?: string;
  onSearch?: string;
  creatable?: boolean;
  createMessage?: string;
  onCreate?: string;
  onLoadMore?: string;
  hasMore?: boolean;
  loadingMore?: boolean;
  loadMoreMessage?: string;
  loadingMoreMessage?: string;
  grouped?: boolean;
  searchDebounce?: number;
  loading?: boolean;
  emptyMessage?: string;
  tagOverflow?: "wrap" | "collapse";
  customTags?: boolean;
  customToggle?: boolean;
  searchable?: boolean;
  clearable?: boolean;
  disabled?: boolean;
  selected?: string[];
  onChange?: string;
  onHighlight?: string;
  onClose?: string;
  alignItemWithTrigger?: boolean;
  emptyOptions?: boolean;
}

const mounted: Select[] = [];

interface PositionerMock {
  start: Mock;
  stop: Mock;
  restore: Mock;
}

let positioners: PositionerMock[];

function makePositioner(): PositionerMock {
  const positioner = {
    start: vi.fn(() => Promise.resolve()),
    stop: vi.fn(),
    restore: vi.fn(),
  };

  positioners.push(positioner);

  return positioner;
}

function setup(options: SetupOptions = {}) {
  const {
    multiple = false,
    display = "text",
    max = 0,
    searchThreshold = 0,
    searchMode = "inline",
    searchLabel = "Search options",
    onSearch = "",
    creatable = false,
    createMessage = 'Create "%{query}"',
    onCreate = "",
    onLoadMore = "",
    hasMore = false,
    loadingMore = false,
    loadMoreMessage = "Load more",
    loadingMoreMessage = "Loading more",
    grouped = false,
    searchDebounce = 300,
    loading = false,
    emptyMessage = "No options",
    tagOverflow = "wrap",
    customTags = false,
    customToggle = false,
    searchable = false,
    clearable = true,
    disabled = false,
    selected = ["pt"],
    onChange = "",
    onHighlight = "",
    onClose = "",
    alignItemWithTrigger = false,
    emptyOptions = false,
  } = options;

  const values = JSON.stringify(selected);
  const tags = multiple && display === "tags";
  const maxed = multiple && max > 0 && selected.length >= max;
  const chips = multiple ? `<span data-part="chips"></span>` : "";
  const tagTemplates =
    customTags && tags
      ? `
    <template data-select-tag-template data-value="pt"><span data-test="custom-tag">Portugal!</span></template>
    <template data-select-tag-template data-value="us"><span data-test="custom-tag">United States!</span></template>
    <template data-select-tag-template data-value="aq"><span data-test="custom-tag">Antarctica!</span></template>
  `
      : "";
  const toggleItems = customToggle
    ? `
    <span data-part="toggle_label_item" ${selected.length === 0 ? "data-selected" : ""}>
      <span data-test="toggle-placeholder">Select</span>
    </span>
    <span data-part="toggle_label_item" data-value="pt" ${selected.includes("pt") ? "data-selected" : ""}>
      <span data-test="toggle-pt">Portugal</span>
    </span>
    <span data-part="toggle_label_item" data-value="us" ${selected.includes("us") ? "data-selected" : ""}>
      <span data-test="toggle-us">United States</span>
    </span>
    <span data-part="toggle_label_item" data-value="aq" ${selected.includes("aq") ? "data-selected" : ""}>
      <span data-test="toggle-aq">Antarctica</span>
    </span>
  `
    : "";
  const labels: Record<string, string> = {
    pt: "Portugal",
    us: "United States",
    aq: "Antarctica",
  };
  const displayValue = multiple
    ? display === "tags"
      ? ""
      : selected.map((value) => labels[value] ?? value).join(", ")
    : selected.length > 0
      ? (labels[selected[0] ?? ""] ?? selected[0])
      : "";

  document.body.innerHTML = `
    <form id="form">
      <div
        id="select"
        data-element="select"
        data-part="root"
        data-state="closed"
        data-values='${values}'
        ${selected.length > 0 ? "data-filled" : ""}
        data-name="tags"
        data-form=""
        data-placeholder="Select"
        data-search-placeholder="Search"
        data-remove-label="Remove"
        data-placement="bottom"
        data-align="start"
        data-offset="4"
        data-display="${tags ? "tags" : "text"}"
        data-tag-overflow="${tags ? tagOverflow : "wrap"}"
        data-search-mode="${searchable ? searchMode : "inline"}"
        data-search-threshold="${searchThreshold}"
        ${onSearch ? `data-on-search="${onSearch}"` : ""}
        ${creatable ? "data-creatable" : ""}
        ${onCreate ? `data-on-create="${onCreate}"` : ""}
        ${creatable ? `data-create-message='${createMessage}'` : ""}
        ${onLoadMore ? `data-on-load-more="${onLoadMore}"` : ""}
        ${onLoadMore && hasMore ? "data-has-more" : ""}
        ${onLoadMore && loadingMore ? "data-loading-more" : ""}
        ${onLoadMore ? `data-load-more-message='${loadMoreMessage}'` : ""}
        ${onLoadMore ? `data-loading-more-message='${loadingMoreMessage}'` : ""}
        data-search-debounce="${searchDebounce}"
        ${loading ? "data-loading" : ""}
        data-empty-message="${emptyMessage}"
        ${max > 0 ? `data-max="${max}"` : ""}
        ${maxed ? "data-maxed" : ""}
        ${multiple ? "data-multiple" : ""}
        ${searchable ? "data-searchable" : ""}
        ${clearable ? "data-clearable" : ""}
        ${disabled ? "data-disabled" : ""}
        ${onChange ? `data-on-change="${onChange}"` : ""}
        ${onHighlight ? `data-on-highlight="${onHighlight}"` : ""}
        ${onClose ? `data-on-close="${onClose}"` : ""}
        ${alignItemWithTrigger ? "data-align-item-with-trigger" : ""}
      >
        <label data-part="label" id="select-label" for="select-combobox">Tags</label>
        <div data-part="control" data-field-control>
          <div data-part="trigger">
            ${chips}
            ${toggleItems}
            <input
              data-part="search"
              id="select-combobox"
              type="text"
              role="combobox"
              aria-haspopup="listbox"
              aria-expanded="false"
              aria-controls="select-listbox"
              ${searchable && searchMode === "inline" ? "" : "readonly"}
              ${searchable && searchMode === "inline" ? 'aria-autocomplete="list"' : ""}
              ${disabled ? "disabled" : ""}
              value="${displayValue}"
            />
          </div>
          ${
            clearable
              ? `<button data-part="clear" type="button" aria-label="Clear" ${selected.length === 0 || disabled ? "hidden" : ""} ${disabled ? "disabled" : ""}>×</button>`
              : ""
          }
          <span data-part="indicator"></span>
        </div>
        ${tagTemplates}
        <div data-part="content" data-state="closed" popover="manual" data-side="bottom" data-align="start" ${loading ? "data-loading" : ""}>
          ${
            searchable && searchMode === "popup"
              ? `<div data-part="search_header"><input data-part="popup_search" id="select-popup-search" type="text" role="searchbox" aria-controls="select-listbox" aria-autocomplete="list" aria-label="${searchLabel}" ${disabled ? "disabled" : ""} /></div><div data-part="separator" role="separator"></div>`
              : ""
          }
          <div data-part="listbox" id="select-listbox" role="listbox" ${multiple ? 'aria-multiselectable="true"' : ""} ${loading ? 'aria-busy="true"' : ""}>
            ${grouped ? `<div data-part="group" id="select-group-0" role="group" aria-labelledby="select-group-0-label"><div data-part="group_label" id="select-group-0-label">Countries</div>` : ""}
            <div
              data-part="option"
              id="select-option-0"
              role="option"
              data-value="pt"
              data-label="Portugal"
              data-keywords="lisbon"
              aria-selected="${selected.includes("pt")}"
            >
              <span data-part="option_label">Portugal</span>
            </div>
            <div
              data-part="option"
              id="select-option-1"
              role="option"
              data-value="us"
              data-label="United States"
              data-description="Americas"
              data-keywords="america"
              aria-selected="${selected.includes("us")}"
            >
              <span data-part="option_label">United States</span>
            </div>
            <div
              data-part="option"
              id="select-option-2"
              role="option"
              data-value="aq"
              data-label="Antarctica"
              data-disabled
              aria-disabled="true"
              aria-selected="${selected.includes("aq")}"
            >
              <span data-part="option_label">Antarctica</span>
            </div>
            ${grouped ? "</div>" : ""}
            ${
              creatable
                ? `<div data-part="create_option" id="select-create-option" role="option" aria-selected="false" hidden><span data-part="create_icon" aria-hidden="true"></span><span data-part="create_label"></span></div>`
                : ""
            }
            ${
              onLoadMore
                ? `<div data-part="load_more" id="select-load-more" role="option" aria-selected="false" ${loadingMore ? 'aria-disabled="true" data-loading-more' : ""} ${hasMore || loadingMore ? "" : "hidden"}><span data-part="load_more_icon" aria-hidden="true"><svg data-load-more-chevron></svg><svg data-load-more-spinner></svg></span><span data-part="load_more_label">${loadingMore ? loadingMoreMessage : loadMoreMessage}</span></div>`
                : ""
            }
          </div>
          <div data-part="loading" role="status" aria-live="polite" ${loading ? "" : "hidden"}>
            <svg viewBox="0 0 24 24" aria-hidden="true"></svg>
            <span>Loading options</span>
          </div>
          <div data-part="empty" role="status" aria-live="polite" hidden>No options</div>
        </div>
        ${
          multiple
            ? selected
                .map(
                  (value) =>
                    `<input type="hidden" data-select-value name="tags[]" value="${value}" ${disabled ? "disabled" : ""}>`,
                )
                .join("")
            : `<input type="hidden" data-select-value name="tags" value="${selected[0] ?? ""}" ${disabled ? "disabled" : ""}>`
        }
      </div>
    </form>
    <div id="outside">Outside</div>
  `;

  const el = document.getElementById("select") as HTMLElement;
  const search = document.getElementById("select-combobox") as HTMLInputElement;
  const popupSearch = el.querySelector('[data-part="popup_search"]') as HTMLInputElement | null;
  const content = el.querySelector('[data-part="content"]') as HTMLElement;
  const clear = el.querySelector('[data-part="clear"]') as HTMLButtonElement | null;
  const form = document.getElementById("form") as HTMLFormElement;

  if (emptyOptions) {
    for (const item of el.querySelectorAll('[data-part="option"]')) item.remove();
  }

  const view = {
    isDead: false,
    liveSocket: { transitions: { addAsyncTransition: vi.fn() } },
    pushEvent: vi.fn(),
    pushHookEvent: vi.fn().mockResolvedValue({ reply: null, ref: 1 }),
  };

  const hook = new Select(view as never, el);
  hook.mounted();
  mounted.push(hook);

  return { el, search, popupSearch, content, clear, form, hook, view };
}

const flush = () => new Promise((resolve) => setTimeout(resolve, 20));

function click(element: HTMLElement): void {
  element.dispatchEvent(new MouseEvent("click", { bubbles: true, cancelable: true, detail: 1 }));
}

function key(element: EventTarget, key: string): void {
  element.dispatchEvent(new KeyboardEvent("keydown", { key, bubbles: true, cancelable: true }));
}

function pointer(element: HTMLElement, type: "pointerover" | "pointermove"): void {
  const event = new MouseEvent(type, { bubbles: true, cancelable: true });
  Object.defineProperty(event, "pointerType", { value: "mouse" });
  element.dispatchEvent(event);
}

function type(input: HTMLInputElement, value: string): void {
  input.value = value;
  input.dispatchEvent(new Event("input", { bubbles: true }));
}

function option(el: HTMLElement, value: string): HTMLElement {
  return el.querySelector(`[data-part="option"][data-value="${value}"]`) as HTMLElement;
}

function createOption(el: HTMLElement): HTMLElement {
  return el.querySelector('[data-part="create_option"]') as HTMLElement;
}

function loadMore(el: HTMLElement): HTMLElement {
  return el.querySelector('[data-part="load_more"]') as HTMLElement;
}

function toggleItem(el: HTMLElement, value: string): HTMLElement {
  return el.querySelector(`[data-part="toggle_label_item"][data-value="${value}"]`) as HTMLElement;
}

function hiddenValues(el: HTMLElement): string[] {
  return Array.from(el.querySelectorAll<HTMLInputElement>("input[data-select-value]")).map(
    (input) => input.value,
  );
}

function setWidth(element: Element, width: number): void {
  element.getBoundingClientRect = () =>
    ({
      width,
      height: 22,
      top: 0,
      left: 0,
      right: width,
      bottom: 22,
      x: 0,
      y: 0,
      toJSON: () => ({}),
    }) as DOMRect;
}

function stubResizeObserver(): { trigger: () => void } {
  let callback: ResizeObserverCallback | null = null;

  class MockResizeObserver {
    constructor(next: ResizeObserverCallback) {
      callback = next;
    }

    observe = vi.fn();
    unobserve = vi.fn();
    disconnect = vi.fn();
  }

  vi.stubGlobal("ResizeObserver", MockResizeObserver);

  return { trigger: () => callback?.([], {} as ResizeObserver) };
}

beforeEach(() => {
  positioners = [];
  create.mockReset();
  create.mockImplementation(() => makePositioner() as never);
});

afterEach(() => {
  mounted.splice(0).forEach((hook) => hook.destroyed());
  document.body.innerHTML = "";
  vi.restoreAllMocks();
  vi.unstubAllGlobals();
});

describe("Select hook", () => {
  it("opens on click and positions the listbox against the control", async () => {
    const { el, content, search } = setup();

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    expect(el.dataset.state).toBe("open");
    expect(content.dataset.state).toBe("open");
    expect(content.dataset.popover).toBe("open");
    expect(search.getAttribute("aria-expanded")).toBe("true");
    expect(document.activeElement).toBe(search);
    expect(create).toHaveBeenCalledWith(
      el.querySelector('[data-part="control"]'),
      content,
      expect.objectContaining({ placement: "bottom", align: "start", offset: 4 }),
    );
  });

  it("closes a non-searchable inline select when its input or trigger is clicked", async () => {
    const { el, search } = setup();
    const trigger = el.querySelector('[data-part="trigger"]') as HTMLElement;

    click(search);
    await flush();
    expect(el.dataset.state).toBe("open");

    click(search);
    await flush();
    expect(el.dataset.state).toBe("closed");
    expect(document.activeElement).toBe(search);

    click(trigger);
    await flush();
    expect(el.dataset.state).toBe("open");

    click(trigger);
    await flush();
    expect(el.dataset.state).toBe("closed");
  });

  it("toggles when the chevron indicator is clicked", async () => {
    const { el, search } = setup();
    const indicator = el.querySelector('[data-part="indicator"]') as HTMLElement;

    click(indicator);
    await flush();
    expect(el.dataset.state).toBe("open");
    expect(document.activeElement).toBe(search);

    click(indicator);
    await flush();
    expect(el.dataset.state).toBe("closed");
    expect(document.activeElement).toBe(search);
  });

  it("keeps searchable inline selects open when the input is clicked", async () => {
    const { el, search } = setup({ searchable: true });

    click(search);
    await flush();
    expect(el.dataset.state).toBe("open");

    click(search);
    await flush();
    expect(el.dataset.state).toBe("open");
    expect(document.activeElement).toBe(search);
  });

  it("aligns the selected option over the trigger when opted in", async () => {
    const { el, content } = setup({ alignItemWithTrigger: true, selected: ["us"] });

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    expect(create).toHaveBeenLastCalledWith(
      el.querySelector('[data-part="control"]'),
      content,
      expect.objectContaining({ anchorItem: expect.any(Function) }),
    );

    const options = create.mock.calls.at(-1)![2]!;
    expect(options.anchorItem?.()).toBe(
      option(el, "us").querySelector('[data-part="option_label"]'),
    );
    expect(options.anchorReference?.()).toBe(el.querySelector('[data-part="trigger"]'));
  });

  it("keeps normal positioning when nothing is selected", async () => {
    const { el } = setup({ alignItemWithTrigger: true, selected: [] });

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    expect(create.mock.calls.at(-1)![2]!.anchorItem).toBeUndefined();
  });

  it("does not align the selected option for searchable or multiple selects", async () => {
    for (const options of [
      { alignItemWithTrigger: true, searchable: true },
      { alignItemWithTrigger: true, multiple: true },
    ]) {
      const { el } = setup(options);

      click(el.querySelector('[data-part="trigger"]') as HTMLElement);
      await flush();

      expect(create.mock.calls.at(-1)![2]!.anchorItem).toBeUndefined();
      mounted.splice(0).forEach((hook) => hook.destroyed());
    }
  });

  it("keeps normal positioning while the option list is loading", async () => {
    const { el } = setup({ alignItemWithTrigger: true, selected: ["us"], loading: true });

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    expect(create.mock.calls.at(-1)![2]!.anchorItem).toBeUndefined();
  });

  it("uses normal positioning on touch and when arrow keys target an edge option", async () => {
    const touch = setup({ alignItemWithTrigger: true });
    const trigger = touch.el.querySelector('[data-part="trigger"]') as HTMLElement;
    const down = new MouseEvent("pointerdown", { bubbles: true, cancelable: true });
    Object.defineProperty(down, "pointerType", { value: "touch" });
    trigger.dispatchEvent(down);
    click(trigger);
    await flush();

    expect(create.mock.calls.at(-1)![2]!.anchorItem).toBeUndefined();
    mounted.splice(0).forEach((hook) => hook.destroyed());

    const keyboard = setup({ alignItemWithTrigger: true });
    key(keyboard.search, "ArrowDown");
    await flush();

    expect(create.mock.calls.at(-1)![2]!.anchorItem).toBeUndefined();
  });

  it("does not align the selected option while typeahead opens", async () => {
    const { el, search } = setup({ alignItemWithTrigger: true });

    key(search, "u");
    await flush();

    expect(el.dataset.state).toBe("open");
    expect(create.mock.calls.at(-1)![2]!.anchorItem).toBeUndefined();
  });

  it("closes on Escape and on an outside pointerdown", async () => {
    const { el, content, search } = setup();

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();
    key(search, "Escape");
    await flush();

    expect(el.dataset.state).toBe("closed");
    expect(content.dataset.state).toBe("closed");
    expect(document.activeElement).toBe(search);

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();
    document
      .getElementById("outside")!
      .dispatchEvent(new MouseEvent("pointerdown", { bubbles: true, cancelable: true }));
    document
      .getElementById("outside")!
      .dispatchEvent(new MouseEvent("pointerup", { bubbles: true, cancelable: true }));
    await flush();

    expect(el.dataset.state).toBe("closed");
  });

  it("toggles closed from an external control during the same click", async () => {
    const { el } = setup();
    const outside = document.getElementById("outside")!;

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();
    expect(el.dataset.state).toBe("open");

    outside.dispatchEvent(new MouseEvent("pointerdown", { bubbles: true, cancelable: true }));
    outside.dispatchEvent(new MouseEvent("pointerup", { bubbles: true, cancelable: true }));
    dispatchCommand(el, "select", "toggle");
    await flush();

    expect(el.dataset.state).toBe("closed");
  });

  it("selects a single option, updates the hidden input, and closes", async () => {
    const { el, search, form } = setup();
    const inputEvent = vi.fn();
    form.addEventListener("input", inputEvent);

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    click(option(el, "us"));
    await flush();

    expect(el.dataset.state).toBe("closed");
    expect(hiddenValues(el)).toEqual(["us"]);
    expect(search.value).toBe("United States");
    expect(option(el, "us").getAttribute("aria-selected")).toBe("true");
    expect(option(el, "pt").getAttribute("aria-selected")).toBe("false");
    expect(inputEvent).toHaveBeenCalled();
    expect(document.activeElement).toBe(search);
  });

  it("keeps the leaving popup anchored when a server patch strips inline styles", async () => {
    const { el, content, hook } = setup();

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    const positioner = positioners.at(-1)!;
    click(option(el, "us"));

    // Morphdom drops inline styles the server did not render while the leave animation runs.
    content.removeAttribute("style");
    content.removeAttribute("data-item-aligned");
    hook.updated();

    expect(positioner.restore).toHaveBeenCalled();
    expect(el.dataset.state).toBe("closed");
  });

  it("moves data-selected across custom toggle items", async () => {
    const { el } = setup({ customToggle: true, selected: ["pt"] });

    expect(toggleItem(el, "pt").hasAttribute("data-selected")).toBe(true);
    expect(toggleItem(el, "us").hasAttribute("data-selected")).toBe(false);

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();
    click(option(el, "us"));
    await flush();

    expect(toggleItem(el, "us").hasAttribute("data-selected")).toBe(true);
    expect(toggleItem(el, "pt").hasAttribute("data-selected")).toBe(false);

    expect(
      el.querySelector('[data-part="toggle_label_item"][data-selected]')?.textContent,
    ).toContain("United States");
  });

  it("shows the custom toggle placeholder until a value is selected", async () => {
    const { el } = setup({ customToggle: true, selected: [] });
    const placeholder = el.querySelector(
      '[data-part="toggle_label_item"]:not([data-value])',
    ) as HTMLElement;

    expect(placeholder.hasAttribute("data-selected")).toBe(true);

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();
    click(option(el, "pt"));
    await flush();

    expect(placeholder.hasAttribute("data-selected")).toBe(false);
    expect(toggleItem(el, "pt").hasAttribute("data-selected")).toBe(true);
  });

  it("joins multiple values with commas by default", async () => {
    const { el, search } = setup({ multiple: true, searchable: true });

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    click(option(el, "us"));
    await flush();

    expect(el.dataset.state).toBe("open");
    expect(hiddenValues(el)).toEqual(["pt", "us"]);
    expect(el.querySelectorAll('[data-part="chip"]')).toHaveLength(0);
    expect(search.value).toBe("");
    expect(search.placeholder).toBe("Search");

    key(search, "Escape");
    await flush();

    expect(search.value).toBe("Portugal, United States");
  });

  it("toggles multiple values, keeps the listbox open, and removes tags", async () => {
    const { el, search } = setup({ multiple: true, display: "tags" });

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    click(option(el, "us"));
    await flush();

    expect(el.dataset.state).toBe("open");
    expect(hiddenValues(el)).toEqual(["pt", "us"]);
    expect(el.querySelectorAll('[data-part="chip"]')).toHaveLength(2);
    expect(el.querySelector('[data-part="chip"][data-value="us"]')?.textContent).toContain(
      "United States",
    );
    expect(el.querySelector('[data-part="chip_remove"] svg')).not.toBeNull();

    click(el.querySelector('[data-part="chip_remove"][data-value="pt"]') as HTMLElement);
    await flush();

    expect(hiddenValues(el)).toEqual(["us"]);
    expect(el.querySelectorAll('[data-part="chip"]')).toHaveLength(1);
    expect(document.activeElement).toBe(search);
  });

  it("clones the custom tag template for selected values", async () => {
    const { el } = setup({ multiple: true, display: "tags", customTags: true });

    expect(
      el.querySelector('[data-part="chip"][data-value="pt"] [data-test="custom-tag"]')?.textContent,
    ).toBe("Portugal!");

    click(option(el, "us"));
    await flush();

    expect(
      el.querySelector('[data-part="chip"][data-value="us"] [data-test="custom-tag"]')?.textContent,
    ).toBe("United States!");
  });

  it("collapses overflowing tags into a plus count", async () => {
    const resize = stubResizeObserver();
    const { el, search } = setup({
      multiple: true,
      display: "tags",
      tagOverflow: "collapse",
      selected: ["pt", "us", "aq"],
    });
    const trigger = el.querySelector('[data-part="trigger"]') as HTMLElement;

    setWidth(trigger, 300);
    setWidth(search, 60);

    const chips = Array.from(el.querySelectorAll<HTMLElement>('[data-part="chip"]'));
    const widths = { pt: 80, us: 100, aq: 90 };
    for (const chip of chips)
      setWidth(chip, widths[chip.dataset.value as keyof typeof widths] ?? 0);

    const overflow = el.querySelector('[data-part="chip_overflow"]') as HTMLElement;
    setWidth(overflow, 30);

    resize.trigger();
    await flush();

    expect(overflow.hidden).toBe(false);
    expect(overflow.textContent).toBe("+1");
    expect(overflow.getAttribute("aria-label")).toBe("1 more selected: Antarctica");
    expect(chips[0]?.hidden).toBe(false);
    expect(chips[1]?.hidden).toBe(false);
    expect(chips[2]?.hidden).toBe(true);

    setWidth(trigger, 210);
    resize.trigger();
    await flush();

    expect(overflow.textContent).toBe("+2");
    expect(overflow.getAttribute("aria-label")).toBe("2 more selected: United States, Antarctica");
    expect(chips[0]?.hidden).toBe(false);
    expect(chips[1]?.hidden).toBe(true);
    expect(chips[2]?.hidden).toBe(true);

    setWidth(trigger, 500);
    resize.trigger();
    await flush();

    expect(overflow.hidden).toBe(true);
    expect(chips.every((chip) => !chip.hidden)).toBe(true);
  });

  it("keeps tags visible when tag overflow is wrap", () => {
    const { el } = setup({
      multiple: true,
      display: "tags",
      tagOverflow: "wrap",
      selected: ["pt", "us"],
    });

    expect(el.querySelector('[data-part="chip_overflow"]')).toBeNull();
    expect(
      Array.from(el.querySelectorAll<HTMLElement>('[data-part="chip"]')).every(
        (chip) => !chip.hidden,
      ),
    ).toBe(true);
  });

  it("blocks new selections at max and re-enables options after removal", async () => {
    const { el } = setup({ multiple: true, display: "tags", max: 1, selected: ["pt"] });

    expect(el.hasAttribute("data-maxed")).toBe(true);
    expect(option(el, "us").getAttribute("aria-disabled")).toBe("true");

    click(option(el, "us"));
    await flush();
    expect(hiddenValues(el)).toEqual(["pt"]);

    click(el.querySelector('[data-part="chip_remove"][data-value="pt"]') as HTMLElement);
    await flush();

    expect(hiddenValues(el)).toEqual([]);
    expect(el.hasAttribute("data-maxed")).toBe(false);
    expect(option(el, "us").hasAttribute("aria-disabled")).toBe(false);

    click(option(el, "us"));
    await flush();
    expect(hiddenValues(el)).toEqual(["us"]);
  });

  it("filters searchable options and selects a filtered result", async () => {
    const { el, search } = setup({ searchable: true, selected: [] });

    search.focus();
    type(search, "uni");
    await flush();

    expect(el.dataset.state).toBe("open");
    expect(option(el, "us").hidden).toBe(false);
    expect(option(el, "pt").hidden).toBe(true);
    expect((el.querySelector('[data-part="empty"]') as HTMLElement).hidden).toBe(true);

    click(option(el, "us"));
    await flush();

    expect(hiddenValues(el)).toEqual(["us"]);
    expect(el.dataset.state).toBe("closed");
  });

  it("filters from the popup search without clearing the trigger display", async () => {
    const { el, search, popupSearch } = setup({
      searchable: true,
      searchMode: "popup",
      selected: ["pt"],
    });
    const popup = popupSearch as HTMLInputElement;

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    expect(el.dataset.state).toBe("open");
    expect(document.activeElement).toBe(popup);
    expect(search.value).toBe("Portugal");
    expect(popup.getAttribute("aria-activedescendant")).toBe("select-option-0");

    type(popup, "uni");
    await flush();

    expect(option(el, "pt").hidden).toBe(true);
    expect(option(el, "us").hidden).toBe(false);
    expect(search.value).toBe("Portugal");
    expect(popup.getAttribute("aria-activedescendant")).toBe("select-option-1");

    key(popup, "Enter");
    await flush();

    expect(hiddenValues(el)).toEqual(["us"]);
    expect(el.dataset.state).toBe("closed");
    expect(search.value).toBe("United States");
    expect(document.activeElement).toBe(search);
  });

  it("keeps tags in the trigger while the popup search filters", async () => {
    const { el, search, popupSearch } = setup({
      multiple: true,
      display: "tags",
      searchable: true,
      searchMode: "popup",
      selected: ["pt"],
    });
    const popup = popupSearch as HTMLInputElement;

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    expect(search.value).toBe("");
    expect(el.querySelector('[data-part="chip"][data-value="pt"]')?.textContent).toContain(
      "Portugal",
    );

    type(popup, "us");
    await flush();
    click(option(el, "us"));
    await flush();

    expect(el.dataset.state).toBe("open");
    expect(hiddenValues(el)).toEqual(["pt", "us"]);
    expect(el.querySelectorAll('[data-part="chip"]')).toHaveLength(2);
    expect(search.value).toBe("");
    expect(popup.value).toBe("");
    expect(document.activeElement).toBe(popup);
  });

  it("debounces server search without filtering options locally", async () => {
    const { el, search, hook } = setup({
      searchable: true,
      selected: [],
      onSearch: "search_countries",
      searchDebounce: 1,
    });
    const pushEvent = vi.spyOn(hook, "pushEvent").mockImplementation(async () => {});

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    expect(pushEvent).not.toHaveBeenCalled();

    type(search, "por");
    await flush();

    expect(pushEvent).toHaveBeenCalledWith("search_countries", {
      id: "select",
      query: "por",
      values: [],
    });
    expect(option(el, "pt").hidden).toBe(false);
    expect(option(el, "us").hidden).toBe(false);
  });

  it("sends an empty server query below the search threshold", async () => {
    const { el, search, hook } = setup({
      searchable: true,
      selected: [],
      onSearch: "search_countries",
      searchDebounce: 1,
      searchThreshold: 3,
    });
    const pushEvent = vi.spyOn(hook, "pushEvent").mockImplementation(async () => {});

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    type(search, "un");
    await flush();
    expect(pushEvent).not.toHaveBeenCalled();

    type(search, "uni");
    await flush();
    expect(pushEvent).toHaveBeenLastCalledWith("search_countries", {
      id: "select",
      query: "uni",
      values: [],
    });

    type(search, "un");
    await flush();
    expect(pushEvent).toHaveBeenLastCalledWith("search_countries", {
      id: "select",
      query: "",
      values: [],
    });
  });

  it("reflects the server loading state and hides the empty message", async () => {
    const { el, hook } = setup({
      searchable: true,
      selected: [],
      onSearch: "search_countries",
      loading: true,
    });
    const listbox = el.querySelector('[data-part="listbox"]') as HTMLElement;
    const loading = el.querySelector('[data-part="loading"]') as HTMLElement;
    const empty = el.querySelector('[data-part="empty"]') as HTMLElement;

    hook.updated();
    await flush();

    expect(el.hasAttribute("data-loading")).toBe(true);
    expect(el.querySelector('[data-part="content"]')?.hasAttribute("data-loading")).toBe(true);
    expect(listbox.getAttribute("aria-busy")).toBe("true");
    expect(loading.hidden).toBe(false);
    expect(empty.hidden).toBe(true);

    el.removeAttribute("data-loading");
    loading.hidden = false;
    hook.updated();
    await flush();

    expect(listbox.hasAttribute("aria-busy")).toBe(false);
    expect(loading.hidden).toBe(true);
  });

  it("interpolates the empty message with the current query", async () => {
    const { el, search, hook } = setup({
      searchable: true,
      selected: [],
      onSearch: "search_countries",
      searchDebounce: 1,
      emptyMessage: "No countries found for %{query}.",
    });

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    type(search, "zzz");
    await flush();

    for (const option of Array.from(el.querySelectorAll('[data-part="option"]'))) option.remove();
    hook.updated();
    await flush();

    const empty = el.querySelector('[data-part="empty"]') as HTMLElement;
    expect(empty.textContent).toBe("No countries found for zzz.");
    expect(empty.hidden).toBe(false);
  });

  it("highlights the first option after a server search update", async () => {
    const { el, search, hook } = setup({
      searchable: true,
      selected: [],
      onSearch: "search_countries",
      searchDebounce: 1,
    });

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    type(search, "us");
    await flush();

    expect(option(el, "pt").hasAttribute("data-active")).toBe(false);

    hook.updated();
    await flush();

    expect(option(el, "pt").hasAttribute("data-active")).toBe(true);
  });

  it("flushes a pending server search when closing", async () => {
    const { el, search, hook } = setup({
      searchable: true,
      selected: [],
      onSearch: "search_countries",
      searchDebounce: 100,
    });
    const pushEvent = vi.spyOn(hook, "pushEvent").mockImplementation(async () => {});

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    type(search, "por");
    key(search, "Escape");
    await flush();

    expect(pushEvent).toHaveBeenCalledWith("search_countries", {
      id: "select",
      query: "por",
      values: [],
    });
  });

  it("preserves a server search query across close and reopen", async () => {
    const { el, search } = setup({
      searchable: true,
      selected: ["pt"],
      onSearch: "search_countries",
      searchDebounce: 1,
    });

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();
    type(search, "us");
    await flush();

    key(search, "Escape");
    await flush();

    expect(search.value).toBe("Portugal");

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    expect(search.value).toBe("us");
  });

  it("resets the server query after a multiple selection", async () => {
    const { el, search, hook } = setup({
      multiple: true,
      searchable: true,
      selected: ["pt"],
      onSearch: "search_countries",
      searchDebounce: 1,
    });
    const pushEvent = vi.spyOn(hook, "pushEvent").mockImplementation(async () => {});

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    type(search, "us");
    await flush();

    click(option(el, "us"));
    await flush();

    expect(pushEvent).toHaveBeenLastCalledWith("search_countries", {
      id: "select",
      query: "",
      values: ["pt", "us"],
    });
  });

  it("filters on the option description", async () => {
    const { el, search } = setup({ searchable: true, selected: [] });

    search.focus();
    type(search, "americas");
    await flush();

    expect(option(el, "us").hidden).toBe(false);
    expect(option(el, "pt").hidden).toBe(true);
  });

  it("waits for the search threshold before filtering", async () => {
    const { el, search } = setup({ searchable: true, selected: [], searchThreshold: 3 });

    search.focus();
    type(search, "un");
    await flush();

    expect(option(el, "pt").hidden).toBe(false);
    expect(option(el, "us").hidden).toBe(false);

    type(search, "uni");
    await flush();

    expect(option(el, "pt").hidden).toBe(true);
    expect(option(el, "us").hidden).toBe(false);
  });

  it("shows the empty state when no option matches", async () => {
    const { el, search } = setup({ searchable: true, selected: [] });

    search.focus();
    type(search, "zzz");
    await flush();

    expect((el.querySelector('[data-part="empty"]') as HTMLElement).hidden).toBe(false);
    expect(el.querySelector('[data-part="content"]')?.hasAttribute("data-empty")).toBe(true);
  });

  it("keeps the empty state while closing an empty select", async () => {
    const { el, content } = setup({ emptyOptions: true, selected: [] });
    const empty = el.querySelector('[data-part="empty"]') as HTMLElement;
    const trigger = el.querySelector('[data-part="trigger"]') as HTMLElement;

    expect(content.hasAttribute("data-empty")).toBe(true);
    expect(empty.hidden).toBe(false);

    click(trigger);
    await flush();
    expect(el.dataset.state).toBe("open");

    click(trigger);
    await flush();

    expect(el.dataset.state).toBe("closed");
    expect(content.dataset.state).toBe("closed");
    expect(content.hasAttribute("data-empty")).toBe(true);
    expect(empty.hidden).toBe(false);
  });

  it("shows the create row only when the query has no exact option match", async () => {
    const { el, search, content } = setup({ searchable: true, selected: [], creatable: true });
    const create = createOption(el);

    search.focus();
    type(search, "zzz");
    await flush();

    expect(create.hidden).toBe(false);
    expect(create.dataset.value).toBe("zzz");
    expect(create.textContent).toBe('Create "zzz"');
    expect(content.hasAttribute("data-empty")).toBe(false);

    type(search, "port");
    await flush();

    expect(create.hidden).toBe(false);

    type(search, "Portugal");
    await flush();

    expect(create.hidden).toBe(true);

    type(search, "US");
    await flush();

    expect(create.hidden).toBe(true);

    type(search, "");
    await flush();

    expect(create.hidden).toBe(true);
  });

  it("creates a new multiple value inline and notifies the server", async () => {
    const { el, search, hook } = setup({
      multiple: true,
      display: "tags",
      searchable: true,
      selected: ["pt"],
      creatable: true,
      onCreate: "create_tag",
    });
    const pushEvent = vi.spyOn(hook, "pushEvent").mockImplementation(async () => {});

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    type(search, "Canada");
    await flush();
    click(createOption(el));
    await flush();

    expect(el.dataset.state).toBe("open");
    expect(hiddenValues(el)).toEqual(["pt", "Canada"]);
    expect(el.querySelectorAll('[data-part="chip"]')).toHaveLength(2);
    expect(el.querySelector('[data-part="chip"][data-value="Canada"]')?.textContent).toContain(
      "Canada",
    );
    expect(createOption(el).hidden).toBe(true);
    expect(search.value).toBe("");

    const created = option(el, "Canada");
    expect(created).not.toBeNull();
    expect(created.hasAttribute("data-created-option")).toBe(true);
    expect(created.getAttribute("aria-selected")).toBe("true");
    expect(created.hidden).toBe(false);

    expect(pushEvent).toHaveBeenCalledWith("create_tag", {
      id: "select",
      value: "Canada",
      values: ["pt", "Canada"],
    });
  });

  it("keeps a created option in the list after reopening", async () => {
    const { el, search } = setup({ searchable: true, selected: [], creatable: true });

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    type(search, "Atlantis");
    await flush();
    key(search, "Enter");
    await flush();

    expect(el.dataset.state).toBe("closed");
    expect(option(el, "Atlantis").getAttribute("aria-selected")).toBe("true");

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    const created = option(el, "Atlantis");
    expect(created).not.toBeNull();
    expect(created.hasAttribute("data-created-option")).toBe(true);
    expect(created.hidden).toBe(false);
    expect(created.getAttribute("aria-selected")).toBe("true");
  });

  it("replaces a created option when the server adds the same value", async () => {
    const { el, hook, search } = setup({ searchable: true, selected: [], creatable: true });

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    type(search, "Atlantis");
    await flush();
    key(search, "Enter");
    await flush();

    expect(option(el, "Atlantis").hasAttribute("data-created-option")).toBe(true);

    const listbox = el.querySelector('[data-part="listbox"]') as HTMLElement;
    const create = createOption(el);
    const real = document.createElement("div");
    real.setAttribute("data-part", "option");
    real.setAttribute("role", "option");
    real.id = "select-option-3";
    real.dataset.value = "Atlantis";
    real.dataset.label = "Atlantis";
    real.innerHTML = '<span data-part="option_label">Atlantis</span>';
    listbox.insertBefore(real, create);

    hook.updated();
    await flush();

    const matches = el.querySelectorAll('[data-part="option"][data-value="Atlantis"]');
    expect(matches).toHaveLength(1);
    expect((matches[0] as HTMLElement).hasAttribute("data-created-option")).toBe(false);
    expect((matches[0] as HTMLElement).getAttribute("aria-selected")).toBe("true");
  });

  it("creates from the popup search field", async () => {
    const { el, popupSearch } = setup({
      multiple: true,
      display: "tags",
      searchable: true,
      searchMode: "popup",
      selected: ["pt"],
      creatable: true,
    });
    const popup = popupSearch as HTMLInputElement;

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    type(popup, "Iceland");
    await flush();

    expect(createOption(el).hidden).toBe(false);

    click(createOption(el));
    await flush();

    expect(hiddenValues(el)).toEqual(["pt", "Iceland"]);
    expect(popup.value).toBe("");
    expect(document.activeElement).toBe(popup);
  });

  it("creates a single value from the keyboard and keeps the raw label", async () => {
    const { el, search } = setup({ searchable: true, selected: [], creatable: true });

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    type(search, "Atlantis");
    await flush();

    key(search, "Enter");
    await flush();

    expect(el.dataset.state).toBe("closed");
    expect(hiddenValues(el)).toEqual(["Atlantis"]);
    expect(search.value).toBe("Atlantis");
  });

  it("does not offer creation at max or while loading", async () => {
    const maxed = setup({
      multiple: true,
      display: "tags",
      searchable: true,
      selected: ["pt"],
      max: 1,
      creatable: true,
    });

    click(maxed.el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();
    type(maxed.search, "Canada");
    await flush();

    expect(createOption(maxed.el).hidden).toBe(true);

    const loading = setup({ searchable: true, selected: [], creatable: true, loading: true });

    click(loading.el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();
    type(loading.search, "Canada");
    await flush();

    expect(createOption(loading.el).hidden).toBe(true);
  });

  it("moves the active option with the keyboard and selects it", async () => {
    const { el, search } = setup();

    key(search, "ArrowDown");
    await flush();

    expect(el.dataset.state).toBe("open");
    expect(option(el, "pt").hasAttribute("data-active")).toBe(true);
    expect(search.getAttribute("aria-activedescendant")).toBe("select-option-0");

    key(search, "ArrowDown");
    expect(option(el, "us").hasAttribute("data-active")).toBe(true);
    expect(search.getAttribute("aria-activedescendant")).toBe("select-option-1");

    key(search, "Enter");
    await flush();

    expect(hiddenValues(el)).toEqual(["us"]);
    expect(el.dataset.state).toBe("closed");
  });

  it("keeps a single active option across pointer and keyboard input", async () => {
    const { el, search } = setup();

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    pointer(option(el, "us"), "pointerover");
    expect(option(el, "us").hasAttribute("data-active")).toBe(true);

    key(search, "ArrowDown");
    expect(option(el, "pt").hasAttribute("data-active")).toBe(true);
    expect(option(el, "us").hasAttribute("data-active")).toBe(false);

    pointer(option(el, "us"), "pointermove");
    expect(option(el, "us").hasAttribute("data-active")).toBe(true);
    expect(option(el, "pt").hasAttribute("data-active")).toBe(false);
  });

  it("skips disabled options and supports Home and End", async () => {
    const { el, search } = setup();

    key(search, "ArrowDown");
    await flush();

    key(search, "End");
    expect(option(el, "us").hasAttribute("data-active")).toBe(true);

    key(search, "ArrowDown");
    expect(option(el, "pt").hasAttribute("data-active")).toBe(true);

    key(search, "Home");
    expect(option(el, "pt").hasAttribute("data-active")).toBe(true);
  });

  it("clears the selection", async () => {
    const { el, clear, search } = setup({ clearable: true });

    click(clear as HTMLElement);
    await flush();

    expect(hiddenValues(el)).toEqual([""]);
    expect(el.hasAttribute("data-filled")).toBe(false);
    expect((clear as HTMLElement).hasAttribute("hidden")).toBe(true);
    expect(document.activeElement).toBe(search);
  });

  it("removes the last tag with Backspace in an empty multiple input", async () => {
    const { el, search } = setup({ multiple: true, display: "tags", selected: ["pt", "us"] });

    search.focus();
    key(search, "Backspace");
    await flush();

    expect(hiddenValues(el)).toEqual(["pt"]);
    expect(el.querySelectorAll('[data-part="chip"]')).toHaveLength(1);
  });

  it("keeps comma-separated values when Backspace is pressed", async () => {
    const { el, search } = setup({ multiple: true, selected: ["pt", "us"] });

    search.focus();
    key(search, "Backspace");
    await flush();

    expect(hiddenValues(el)).toEqual(["pt", "us"]);
  });

  it("runs typeahead on a non-searchable select", async () => {
    const { el, search } = setup();

    search.focus();
    key(search, "u");
    await flush();

    expect(el.dataset.state).toBe("open");
    expect(option(el, "us").hasAttribute("data-active")).toBe(true);

    key(search, "Enter");
    await flush();

    expect(hiddenValues(el)).toEqual(["us"]);
  });

  it("collapses the text selection when a read-only trigger is focused", () => {
    const { search } = setup();

    search.setSelectionRange(0, search.value.length);
    search.dispatchEvent(new FocusEvent("focusin", { bubbles: true }));

    expect(search.selectionStart).toBe(0);
    expect(search.selectionEnd).toBe(0);
  });

  it("pushes the configured change event", async () => {
    const { el, hook } = setup({ onChange: "select_changed" });
    const pushEvent = vi.spyOn(hook, "pushEvent").mockImplementation(async () => {});

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();
    click(option(el, "us"));
    await flush();

    expect(pushEvent).toHaveBeenCalledWith("select_changed", {
      id: "select",
      value: "us",
      values: ["us"],
    });
  });

  it("pushes on_highlight for pointer and keyboard movement without selecting", async () => {
    const { el, search, hook } = setup({ onHighlight: "select_highlighted" });
    const pushEvent = vi.spyOn(hook, "pushEvent").mockImplementation(async () => {});

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    expect(pushEvent).not.toHaveBeenCalled();

    pointer(option(el, "us"), "pointerover");
    pointer(option(el, "us"), "pointermove");

    expect(pushEvent).toHaveBeenCalledTimes(1);
    expect(pushEvent).toHaveBeenCalledWith("select_highlighted", {
      id: "select",
      value: "us",
      values: ["pt"],
    });

    key(search, "ArrowDown");

    expect(pushEvent).toHaveBeenLastCalledWith("select_highlighted", {
      id: "select",
      value: "pt",
      values: ["pt"],
    });
    expect(hiddenValues(el)).toEqual(["pt"]);
    expect(el.dataset.values).toBe('["pt"]');
  });

  it("dispatches client highlight events without a configured callback", async () => {
    const { el, search } = setup();
    const highlights: unknown[] = [];

    el.addEventListener("fl:select:highlight", (event) => {
      highlights.push((event as CustomEvent).detail);
    });

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    expect(highlights).toEqual([]);

    pointer(option(el, "us"), "pointerover");
    expect(highlights).toEqual([{ id: "select", value: "us", values: ["pt"] }]);

    key(search, "ArrowDown");
    expect(highlights).toEqual([
      { id: "select", value: "us", values: ["pt"] },
      { id: "select", value: "pt", values: ["pt"] },
    ]);
  });

  it("dispatches client close events without a configured callback", async () => {
    const { el, search } = setup();
    const closes: unknown[] = [];

    el.addEventListener("fl:select:close", (event) => {
      closes.push((event as CustomEvent).detail);
    });

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();
    key(search, "Escape");

    expect(closes).toEqual([{ id: "select", value: "pt", values: ["pt"] }]);
  });

  it("dispatches client change before client close when an option is selected", async () => {
    const { el } = setup();
    const events: string[] = [];

    el.addEventListener("fl:select:change", (event) => {
      events.push(`change:${(event as CustomEvent).detail.value}`);
    });
    el.addEventListener("fl:select:close", (event) => {
      events.push(`close:${(event as CustomEvent).detail.value}`);
    });

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();
    click(option(el, "us"));

    expect(events).toEqual(["change:us", "close:us"]);
  });

  it("clears the highlight value when an action row becomes active", async () => {
    const { el, hook } = setup({
      onHighlight: "select_highlighted",
      onLoadMore: "load_more",
      hasMore: true,
    });
    const pushEvent = vi.spyOn(hook, "pushEvent").mockImplementation(async () => {});

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    pointer(option(el, "us"), "pointerover");
    pointer(loadMore(el), "pointerover");

    expect(pushEvent).toHaveBeenLastCalledWith("select_highlighted", {
      id: "select",
      value: null,
      values: ["pt"],
    });
  });

  it("clears the highlight value when filtering removes the active option", async () => {
    const { el, search, hook } = setup({
      onHighlight: "select_highlighted",
      searchable: true,
      selected: [],
    });
    const pushEvent = vi.spyOn(hook, "pushEvent").mockImplementation(async () => {});

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();
    type(search, "zzz");
    await flush();

    expect(pushEvent).toHaveBeenLastCalledWith("select_highlighted", {
      id: "select",
      value: null,
      values: [],
    });
  });

  it("pushes on_close for every close, after on_change when a selection closes it", async () => {
    const { el, search, hook } = setup({
      onChange: "select_changed",
      onClose: "select_closed",
    });
    const pushEvent = vi.spyOn(hook, "pushEvent").mockImplementation(async () => {});

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();
    key(search, "Escape");

    expect(pushEvent.mock.calls).toEqual([
      ["select_closed", { id: "select", value: "pt", values: ["pt"] }],
    ]);

    pushEvent.mockClear();
    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();
    click(option(el, "us"));

    expect(pushEvent.mock.calls.map(([event]) => event)).toEqual([
      "select_changed",
      "select_closed",
    ]);
    expect(pushEvent).toHaveBeenLastCalledWith("select_closed", {
      id: "select",
      value: "us",
      values: ["us"],
    });
  });

  it("does not push on_close when a close command opts out of notifications", async () => {
    const { el, hook } = setup({ onClose: "select_closed" });
    const pushEvent = vi.spyOn(hook, "pushEvent").mockImplementation(async () => {});
    const close = vi.fn();
    el.addEventListener("fl:select:close", close);

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();
    pushEvent.mockClear();

    dispatchCommand(el, "select", "close", {}, { notify: false });
    await flush();

    expect(el.dataset.state).toBe("closed");
    expect(pushEvent).not.toHaveBeenCalled();
    expect(close).toHaveBeenCalledTimes(1);
  });

  it("hides an option group when filtering removes all of its options", async () => {
    const { el, search } = setup({ grouped: true, searchable: true });
    const group = el.querySelector('[data-part="group"]') as HTMLElement;

    type(search, "portugal");
    await flush();

    expect(group.hidden).toBe(false);
    expect(option(el, "pt").hidden).toBe(false);

    type(search, "zzz");
    await flush();

    expect(group.hidden).toBe(true);
  });

  it("requests the next page from the load-more row once", async () => {
    const { el, hook } = setup({ onLoadMore: "load_more_countries", hasMore: true });
    const pushEvent = vi.spyOn(hook, "pushEvent").mockImplementation(async () => {});
    const row = loadMore(el);

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();
    click(row);
    await flush();
    click(row);

    expect(pushEvent).toHaveBeenCalledTimes(1);
    expect(pushEvent).toHaveBeenCalledWith("load_more_countries", {
      id: "select",
      query: "",
      values: ["pt"],
    });
  });

  it("keeps the load-more row visible on an open searchable select with no query", async () => {
    const { el, search } = setup({
      searchable: true,
      onLoadMore: "load_more_countries",
      hasMore: true,
    });

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    expect(loadMore(el).hidden).toBe(false);

    type(search, "po");
    await flush();

    expect(loadMore(el).hidden).toBe(true);
  });

  it("requests the next page when the listbox nears its end", async () => {
    const { el, hook } = setup({ onLoadMore: "load_more_countries", hasMore: true });
    const pushEvent = vi.spyOn(hook, "pushEvent").mockImplementation(async () => {});
    const listbox = el.querySelector('[data-part="listbox"]') as HTMLElement;

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    Object.defineProperty(listbox, "scrollHeight", { configurable: true, value: 1000 });
    Object.defineProperty(listbox, "clientHeight", { configurable: true, value: 200 });
    listbox.scrollTop = 780;
    listbox.dispatchEvent(new Event("scroll"));

    expect(pushEvent).toHaveBeenCalledWith("load_more_countries", {
      id: "select",
      query: "",
      values: ["pt"],
    });
  });

  it("does not request another page while one is loading", async () => {
    const { el, hook } = setup({
      onLoadMore: "load_more_countries",
      hasMore: true,
      loadingMore: true,
    });
    const pushEvent = vi.spyOn(hook, "pushEvent").mockImplementation(async () => {});
    const row = loadMore(el);

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();
    click(row);

    expect(pushEvent).not.toHaveBeenCalled();
    expect(row.getAttribute("aria-disabled")).toBe("true");
  });

  it("reconciles server values on update", async () => {
    const { el, search, hook } = setup();

    el.dataset.values = '["us"]';
    hook.updated();
    await flush();

    expect(hiddenValues(el)).toEqual(["us"]);
    expect(search.value).toBe("United States");
    expect(option(el, "us").getAttribute("aria-selected")).toBe("true");
  });

  it("keeps a local selection across an unrelated server update", async () => {
    const { el, hook } = setup();

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();
    click(option(el, "us"));
    await flush();

    expect(hiddenValues(el)).toEqual(["us"]);

    // The server still renders its original value while patching an unrelated part.
    hook.updated();
    await flush();

    expect(hiddenValues(el)).toEqual(["us"]);
    expect(el.dataset.values).toBe('["pt"]');
  });

  it("ignores interaction while disabled", async () => {
    const { el } = setup({ disabled: true });

    click(el.querySelector('[data-part="trigger"]') as HTMLElement);
    await flush();

    expect(el.dataset.state).toBe("closed");
  });
});
