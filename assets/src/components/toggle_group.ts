import { FlintHook, commandError, type CommandContext, type CommandResult } from "../lib/core";
import { LocalStateOverlay } from "../lib/patch";

const EVENT_CHANGE = "fl:toggle-group:change";

type Orientation = "horizontal" | "vertical";

export class ToggleGroup extends FlintHook {
  static component = "toggle_group";

  protected commands() {
    return {
      set: (payload: Record<string, unknown>, context: CommandContext) =>
        this.setCommand(payload, context),
    };
  }

  private setCommand(payload: Record<string, unknown>, context: CommandContext): CommandResult {
    if (this.disabled) return commandError("disabled");

    let requested: string[];

    if (this.multiple) {
      if (!Array.isArray(payload.values) || !payload.values.every((v) => typeof v === "string")) {
        return commandError("invalid_payload");
      }
      requested = payload.values;
    } else {
      if (typeof payload.value !== "string") return commandError("invalid_payload");
      requested = [payload.value];
    }

    for (const value of requested) {
      const item = this.items.find((candidate) => this.itemValue(candidate) === value);
      if (!item) return commandError("not_found");
      if (this.isDisabled(item)) return commandError("disabled");
    }

    const next = this.normalize(requested);
    if (this.same(next, this.current)) return { ok: true };

    const previous = [...this.current];
    this.current = next;
    this.syncDom();
    this.syncInputs();
    this.emitChange(previous);
    if (context.notify) this.pushChange();

    const value = this.multiple ? [...this.current] : (this.current[0] ?? null);
    return { ok: true, result: { value } };
  }

  private overlay!: LocalStateOverlay<string[]>;
  private controller: AbortController | null = null;

  private get current(): string[] {
    return this.overlay.value;
  }

  private set current(values: string[]) {
    this.overlay.setLocal(values);
  }

  private get multiple(): boolean {
    return this.el.hasAttribute("data-multiple");
  }

  private get disabled(): boolean {
    return this.el.hasAttribute("data-disabled");
  }

  private get loop(): boolean {
    return this.el.getAttribute("data-loop") !== "false";
  }

  private get orientation(): Orientation {
    return this.el.getAttribute("data-orientation") === "vertical" ? "vertical" : "horizontal";
  }

  private get items(): HTMLElement[] {
    return Array.from(this.el.children).filter(
      (child): child is HTMLElement =>
        child instanceof HTMLElement && child.hasAttribute("data-toggle-group-item"),
    );
  }

  private itemValue(item: HTMLElement): string | null {
    return item.getAttribute("data-value");
  }

  private isDisabled(item: HTMLElement): boolean {
    return this.disabled || item.hasAttribute("disabled") || item.hasAttribute("data-disabled");
  }

  private isSelected(item: HTMLElement): boolean {
    const value = this.itemValue(item);
    return value !== null && this.current.includes(value);
  }

  private readServer(): string[] {
    if (this.multiple) {
      const raw = this.el.getAttribute("data-values");
      if (!raw) return [];

      try {
        const parsed: unknown = JSON.parse(raw);
        return Array.isArray(parsed) ? parsed.map(String) : [];
      } catch {
        return [];
      }
    }

    const value = this.el.getAttribute("data-value");
    return value ? [value] : [];
  }

  // Keeps values in option order and drops values whose option no longer exists.
  private normalize(values: string[]): string[] {
    const available = this.items
      .map((item) => this.itemValue(item))
      .filter((value): value is string => value !== null);
    const wanted = new Set(values);
    const ordered = available.filter((value) => wanted.has(value));

    return this.multiple ? ordered : ordered.slice(0, 1);
  }

  private same(left: string[], right: string[]): boolean {
    return left.length === right.length && left.every((value, index) => value === right[index]);
  }

  private focusedItem(): HTMLElement | null {
    const active = document.activeElement;
    if (!(active instanceof HTMLElement)) return null;

    const item = active.closest<HTMLElement>("[data-toggle-group-item]");
    if (!item || item.parentElement !== this.el) return null;

    return item;
  }

  private enabledItems(): HTMLElement[] {
    return this.items.filter((item) => !this.isDisabled(item));
  }

  private syncDom(focusItem?: HTMLElement | null): void {
    const enabled = this.enabledItems();
    const selected = enabled.find((item) => this.isSelected(item));
    const tabbable =
      focusItem && !this.isDisabled(focusItem) ? focusItem : (selected ?? enabled[0] ?? null);

    for (const item of this.items) {
      const on = this.isSelected(item);

      item.setAttribute("data-state", on ? "on" : "off");

      if (this.multiple) {
        item.setAttribute("aria-pressed", on ? "true" : "false");
      } else {
        item.setAttribute("aria-checked", on ? "true" : "false");
      }

      item.setAttribute("tabindex", item === tabbable ? "0" : "-1");
    }
  }

  private syncInputs(): void {
    for (const input of Array.from(
      this.el.querySelectorAll<HTMLInputElement>("[data-toggle-group-input]"),
    )) {
      input.remove();
    }

    const name = this.el.getAttribute("data-name");
    if (!name) return;

    const form = this.el.getAttribute("data-form");
    const values = this.multiple ? this.current : [this.current[0] ?? ""];

    for (const value of values) {
      const input = document.createElement("input");
      input.type = "hidden";
      input.setAttribute("data-toggle-group-input", "");
      input.name = name;
      input.value = value;
      if (this.disabled) input.disabled = true;
      if (form) input.setAttribute("form", form);
      this.el.appendChild(input);
    }
  }

  private emitChange(previous: string[]): void {
    const value = this.multiple ? [...this.current] : (this.current[0] ?? null);
    const previousValue = this.multiple ? [...previous] : (previous[0] ?? null);

    this.el.dispatchEvent(
      new CustomEvent(EVENT_CHANGE, {
        bubbles: true,
        detail: { id: this.el.id, value, previous: previousValue },
      }),
    );
  }

  private pushChange(): void {
    const event = this.el.getAttribute("data-on-change");
    if (!event) return;

    const value = this.multiple ? [...this.current] : (this.current[0] ?? null);
    this.pushEvent(event, { id: this.el.id, value });
  }

  private activate(item: HTMLElement, focus = false): boolean {
    const value = this.itemValue(item);
    if (value === null || this.isDisabled(item)) return false;

    const previous = [...this.current];

    if (this.multiple) {
      const next = this.current.includes(value)
        ? this.current.filter((current) => current !== value)
        : [...this.current, value];
      this.current = this.normalize(next);
    } else {
      if (this.current[0] === value) {
        this.syncDom(item);
        if (focus) item.focus();
        return false;
      }

      this.current = [value];
    }

    this.syncDom(focus ? item : undefined);
    this.syncInputs();
    this.emitChange(previous);
    this.pushChange();
    if (focus) item.focus();

    return true;
  }

  private moveBy(delta: number, from: HTMLElement | null): HTMLElement | null {
    const enabled = this.enabledItems();
    if (enabled.length === 0) return null;

    const index = from ? enabled.indexOf(from) : -1;
    let nextIndex = index === -1 ? 0 : index + delta;

    if (nextIndex < 0) nextIndex = this.loop ? enabled.length - 1 : 0;
    if (nextIndex >= enabled.length) nextIndex = this.loop ? 0 : enabled.length - 1;

    return enabled[nextIndex] ?? null;
  }

  private moveFocus(item: HTMLElement): void {
    if (!this.multiple) {
      this.activate(item, true);
      return;
    }

    this.syncDom(item);
    item.focus();
  }

  private handleClick = (event: MouseEvent): void => {
    if (event.defaultPrevented) return;

    const target = event.target;
    if (!(target instanceof Element)) return;

    const item = target.closest<HTMLElement>("[data-toggle-group-item]");
    if (!item || item.parentElement !== this.el) return;

    if (this.isDisabled(item)) {
      event.preventDefault();
      return;
    }

    this.activate(item, true);
  };

  private handleKeydown = (event: KeyboardEvent): void => {
    if (this.disabled || event.defaultPrevented) return;

    const current = this.focusedItem();
    if (!current) return;

    const nextKey = this.orientation === "vertical" ? "ArrowDown" : "ArrowRight";
    const previousKey = this.orientation === "vertical" ? "ArrowUp" : "ArrowLeft";

    if (event.key === nextKey || event.key === previousKey) {
      event.preventDefault();

      const next = this.moveBy(event.key === nextKey ? 1 : -1, current);
      if (next) this.moveFocus(next);
      return;
    }

    if (event.key === "Home" || event.key === "End") {
      event.preventDefault();

      const enabled = this.enabledItems();
      const next = event.key === "Home" ? enabled[0] : enabled[enabled.length - 1];
      if (next) this.moveFocus(next);
    }
  };

  mounted(): void {
    super.mounted();

    this.controller = new AbortController();
    const options = { signal: this.controller.signal };

    // Root delegation keeps server-replaced options bound.
    this.el.addEventListener("click", this.handleClick, options);
    this.el.addEventListener("keydown", this.handleKeydown, options);

    this.overlay = new LocalStateOverlay<string[]>(() => this.readServer(), {
      normalize: (values) => this.normalize(values),
      equals: (left, right) => this.same(left, right),
    });

    this.syncDom();
    this.syncInputs();
  }

  updated(): void {
    super.updated();

    const { serverChanged } = this.overlay.sync();
    this.syncDom(serverChanged ? undefined : this.focusedItem());
    this.syncInputs();
  }

  destroyed(): void {
    super.destroyed();
    this.controller?.abort();
    this.controller = null;
  }
}
