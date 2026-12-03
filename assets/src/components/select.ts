import { FlintHook } from "../lib/core";
import { createPositioner, type Align, type Positioner, type Side } from "../lib/position";
import { awaitAnimationsPromise } from "../lib/util";

enum Events {
  Open = "fl:select:open",
  Close = "fl:select:close",
  Toggle = "fl:select:toggle",
  Change = "fl:select:change",
}

type SelectState = "open" | "closed";
type ActiveTarget = "first" | "last" | "selected";
type SelectionDisplay = "text" | "tags";
type TagOverflowMode = "wrap" | "collapse";
type SearchMode = "inline" | "popup";

interface OpenOptions {
  focus?: boolean;
  query?: string;
  active?: ActiveTarget;
}

interface CloseOptions {
  returnFocus?: boolean;
}

const DEFAULT_OFFSET = 4;
const DEFAULT_PLACEMENT: Side = "bottom";
const DEFAULT_ALIGN: Align = "start";
const TYPEAHEAD_TIMEOUT = 500;

function readNumber(value: string | undefined, fallback: number): number {
  if (value === undefined || value === "") return fallback;

  const number = Number(value);

  return Number.isFinite(number) ? number : fallback;
}

function normalize(value: string): string {
  return value
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .toLowerCase()
    .trim();
}

function sameValues(left: string[], right: string[]): boolean {
  return left.length === right.length && left.every((value, index) => value === right[index]);
}

function createRemoveIcon(): SVGSVGElement {
  const svg = document.createElementNS("http://www.w3.org/2000/svg", "svg");
  svg.setAttribute("viewBox", "0 0 24 24");
  svg.setAttribute("fill", "none");
  svg.setAttribute("width", "14");
  svg.setAttribute("height", "14");
  svg.setAttribute("aria-hidden", "true");

  const path = document.createElementNS("http://www.w3.org/2000/svg", "path");
  path.setAttribute("d", "M6 6l12 12M18 6L6 18");
  path.setAttribute("stroke", "currentColor");
  path.setAttribute("stroke-linecap", "round");
  path.setAttribute("stroke-width", "2");
  svg.append(path);

  return svg;
}

/**
 * Owns the client-side half of a custom select: opening, filtering, active
 * option tracking, selection, chips, and form value synchronization.
 *
 * The combobox input keeps focus for the whole interaction; options are never
 * focusable and the active option is exposed with `aria-activedescendant`.
 * Hidden inputs are the form-facing copy of the local `values` array, and
 * `data-values` is the server-owned value the hook reconciles against.
 *
 * The listbox is a `popover="manual"` element, so it renders in the top layer
 * instead of being clipped by an `overflow` ancestor. Keeping it in the DOM
 * lets LiveView patch it like any other part.
 */
export class Select extends FlintHook {
  private state: SelectState = "closed";
  private multiple = false;
  private searchable = false;
  private searchMode: SearchMode = "inline";
  private display: SelectionDisplay = "text";
  private tagOverflow: TagOverflowMode = "wrap";
  private max = 0;
  private searchThreshold = 0;
  private onSearch = "";
  private searchDebounce = 300;
  private loading = false;
  private emptyMessage = "No options";
  private disabled = false;
  private placement: Side = DEFAULT_PLACEMENT;
  private align: Align = DEFAULT_ALIGN;
  private offset = DEFAULT_OFFSET;

  private values: string[] = [];
  private serverValues: string[] = [];
  private query = "";
  private activeId: string | null = null;
  private typeahead = "";
  private typeaheadTimer: number | null = null;
  private searchTimer: number | null = null;
  private lastSearchQuery: string | null = null;

  private composing = false;
  private suppressInput = false;
  private generation = 0;

  private positioner: Positioner | null = null;
  private positionedControl: HTMLElement | null = null;
  private positionedContent: HTMLElement | null = null;
  private positionedWith = "";

  private form: HTMLFormElement | null = null;
  private controller: AbortController | null = null;
  private tagOverflowObserver: ResizeObserver | null = null;
  private observedTagTrigger: HTMLElement | null = null;
  private tagOverflowFrame: number | null = null;

  private placeholder = "";
  private searchPlaceholder = "";
  private removeLabel = "Remove";
  private onChange = "";

  // --- Parts and config ---

  private get search(): HTMLInputElement | null {
    return this.parts.search instanceof HTMLInputElement ? this.parts.search : null;
  }

  private get trigger(): HTMLElement | null {
    return this.parts.trigger ?? null;
  }

  private get popupSearch(): HTMLInputElement | null {
    return this.parts.popup_search instanceof HTMLInputElement ? this.parts.popup_search : null;
  }

  private get activeSearch(): HTMLInputElement | null {
    if (this.searchMode === "popup" && this.state === "open") {
      return this.popupSearch ?? this.search;
    }

    return this.search;
  }

  private get control(): HTMLElement | null {
    return this.parts.control ?? null;
  }

  private get content(): HTMLElement | null {
    return this.parts.content ?? null;
  }

  private get listbox(): HTMLElement | null {
    return this.parts.listbox ?? null;
  }

  private get chips(): HTMLElement | null {
    return this.parts.chips ?? null;
  }

  private get empty(): HTMLElement | null {
    return this.parts.empty ?? null;
  }

  private get clearButton(): HTMLButtonElement | null {
    return this.parts.clear instanceof HTMLButtonElement ? this.parts.clear : null;
  }

  private get overflowChip(): HTMLElement | null {
    const chips = this.chips;
    if (!chips) return null;

    return (
      Array.from(chips.children).find(
        (child): child is HTMLElement =>
          child instanceof HTMLElement && child.getAttribute("data-part") === "chip_overflow",
      ) ?? null
    );
  }

  private readConfig(): void {
    this.multiple = this.el.hasAttribute("data-multiple");
    this.searchable = this.el.hasAttribute("data-searchable");
    this.searchMode =
      this.searchable && this.el.dataset.searchMode === "popup" ? "popup" : "inline";
    this.display = this.multiple && this.el.dataset.display === "tags" ? "tags" : "text";
    this.tagOverflow =
      this.display === "tags" && this.el.dataset.tagOverflow === "collapse" ? "collapse" : "wrap";
    this.max = Math.max(0, readNumber(this.el.dataset.max, 0));
    this.searchThreshold = Math.max(0, readNumber(this.el.dataset.searchThreshold, 0));
    this.onSearch = this.el.dataset.onSearch || "";
    this.searchDebounce = Math.max(0, readNumber(this.el.dataset.searchDebounce, 300));
    this.loading = this.el.hasAttribute("data-loading");
    this.emptyMessage = this.el.dataset.emptyMessage || "No options";
    this.disabled = this.el.hasAttribute("data-disabled");
    this.placement = (this.el.dataset.placement as Side | undefined) ?? DEFAULT_PLACEMENT;
    this.align = (this.el.dataset.align as Align | undefined) ?? DEFAULT_ALIGN;
    this.offset = readNumber(this.el.dataset.offset, DEFAULT_OFFSET);
    this.placeholder = this.el.dataset.placeholder ?? "";
    this.searchPlaceholder = this.el.dataset.searchPlaceholder || this.placeholder;
    this.removeLabel = this.el.dataset.removeLabel || "Remove";
    this.onChange = this.el.dataset.onChange || "";
  }

  private readServerValues(): string[] {
    const raw = this.el.dataset.values;

    if (raw !== undefined) {
      try {
        const parsed: unknown = JSON.parse(raw);

        if (Array.isArray(parsed)) {
          return parsed.map(String).filter((value) => value !== "");
        }
      } catch {
        // Fall through to the hidden inputs.
      }
    }

    return Array.from(this.el.querySelectorAll<HTMLInputElement>("input[data-select-value]")).map(
      (input) => input.value,
    );
  }

  private bindForm(): void {
    const form = this.el.closest("form");

    if (form === this.form) return;

    if (this.form) {
      this.form.removeEventListener("reset", this.handleFormReset);
    }

    this.form = form;

    if (this.form) {
      this.form.addEventListener("reset", this.handleFormReset);
    }
  }

  // --- Lifecycle ---

  mounted(): void {
    super.mounted();

    this.controller = new AbortController();
    const options = { signal: this.controller.signal };

    this.el.addEventListener("click", this.handleClick, options);
    this.el.addEventListener("pointerdown", this.handlePointerDown, options);
    this.el.addEventListener("pointerover", this.handlePointerOver, options);
    this.el.addEventListener("focusin", this.handleFocusIn, options);
    this.el.addEventListener("input", this.handleInput, options);
    this.el.addEventListener("keydown", this.handleKeydown, options);
    this.el.addEventListener("compositionstart", this.handleCompositionStart, options);
    this.el.addEventListener("compositionend", this.handleCompositionEnd, options);
    this.el.addEventListener(Events.Open, this.handleOpenCommand, options);
    this.el.addEventListener(Events.Close, this.handleCloseCommand, options);
    this.el.addEventListener(Events.Toggle, this.handleToggleCommand, options);

    document.addEventListener("pointerdown", this.handleOutsidePointerDown, {
      signal: this.controller.signal,
      capture: true,
    });

    this.readConfig();
    this.lastSearchQuery = this.onSearch ? "" : null;
    this.serverValues = this.readServerValues();
    this.values = [...this.serverValues];
    this.bindForm();
    this.render();
    this.setState("closed");

    if (document.fonts) {
      void document.fonts.ready.then(() => this.scheduleTagOverflow());
    }
  }

  updated(): void {
    const previousContent = this.content;
    const previousOptions = this.optionSignature();
    const previousOnSearch = this.onSearch;
    const previousLoading = this.loading;
    const wasOpen = this.state === "open";
    const focusedPart =
      document.activeElement instanceof HTMLElement
        ? document.activeElement.getAttribute("data-part")
        : null;
    const hadSearchFocus =
      (focusedPart === "search" || focusedPart === "popup_search") &&
      document.activeElement instanceof HTMLElement &&
      this.el.contains(document.activeElement);

    this.refreshParts();
    this.readConfig();

    if (this.onSearch !== previousOnSearch) {
      this.lastSearchQuery = this.onSearch ? "" : null;
      if (!this.onSearch) this.clearSearchTimer();
    }

    const nextValues = this.readServerValues();
    if (!sameValues(nextValues, this.serverValues)) {
      this.serverValues = nextValues;
      this.values = [...nextValues];
    }

    this.bindForm();
    this.render();

    if (this.disabled && wasOpen) {
      this.close({ returnFocus: false });
      return;
    }

    if (wasOpen && this.content !== previousContent) {
      this.restoreOpenContent();
    }

    // LiveView renders the closed state on every patch. Keep the local state
    // authoritative while the popup is open.
    this.setState(this.state);

    if (this.state === "open" && this.content) {
      this.content.setAttribute("data-state", "open");
      this.updateAnchorWidth();

      const positioner = this.ensurePositioner();
      if (positioner) void positioner.start().catch(() => {});
    }

    if (
      this.onSearch &&
      this.state === "open" &&
      !this.loading &&
      (previousLoading || this.activeId === null || this.optionSignature() !== previousOptions)
    ) {
      if (this.listbox) this.listbox.scrollTop = 0;
      this.setActive(this.visibleOptions()[0] ?? null);
    }

    if (hadSearchFocus) this.focusInput();
  }

  destroyed(): void {
    this.generation++;
    this.clearTypeahead();
    this.clearSearchTimer();
    this.positioner?.stop();
    this.positioner = null;
    this.tagOverflowObserver?.disconnect();
    this.tagOverflowObserver = null;
    this.observedTagTrigger = null;

    if (this.tagOverflowFrame !== null) {
      cancelAnimationFrame(this.tagOverflowFrame);
      this.tagOverflowFrame = null;
    }

    this.controller?.abort();
    this.controller = null;

    if (this.form) {
      this.form.removeEventListener("reset", this.handleFormReset);
      this.form = null;
    }

    try {
      this.content?.hidePopover?.();
    } catch {
      // Already hidden or detached.
    }
  }

  // --- Rendering ---

  private render(): void {
    this.updateHiddenInputs();
    this.renderChips();
    this.applySelection();
    this.applyAvailability();
    this.applyFilter();
    this.syncLoading();
    this.updateClear();
    this.updateInputValue();
    this.el.toggleAttribute("data-filled", this.values.length > 0);
    this.syncTagOverflowObserver();
    this.scheduleTagOverflow();
  }

  private optionElements(): HTMLElement[] {
    const root = this.listbox ?? this.el;

    return Array.from(root.querySelectorAll<HTMLElement>('[data-part="option"]'));
  }

  private visibleOptions(): HTMLElement[] {
    return this.optionElements().filter(
      (option) => !option.hidden && !this.isOptionDisabled(option),
    );
  }

  private optionById(id: string | null): HTMLElement | null {
    if (!id) return null;

    return this.optionElements().find((option) => option.id === id) ?? null;
  }

  private optionValue(option: HTMLElement): string {
    return option.dataset.value ?? "";
  }

  private optionLabel(option: HTMLElement): string {
    return (
      option.dataset.label ?? option.getAttribute("aria-label") ?? option.textContent?.trim() ?? ""
    );
  }

  private isOptionDisabled(option: HTMLElement): boolean {
    return option.hasAttribute("data-disabled") || option.getAttribute("aria-disabled") === "true";
  }

  private selectedLabel(value: string): string {
    const option = this.optionElements().find((candidate) => this.optionValue(candidate) === value);

    return option ? this.optionLabel(option) : value;
  }

  private selectedText(): string {
    return this.values.map((value) => this.selectedLabel(value)).join(", ");
  }

  private tagTemplate(value: string): HTMLTemplateElement | null {
    for (const template of this.el.querySelectorAll<HTMLTemplateElement>(
      "template[data-select-tag-template]",
    )) {
      if (template.dataset.value === value) return template;
    }

    return null;
  }

  private applySelection(): void {
    for (const option of this.optionElements()) {
      const selected = this.values.includes(this.optionValue(option));
      option.setAttribute("aria-selected", selected ? "true" : "false");
    }

    for (const item of this.el.querySelectorAll<HTMLElement>('[data-part="toggle_label_item"]')) {
      const value = item.dataset.value;
      const selected = value === undefined ? this.values.length === 0 : this.values.includes(value);
      item.toggleAttribute("data-selected", selected);
    }
  }

  private atMax(): boolean {
    return this.multiple && this.max > 0 && this.values.length >= this.max;
  }

  private applyAvailability(): void {
    const maxed = this.atMax();

    this.el.toggleAttribute("data-maxed", maxed);

    for (const option of this.optionElements()) {
      // `data-disabled` is the server-owned disabled option; `aria-disabled` is
      // also used transiently for options blocked by the cap.
      if (option.hasAttribute("data-disabled")) continue;

      const blocked = maxed && !this.values.includes(this.optionValue(option));

      if (blocked) option.setAttribute("aria-disabled", "true");
      else option.removeAttribute("aria-disabled");
    }
  }

  private renderChips(): void {
    const chips = this.chips;
    if (!chips) return;

    chips.replaceChildren();

    if (!this.multiple || this.display !== "tags") return;

    for (const value of this.values) {
      const label = this.selectedLabel(value);

      const chip = document.createElement("span");
      chip.setAttribute("data-part", "chip");
      chip.dataset.value = value;

      const template = this.tagTemplate(value);

      if (template) {
        chip.appendChild(template.content.cloneNode(true));
      } else {
        const text = document.createElement("span");
        text.setAttribute("data-part", "chip_label");
        text.textContent = label;
        chip.appendChild(text);
      }

      if (!this.disabled) {
        const remove = document.createElement("button");
        remove.type = "button";
        remove.setAttribute("data-part", "chip_remove");
        remove.dataset.value = value;
        remove.setAttribute("aria-label", `${this.removeLabel} ${label}`);
        remove.appendChild(createRemoveIcon());
        chip.appendChild(remove);
      }

      chips.appendChild(chip);
    }

    if (this.tagOverflow === "collapse" && this.values.length > 0) {
      chips.appendChild(this.createOverflowChip());
    }
  }

  private createOverflowChip(): HTMLElement {
    const chip = document.createElement("span");
    chip.setAttribute("data-part", "chip_overflow");
    chip.setAttribute("role", "status");
    chip.hidden = true;

    const count = document.createElement("span");
    count.setAttribute("data-part", "chip_overflow_count");
    count.textContent = "0";
    chip.append("+", count);

    return chip;
  }

  private tagElements(): HTMLElement[] {
    const chips = this.chips;
    if (!chips) return [];

    return Array.from(chips.children).filter(
      (child): child is HTMLElement =>
        child instanceof HTMLElement && child.getAttribute("data-part") === "chip",
    );
  }

  private tagGap(): number {
    const chips = this.chips;
    if (!chips) return 0;

    const gap = Number.parseFloat(getComputedStyle(chips).columnGap);

    return Number.isFinite(gap) ? gap : 0;
  }

  private syncTagOverflowObserver(): void {
    const trigger = this.tagOverflow === "collapse" ? this.trigger : null;

    if (!trigger || typeof ResizeObserver === "undefined") {
      this.tagOverflowObserver?.disconnect();
      this.tagOverflowObserver = null;
      this.observedTagTrigger = null;
      return;
    }

    if (!this.tagOverflowObserver) {
      this.tagOverflowObserver = new ResizeObserver(() => this.scheduleTagOverflow());
    }

    if (this.observedTagTrigger !== trigger) {
      this.tagOverflowObserver.disconnect();
      this.tagOverflowObserver.observe(trigger);
      this.observedTagTrigger = trigger;
    }
  }

  private scheduleTagOverflow(): void {
    if (!this.el.isConnected) return;

    if (this.tagOverflowFrame !== null) {
      cancelAnimationFrame(this.tagOverflowFrame);
    }

    this.tagOverflowFrame = requestAnimationFrame(() => {
      this.tagOverflowFrame = null;
      if (this.el.isConnected) this.updateTagOverflow();
    });
  }

  private updateOverflowChip(overflow: HTMLElement, hidden: number, labels: string[]): void {
    const count = overflow.querySelector<HTMLElement>('[data-part="chip_overflow_count"]');
    if (count) count.textContent = String(hidden);

    const label = `${hidden} more selected: ${labels.join(", ")}`;
    overflow.setAttribute("aria-label", label);
    overflow.setAttribute("title", label);
  }

  private updateTagOverflow(): void {
    const chips = this.chips;
    if (!chips) return;

    const tags = this.tagElements();
    const overflow = this.overflowChip;

    for (const tag of tags) tag.hidden = false;
    if (!overflow) return;

    overflow.hidden = true;

    if (this.tagOverflow !== "collapse" || tags.length === 0) return;

    const trigger = this.trigger;
    const search = this.search;
    if (!trigger || !search) return;

    const triggerWidth = trigger.getBoundingClientRect().width;
    const searchWidth = search.getBoundingClientRect().width;
    if (triggerWidth <= 0) return;

    const gap = this.tagGap();
    const available = triggerWidth - searchWidth - gap;
    const widths = tags.map((tag) => tag.getBoundingClientRect().width);
    const labels = tags.map((tag) => this.selectedLabel(tag.dataset.value ?? ""));

    if (available <= 0) {
      for (const tag of tags) tag.hidden = true;
      this.updateOverflowChip(overflow, tags.length, labels);
      overflow.hidden = false;
      return;
    }

    const fullWidth =
      widths.reduce((total, width) => total + width, 0) + gap * Math.max(0, tags.length - 1);

    if (fullWidth <= available) return;

    let visible = tags.length - 1;
    let fits = false;

    while (visible >= 0) {
      const hidden = tags.length - visible;
      this.updateOverflowChip(overflow, hidden, labels.slice(visible));
      overflow.hidden = false;

      let contentWidth = overflow.getBoundingClientRect().width;

      if (visible > 0) {
        contentWidth +=
          widths.slice(0, visible).reduce((total, width) => total + width, 0) + gap * visible;
      }

      if (contentWidth <= available) {
        fits = true;
        break;
      }

      visible--;
    }

    if (!fits) visible = 0;

    const hidden = tags.length - visible;
    for (let index = Math.max(0, visible); index < tags.length; index++) {
      const tag = tags[index];
      if (tag) tag.hidden = true;
    }

    this.updateOverflowChip(overflow, hidden, labels.slice(visible));
    overflow.hidden = false;
  }

  private updateHiddenInputs(): void {
    for (const input of Array.from(
      this.el.querySelectorAll<HTMLInputElement>("input[data-select-value]"),
    )) {
      input.remove();
    }

    const name = this.el.dataset.name;
    if (!name) return;

    const values = this.multiple ? this.values : [this.values[0] ?? ""];

    for (const value of values) {
      const input = document.createElement("input");
      input.type = "hidden";
      input.name = name;
      input.value = value;
      input.setAttribute("data-select-value", "");
      input.disabled = this.disabled;

      if (this.el.dataset.form) {
        input.setAttribute("form", this.el.dataset.form);
      }

      this.el.appendChild(input);
    }
  }

  private updateClear(): void {
    const clear = this.clearButton;
    if (!clear) return;

    clear.toggleAttribute("hidden", this.values.length === 0 || this.disabled);
    clear.disabled = this.disabled;
  }

  private updateInputValue(): void {
    const input = this.search;
    if (!input) return;

    input.setAttribute("aria-expanded", this.state === "open" ? "true" : "false");

    let value = "";
    let placeholder = this.placeholder;

    if (this.searchMode === "popup") {
      if (this.multiple && this.display === "tags") {
        value = "";
        placeholder = this.values.length > 0 ? "" : this.placeholder;
      } else if (this.multiple) {
        value = this.selectedText();
        placeholder = this.values.length > 0 ? "" : this.placeholder;
      } else {
        value = this.values.length > 0 ? this.selectedLabel(this.values[0] ?? "") : "";
      }
    } else if (this.multiple && this.display === "tags") {
      if (this.state === "open" && this.searchable) {
        value = this.query;
        placeholder = this.searchPlaceholder;
      } else {
        value = "";
        placeholder = this.values.length > 0 ? "" : this.placeholder;
      }
    } else if (this.multiple) {
      if (this.state === "open" && this.searchable) {
        value = this.query;
        placeholder = this.searchPlaceholder;
      } else {
        value = this.selectedText();
        placeholder = this.values.length > 0 ? "" : this.placeholder;
      }
    } else if (this.searchable) {
      if (this.state === "open") {
        value = this.query;
        placeholder = this.searchPlaceholder;
      } else {
        value = this.values.length > 0 ? this.selectedLabel(this.values[0] ?? "") : "";
      }
    } else {
      value = this.values.length > 0 ? this.selectedLabel(this.values[0] ?? "") : "";
    }

    if (input.value !== value) input.value = value;
    if (input.placeholder !== placeholder) input.placeholder = placeholder;

    const popup = this.popupSearch;
    if (!popup) return;

    const popupValue = this.state === "open" ? this.query : "";
    const popupPlaceholder = this.searchPlaceholder || this.placeholder;

    if (popup.value !== popupValue) popup.value = popupValue;
    if (popup.placeholder !== popupPlaceholder) popup.placeholder = popupPlaceholder;
  }

  private matches(option: HTMLElement, query: string): boolean {
    const haystack = normalize(
      `${this.optionLabel(option)} ${this.optionValue(option)} ${option.dataset.description ?? ""} ${option.dataset.keywords ?? ""}`,
    );

    return query
      .split(/\s+/)
      .filter(Boolean)
      .every((token) => haystack.includes(token));
  }

  private optionSignature(): string {
    return this.optionElements()
      .map((option) => `${option.id}:${option.dataset.value ?? ""}`)
      .join("|");
  }

  private updateEmptyMessage(query: string): void {
    const empty = this.empty;
    if (!empty || empty.hasAttribute("data-custom")) return;

    const message = this.emptyMessage.replace(/%\{query\}/g, query.trim());
    if (empty.textContent !== message) empty.textContent = message;
  }

  private syncLoading(): void {
    const content = this.content;
    if (content) content.toggleAttribute("data-loading", this.loading);

    const loading = this.parts.loading;
    if (loading) loading.hidden = !this.loading;

    const listbox = this.listbox;
    if (listbox) {
      if (this.loading) listbox.setAttribute("aria-busy", "true");
      else listbox.removeAttribute("aria-busy");
    }

    if (this.loading && this.empty) this.empty.hidden = true;
  }

  private syncServerState(): void {
    const options = this.optionElements();

    for (const option of options) option.hidden = false;

    const content = this.content;
    if (content) content.toggleAttribute("data-empty", options.length === 0);

    if (this.empty) this.empty.hidden = options.length > 0 || this.loading;

    this.updateEmptyMessage(this.query);
  }

  private applyFilter(): void {
    if (this.onSearch) {
      this.syncServerState();
      return;
    }

    const query = this.searchable ? this.query.trim() : "";
    const filtering = query.length >= this.searchThreshold;
    const needle = filtering ? normalize(query) : "";
    let visible = 0;

    for (const option of this.optionElements()) {
      const match = needle === "" || this.matches(option, needle);
      option.hidden = !match;
      if (match) visible++;
    }

    const empty = this.empty;
    if (empty) empty.hidden = visible > 0 || this.loading;

    const content = this.content;
    if (content) content.toggleAttribute("data-empty", visible === 0);

    this.updateEmptyMessage(query);

    if (this.state === "open") {
      const active = this.optionById(this.activeId);

      if (!active || active.hidden || this.isOptionDisabled(active)) {
        this.setActive(this.visibleOptions()[0] ?? null);
      }
    }
  }

  // --- Active option ---

  private setActive(option: HTMLElement | null): void {
    for (const candidate of this.optionElements()) {
      candidate.removeAttribute("data-active");
    }

    for (const input of [this.search, this.popupSearch]) {
      input?.removeAttribute("aria-activedescendant");
    }

    if (!option) {
      this.activeId = null;
      return;
    }

    this.activeId = option.id || null;
    option.setAttribute("data-active", "");
    this.activeSearch?.setAttribute("aria-activedescendant", option.id);

    try {
      option.scrollIntoView?.({ block: "nearest" });
    } catch {
      // JSDOM and older browsers may not implement scrolling.
    }
  }

  private moveActive(delta: 1 | -1): void {
    const options = this.visibleOptions();

    if (options.length === 0) {
      this.setActive(null);
      return;
    }

    const current = options.findIndex((option) => option.id === this.activeId);
    const next =
      current === -1
        ? delta > 0
          ? 0
          : options.length - 1
        : (current + delta + options.length) % options.length;

    this.setActive(options[next] ?? null);
  }

  private setInitialActive(target: ActiveTarget): void {
    const options = this.visibleOptions();

    if (target === "last") {
      this.setActive(options[options.length - 1] ?? null);
      return;
    }

    if (target === "first") {
      this.setActive(options[0] ?? null);
      return;
    }

    const selected = options.find((option) => this.values.includes(this.optionValue(option)));
    this.setActive(selected ?? options[0] ?? null);
  }

  // --- Opening and closing ---

  private setState(state: SelectState): void {
    this.state = state;
    this.el.setAttribute("data-state", state);
    this.trigger?.setAttribute("data-state", state);
    this.search?.setAttribute("aria-expanded", state === "open" ? "true" : "false");
  }

  private ensurePositioner(): Positioner | null {
    const control = this.control;
    const content = this.content;

    if (!control || !content) return null;

    const key = `${this.placement}:${this.align}:${this.offset}`;

    if (
      this.positioner &&
      this.positionedControl === control &&
      this.positionedContent === content &&
      this.positionedWith === key
    ) {
      return this.positioner;
    }

    this.positioner?.stop();
    this.positioner = createPositioner(control, content, {
      placement: this.placement,
      align: this.align,
      offset: this.offset,
    });
    this.positionedControl = control;
    this.positionedContent = content;
    this.positionedWith = key;

    return this.positioner;
  }

  private updateAnchorWidth(): void {
    const control = this.control;
    const content = this.content;

    if (!control || !content) return;

    content.style.setProperty("--_fl-select-anchor-width", `${control.offsetWidth}px`);
  }

  private open(options: OpenOptions = {}): void {
    if (this.state === "open" || this.disabled) return;

    const content = this.content;

    if (!content) return;

    this.clearTypeahead();
    this.state = "open";
    this.generation++;
    this.query = this.searchable ? (options.query ?? (this.onSearch ? this.query : "")) : "";

    this.updateInputValue();
    this.applyFilter();
    this.setInitialActive(options.active ?? "selected");
    this.setState("open");

    try {
      content.showPopover?.();
    } catch {
      // The content may already be open after a patch.
    }

    content.setAttribute("data-state", "closed");

    const generation = this.generation;
    const positioner = this.ensurePositioner();

    const reveal = (): void => {
      if (this.generation !== generation || this.state !== "open") return;

      this.updateAnchorWidth();
      content.setAttribute("data-state", "open");

      if (options.focus !== false) this.focusInput();
    };

    if (positioner) {
      positioner.start().then(reveal, reveal);
    } else {
      reveal();
    }
  }

  private close(options: CloseOptions = {}): void {
    if (this.state !== "open") return;

    const content = this.content;

    if (!this.disabled) this.flushServerSearch();

    this.state = "closed";
    this.generation++;
    this.positioner?.stop();
    if (!this.onSearch) this.query = "";

    this.setActive(null);
    this.setState("closed");
    content?.setAttribute("data-state", "closed");
    content?.removeAttribute("data-empty");
    this.updateInputValue();

    if (options.returnFocus) this.focusInput();

    if (content) {
      awaitAnimationsPromise(content).then(() => {
        if (this.state !== "closed") return;

        try {
          content.hidePopover?.();
        } catch {
          // Already hidden or detached.
        }
      });
    }
  }

  private restoreOpenContent(): void {
    const content = this.content;

    if (!content) return;

    try {
      content.showPopover?.();
    } catch {
      // Already open.
    }

    content.setAttribute("data-state", "open");
    this.setState("open");

    const positioner = this.ensurePositioner();
    if (positioner) void positioner.start().catch(() => {});

    this.updateAnchorWidth();
    this.setActive(this.optionById(this.activeId) ?? this.visibleOptions()[0] ?? null);
  }

  private focusInput(): void {
    const input = this.activeSearch;

    try {
      input?.focus();
    } catch {
      // The input may have been removed between the check and the call.
    }
  }

  // --- Selection ---

  private choose(option: HTMLElement): void {
    if (this.isOptionDisabled(option)) return;

    const value = option.dataset.value;
    if (value === undefined) return;

    const selected = this.values.includes(value);

    if (this.multiple) {
      if (!selected && this.atMax()) return;

      this.values = selected
        ? this.values.filter((candidate) => candidate !== value)
        : [...this.values, value];
      this.query = "";
      this.render();
      this.emitChange();
      this.updateInputValue();
      this.setActive(option);
      this.requestServerSearch("", true);
      return;
    }

    this.values = [value];
    this.render();
    this.emitChange();
    this.close({ returnFocus: true });
  }

  private chooseActive(): void {
    const active = this.optionById(this.activeId);
    if (active) this.choose(active);
  }

  private removeValue(value: string): void {
    this.values = this.values.filter((candidate) => candidate !== value);
    this.render();
    this.emitChange();
    this.focusInput();
  }

  private clearSelection(): void {
    if (this.values.length === 0) return;

    this.values = [];
    this.query = "";
    this.render();
    this.emitChange();
    this.requestServerSearch("", true);
    this.focusInput();
  }

  private emitChange(): void {
    this.updateHiddenInputs();
    this.el.toggleAttribute("data-filled", this.values.length > 0);

    const payload = {
      id: this.el.id,
      value: this.multiple ? null : (this.values[0] ?? null),
      values: [...this.values],
    };

    this.el.dispatchEvent(new CustomEvent(Events.Change, { bubbles: true, detail: payload }));

    if (this.onChange) {
      this.pushEvent(this.onChange, payload);
    }

    const signal = this.search;

    if (signal) {
      this.suppressInput = true;
      signal.dispatchEvent(new Event("input", { bubbles: true }));
      signal.dispatchEvent(new Event("change", { bubbles: true }));
      this.suppressInput = false;
    }
  }

  // --- Event handlers ---

  private handleClick = (event: MouseEvent): void => {
    if (this.disabled) return;

    const target = event.target;
    if (!(target instanceof Element)) return;

    const clear = target.closest('[data-part="clear"]');
    if (clear) {
      event.preventDefault();
      this.clearSelection();
      return;
    }

    const remove = target.closest('[data-part="chip_remove"]');
    if (remove instanceof HTMLElement) {
      event.preventDefault();
      const value = remove.dataset.value;
      if (value !== undefined) this.removeValue(value);
      return;
    }

    const option = target.closest('[data-part="option"]');
    if (option instanceof HTMLElement) {
      event.preventDefault();
      this.choose(option);
      return;
    }

    const search = target.closest('[data-part="search"]');
    if (search) {
      if (this.state === "closed") this.open({ focus: true });
      else if (this.searchMode === "popup") this.focusInput();
      return;
    }

    const trigger = target.closest('[data-part="trigger"]');
    if (trigger) {
      event.preventDefault();

      if (this.state === "open") {
        this.close({ returnFocus: true });
      } else {
        this.open({ focus: true });
      }

      return;
    }

    const control = target.closest('[data-part="control"]');
    if (control && this.state === "closed") {
      this.open({ focus: true });
    }
  };

  private handlePointerDown = (event: PointerEvent): void => {
    const target = event.target;
    if (!(target instanceof Element)) return;

    const option = target.closest('[data-part="option"]');

    if (option) {
      // Keep focus in the combobox input while the pointer selects an option.
      event.preventDefault();
      return;
    }

    const search = target.closest('[data-part="search"]');
    const chipRemove = target.closest('[data-part="chip_remove"]');
    const clear = target.closest('[data-part="clear"]');
    const trigger = target.closest('[data-part="trigger"]');

    if (trigger && !search && !chipRemove && !clear) {
      event.preventDefault();
      this.focusInput();
    }
  };

  private handlePointerOver = (event: PointerEvent): void => {
    if (this.state !== "open") return;

    const target = event.target;
    if (!(target instanceof Element)) return;

    const option = target.closest('[data-part="option"]');
    if (option instanceof HTMLElement && !option.hidden && !this.isOptionDisabled(option)) {
      this.setActive(option);
    }
  };

  private handleFocusIn = (event: FocusEvent): void => {
    if (!this.searchable || this.searchMode === "popup" || this.state === "open") return;

    const target = event.target;
    if (target !== this.search || this.values.length === 0) return;

    // Focusing a closed searchable select selects the selected label so typing
    // replaces it instead of appending to it.
    requestAnimationFrame(() => {
      if (document.activeElement !== target) return;

      try {
        (target as HTMLInputElement).select();
      } catch {
        // Selection is a convenience; the input still focuses.
      }
    });
  };

  private handleInput = (event: Event): void => {
    if (!this.searchable || this.suppressInput || this.composing) return;

    const target = event.target;
    if (!(target instanceof HTMLInputElement)) return;

    const popupTarget = target === this.popupSearch;
    if (target !== this.search && !popupTarget) return;
    if (this.searchMode === "popup" && !popupTarget) return;

    if (this.state === "closed") {
      this.open({ focus: false, query: target.value });
      this.requestServerSearch(this.query);
      return;
    }

    this.query = target.value;
    if (this.onSearch && this.effectiveServerQuery(this.query) !== this.lastSearchQuery) {
      this.setActive(null);
    }
    this.applyFilter();
    this.requestServerSearch(this.query);
  };

  private handleKeydown = (event: KeyboardEvent): void => {
    if (this.disabled || event.defaultPrevented) return;
    if (event.isComposing || this.composing) return;

    const target = event.target;
    if (!(target instanceof Element)) return;

    const search = this.search;
    const popupSearch = this.popupSearch;
    if (!search) return;

    if (target !== search && target !== popupSearch) {
      if (event.key === "Escape" && this.state === "open") {
        event.preventDefault();
        this.close({ returnFocus: true });
      }

      return;
    }

    switch (event.key) {
      case "ArrowDown":
        event.preventDefault();
        if (this.state === "open") this.moveActive(1);
        else this.open({ focus: true, active: "first" });
        break;

      case "ArrowUp":
        event.preventDefault();
        if (this.state === "open") this.moveActive(-1);
        else this.open({ focus: true, active: "last" });
        break;

      case "Home":
        if (this.state === "open") {
          event.preventDefault();
          this.setActive(this.visibleOptions()[0] ?? null);
        }
        break;

      case "End":
        if (this.state === "open") {
          event.preventDefault();
          const options = this.visibleOptions();
          this.setActive(options[options.length - 1] ?? null);
        }
        break;

      case "Enter":
        event.preventDefault();
        if (this.state === "open") this.chooseActive();
        else this.open({ focus: true });
        break;

      case " ":
        if (!this.searchable) {
          event.preventDefault();
          if (this.state === "open") this.chooseActive();
          else this.open({ focus: true });
        }
        break;

      case "Escape":
        if (this.state === "open") {
          event.preventDefault();
          this.close({ returnFocus: true });
        }
        break;

      case "Tab":
        if (this.state === "open") this.close({ returnFocus: false });
        break;

      case "Backspace":
        if (
          this.searchMode === "inline" &&
          this.multiple &&
          this.display === "tags" &&
          this.values.length > 0 &&
          (!this.searchable || search.value === "")
        ) {
          event.preventDefault();
          const last = this.values[this.values.length - 1];
          if (last !== undefined) this.removeValue(last);
        }
        break;

      default:
        if (
          !this.searchable &&
          event.key.length === 1 &&
          !event.ctrlKey &&
          !event.metaKey &&
          !event.altKey
        ) {
          event.preventDefault();
          this.typeaheadMatch(event.key);
        }
    }
  };

  private handleCompositionStart = (): void => {
    this.composing = true;
  };

  private handleCompositionEnd = (): void => {
    this.composing = false;

    const input = this.activeSearch;
    if (!this.searchable || !input) return;

    if (this.state === "closed") {
      this.open({ focus: false, query: input.value });
      this.requestServerSearch(this.query);
    } else {
      this.query = input.value;
      if (this.onSearch && this.effectiveServerQuery(this.query) !== this.lastSearchQuery) {
        this.setActive(null);
      }
      this.applyFilter();
      this.requestServerSearch(this.query);
    }
  };

  private handleOutsidePointerDown = (event: PointerEvent): void => {
    if (this.state !== "open") return;

    const target = event.target;
    if (!(target instanceof Node)) return;
    if (this.el.contains(target)) return;

    this.close({ returnFocus: false });
  };

  private handleOpenCommand = (): void => {
    this.open({ focus: true });
  };

  private handleCloseCommand = (): void => {
    this.close({ returnFocus: true });
  };

  private handleToggleCommand = (): void => {
    if (this.state === "open") this.close({ returnFocus: true });
    else this.open({ focus: true });
  };

  private handleFormReset = (): void => {
    queueMicrotask(() => {
      if (this.state === "open") this.close({ returnFocus: false });

      this.values = [...this.serverValues];
      this.query = "";
      this.render();
      this.requestServerSearch("", true);
    });
  };

  // --- Server search ---

  private effectiveServerQuery(query: string): string {
    const trimmed = query.trim();
    return trimmed.length >= this.searchThreshold ? trimmed : "";
  }

  private requestServerSearch(query: string, immediate = false): void {
    if (!this.onSearch) return;

    const effective = this.effectiveServerQuery(query);
    if (effective === this.lastSearchQuery) return;

    this.clearSearchTimer();

    if (immediate || this.searchDebounce === 0) {
      this.pushServerSearch(effective);
      return;
    }

    this.searchTimer = window.setTimeout(() => {
      this.searchTimer = null;
      this.pushServerSearch(effective);
    }, this.searchDebounce);
  }

  private flushServerSearch(): void {
    if (this.searchTimer === null) return;

    this.clearSearchTimer();
    this.pushServerSearch(this.effectiveServerQuery(this.query));
  }

  private pushServerSearch(query: string): void {
    if (!this.onSearch || this.lastSearchQuery === query) return;

    this.lastSearchQuery = query;
    this.pushEvent(this.onSearch, {
      id: this.el.id,
      query,
      values: [...this.values],
    });
  }

  private clearSearchTimer(): void {
    if (this.searchTimer !== null) {
      window.clearTimeout(this.searchTimer);
      this.searchTimer = null;
    }
  }

  // --- Typeahead ---

  private clearTypeahead(): void {
    if (this.typeaheadTimer !== null) {
      window.clearTimeout(this.typeaheadTimer);
      this.typeaheadTimer = null;
    }

    this.typeahead = "";
  }

  private typeaheadMatch(key: string): void {
    if (this.typeaheadTimer !== null) {
      window.clearTimeout(this.typeaheadTimer);
    }

    this.typeahead += key.toLowerCase();
    this.typeaheadTimer = window.setTimeout(() => {
      this.typeahead = "";
      this.typeaheadTimer = null;
    }, TYPEAHEAD_TIMEOUT);

    const options = this.visibleOptions();
    if (options.length === 0) return;

    const current = options.findIndex((option) => option.id === this.activeId);
    const start = current === -1 ? 0 : current + 1;
    const ordered = [...options.slice(start), ...options.slice(0, start)];
    const match = ordered.find((option) =>
      this.optionLabel(option).toLowerCase().startsWith(this.typeahead),
    );

    if (!match) return;

    if (this.state === "closed") {
      this.open({ focus: true });
    }

    this.setActive(match);
  }
}
