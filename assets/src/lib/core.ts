import { ViewHook } from "phoenix_live_view";
import { FocusMemory, OwnedPresentation } from "./patch";

export const COMMAND_EVENT = "fl:command";
export const COMMAND_RESULT_EVENT = "fl:command:result";

export type CommandSource = "client" | "server";

export interface CommandEnvelope {
  component: string;
  id: string | null;
  command: string;
  payload: Record<string, unknown>;
  source: CommandSource;
  notify: boolean;
  force: boolean;
  result_event: string | null;
  ref: unknown;
}

export interface CommandContext {
  component: string;
  id: string;
  command: string;
  source: CommandSource;
  notify: boolean;
  force: boolean;
}

export type CommandResult =
  | { ok: true; result?: Record<string, unknown> }
  | { ok: false; reason: string; message?: string };

export type CommandHandler = (
  payload: Record<string, unknown>,
  context: CommandContext,
) => CommandResult | void;

export type CommandTable = Record<string, CommandHandler>;

export interface CommandResultDetail {
  component: string;
  id: string;
  command: string;
  ok: boolean;
  source: CommandSource;
  result?: Record<string, unknown>;
  reason?: string;
  message?: string;
}

export function commandError(reason: string, message?: string): CommandResult {
  return message === undefined ? { ok: false, reason } : { ok: false, reason, message };
}

export function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

/**
 * Dispatches a client-side `fl:command` event at a component root (or a
 * descendant for commands that target an internal element, such as toast
 * templates).
 */
export function dispatchCommand(
  target: Element,
  component: string,
  command: string,
  payload: Record<string, unknown> = {},
  options: {
    id?: string | null;
    bubbles?: boolean;
    force?: boolean;
    notify?: boolean;
  } = {},
): CustomEvent<CommandEnvelope> {
  const envelope: CommandEnvelope = {
    component,
    id: options.id ?? target.id ?? null,
    command,
    payload,
    source: "client",
    notify: options.notify ?? true,
    force: options.force ?? false,
    result_event: null,
    ref: null,
  };
  const event = new CustomEvent<CommandEnvelope>(COMMAND_EVENT, {
    detail: envelope,
    bubbles: options.bubbles ?? true,
    composed: true,
  });
  target.dispatchEvent(event);
  return event;
}

export abstract class FlintHook extends ViewHook {
  static component = "";
  static commandTargetsDescendants = false;

  parts = {} as Record<string, HTMLElement>;
  private commandListener: ((event: Event) => void) | null = null;
  private commandEventRef: ReturnType<ViewHook["handleEvent"]> | null = null;
  private pendingOutsideDismiss: (() => void) | null = null;
  private outsideDismissTimer: ReturnType<typeof setTimeout> | null = null;
  private outsidePointerEnd: (() => void) | null = null;
  private readonly ownedPresentation = new OwnedPresentation();
  private readonly focusMemory = new FocusMemory();
  private readonly partBindings = new Map<
    string,
    { el: HTMLElement; controller: AbortController }
  >();

  mounted() {
    this.refreshParts();
    this.installCommands();
  }

  beforeUpdate() {
    this.captureFocus();
  }

  updated() {
    this.restoreOwnedPresentation();
    this.restoreCapturedFocus();
  }

  destroyed() {
    this.cancelPendingOutsideDismiss();
    this.ownedPresentation.clear();
    this.focusMemory.clear();
    this.releaseParts();

    if (this.commandListener) {
      this.el.removeEventListener(COMMAND_EVENT, this.commandListener);
      this.commandListener = null;
    }

    if (this.commandEventRef) {
      this.removeHandleEvent(this.commandEventRef);
      this.commandEventRef = null;
    }
  }

  /** Re-reads `[data-part]` elements; call from `updated/0` after server patches. */
  refreshParts(): Record<string, HTMLElement> {
    this.parts = getParts(this.el);
    return this.parts;
  }

  /** Declares the commands this hook accepts. Override in command-capable hooks. */
  protected commands(): CommandTable {
    return {};
  }

  /** Marks a presentation value as hook-owned and applies it now. */
  protected setOwnedStyle(element: HTMLElement, property: string, value: string): void {
    this.ownedPresentation.setStyle(element, property, value);
  }

  protected setOwnedAttribute(element: HTMLElement, name: string, value: string): void {
    this.ownedPresentation.setAttribute(element, name, value);
  }

  protected clearOwnedPresentation(element?: HTMLElement): void {
    this.ownedPresentation.clear(element);
  }

  /** Drops one hook-owned style property and removes it from the element. */
  protected clearOwnedStyle(element: HTMLElement, property: string): void {
    this.ownedPresentation.clearStyle(element, property);
  }

  /** Drops one hook-owned attribute and removes it from the element. */
  protected clearOwnedAttribute(element: HTMLElement, name: string): void {
    this.ownedPresentation.clearAttribute(element, name);
  }

  protected restoreOwnedPresentation(): void {
    this.ownedPresentation.restore();
  }

  /**
   * Binds setup/listeners to the current element for a part. Calling again
   * with the same element is a no-op; a replaced part aborts the old binding.
   */
  protected bindPart(
    name: string,
    setup: (element: HTMLElement, signal: AbortSignal) => void,
  ): HTMLElement | null {
    const element = this.parts[name] ?? null;
    if (!element) {
      this.releasePart(name);
      return null;
    }

    const existing = this.partBindings.get(name);
    if (existing?.el === element) return element;

    existing?.controller.abort();
    const controller = new AbortController();
    this.partBindings.set(name, { el: element, controller });
    setup(element, controller.signal);
    return element;
  }

  protected releasePart(name: string): void {
    const existing = this.partBindings.get(name);
    if (!existing) return;
    existing.controller.abort();
    this.partBindings.delete(name);
  }

  protected releaseParts(): void {
    for (const name of this.partBindings.keys()) this.releasePart(name);
  }

  /** Captures focus inside this hook before a patch. */
  protected captureFocus(): void {
    this.focusMemory.capture(document.activeElement, this.el);
  }

  /** Restores captured focus only when the patch dropped it to the body. */
  protected restoreCapturedFocus(): boolean {
    return this.focusMemory.restore();
  }

  /**
   * Defers an outside dismissal so a click on an external command control can
   * cancel it first. Pointer-driven dismissals wait for pointerup and then a
   * macrotask, letting the click command run against the still-open state.
   */
  protected deferOutsideDismiss(dismiss: () => void, waitForPointerUp = false): void {
    this.pendingOutsideDismiss = dismiss;
    this.clearOutsideDismissTimer();

    if (this.outsidePointerEnd) return;

    if (!waitForPointerUp) {
      this.scheduleOutsideDismiss();
      return;
    }

    const end = () => {
      this.removeOutsidePointerEnd();
      this.scheduleOutsideDismiss();
    };

    this.outsidePointerEnd = end;
    window.addEventListener("pointerup", end, true);
    window.addEventListener("pointercancel", end, true);
  }

  /** Whether a client command cancels a pending outside dismissal. */
  protected commandCancelsOutsideDismiss(command: string): boolean {
    return command === "open" || command === "close" || command === "toggle";
  }

  private scheduleOutsideDismiss(): void {
    this.clearOutsideDismissTimer();
    if (!this.pendingOutsideDismiss) return;

    const dismiss = this.pendingOutsideDismiss;
    this.outsideDismissTimer = setTimeout(() => {
      this.outsideDismissTimer = null;
      this.pendingOutsideDismiss = null;
      dismiss();
    }, 0);
  }

  private clearOutsideDismissTimer(): void {
    if (this.outsideDismissTimer === null) return;
    clearTimeout(this.outsideDismissTimer);
    this.outsideDismissTimer = null;
  }

  private removeOutsidePointerEnd(): void {
    if (!this.outsidePointerEnd) return;
    window.removeEventListener("pointerup", this.outsidePointerEnd, true);
    window.removeEventListener("pointercancel", this.outsidePointerEnd, true);
    this.outsidePointerEnd = null;
  }

  private cancelPendingOutsideDismiss(): void {
    this.clearOutsideDismissTimer();
    this.pendingOutsideDismiss = null;
    this.removeOutsidePointerEnd();
  }

  private installCommands(): void {
    const table = this.commands();
    if (Object.keys(table).length === 0) return;

    const component = (this.constructor as typeof FlintHook).component;
    if (!component) return;

    const acceptsDescendants = (this.constructor as typeof FlintHook).commandTargetsDescendants;

    this.commandListener = (event: Event) => {
      const detail = (event as CustomEvent<Partial<CommandEnvelope>>).detail;
      if (!isRecord(detail) || detail.component !== component) return;

      const target = event.target;
      const targetMatches =
        target === this.el ||
        (acceptsDescendants && target instanceof Node && this.el.contains(target));

      if (!targetMatches) return;

      event.stopPropagation();
      this.runCommand(table, detail, "client");
    };

    this.el.addEventListener(COMMAND_EVENT, this.commandListener);

    this.commandEventRef = this.handleEvent(COMMAND_EVENT, (raw: unknown) => {
      if (!isRecord(raw)) return;
      if (raw.component !== component) return;
      if (typeof raw.id !== "string" || raw.id !== this.el.id) return;

      this.runCommand(table, raw as Partial<CommandEnvelope>, "server");
    });
  }

  private runCommand(
    table: CommandTable,
    envelope: Partial<CommandEnvelope>,
    fallbackSource: CommandSource,
  ): void {
    const component = (this.constructor as typeof FlintHook).component;
    const source: CommandSource =
      envelope.source === "server" || envelope.source === "client"
        ? envelope.source
        : fallbackSource;
    const command = typeof envelope.command === "string" ? envelope.command : "";
    const payload = isRecord(envelope.payload) ? envelope.payload : {};
    const context: CommandContext = {
      component,
      id: this.el.id || (typeof envelope.id === "string" ? envelope.id : ""),
      command,
      source,
      notify: typeof envelope.notify === "boolean" ? envelope.notify : source === "client",
      force: envelope.force === true,
    };

    const handler = Object.prototype.hasOwnProperty.call(table, command)
      ? table[command]
      : undefined;

    if (source === "client" && this.commandCancelsOutsideDismiss(command)) {
      this.cancelPendingOutsideDismiss();
    }

    let outcome: CommandResult;

    if (!handler) {
      outcome = commandError("unknown_command");
    } else {
      try {
        const returned = handler(payload, context);
        if (returned === undefined) {
          outcome = { ok: true };
        } else if (
          returned !== null &&
          typeof returned === "object" &&
          typeof returned.ok === "boolean"
        ) {
          outcome = returned;
        } else {
          outcome = commandError("error", "Command handler returned an invalid result");
        }
      } catch (error) {
        console.error(`[FlintUI] ${component}.${command} failed`, error);
        outcome = commandError("error", error instanceof Error ? error.message : String(error));
      }
    }

    const detail: CommandResultDetail = {
      component,
      id: context.id,
      command,
      ok: outcome.ok,
      source,
      ...(outcome.ok && outcome.result !== undefined ? { result: outcome.result } : {}),
      ...(!outcome.ok
        ? {
            reason: outcome.reason,
            ...(outcome.message !== undefined ? { message: outcome.message } : {}),
          }
        : {}),
    };

    if (!outcome.ok) {
      console.warn(`[FlintUI] ${component}.${command} rejected: ${outcome.reason}`, detail);
    }

    this.el.dispatchEvent(
      new CustomEvent<CommandResultDetail>(COMMAND_RESULT_EVENT, {
        detail,
        bubbles: true,
        composed: true,
      }),
    );

    if (typeof envelope.result_event === "string" && envelope.result_event !== "") {
      this.pushEvent(envelope.result_event, {
        ...detail,
        ref: envelope.ref ?? null,
      });
    }
  }
}

/** Collects `[data-part]` descendants keyed by part name. */
export function getParts(el: HTMLElement): Record<string, HTMLElement> {
  const parts: Record<string, HTMLElement> = {};
  el.querySelectorAll("[data-part]").forEach((partEl) => {
    const partName = partEl.getAttribute("data-part");
    if (partName) {
      parts[partName] = partEl as HTMLElement;
    }
  });
  return parts;
}
