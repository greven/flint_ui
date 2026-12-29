// Utilities for keeping hook-owned transient state coherent across LiveView patches.
// LiveView still owns server-rendered DOM, portals, and `phx-update="ignore"`
// subtrees. These helpers only track the small client-owned layer hooks add.

export interface LocalStateOptions<T> {
  normalize?: (value: T) => T;
  equals?: (left: T, right: T) => boolean;
}

export interface LocalStateSync<T> {
  serverChanged: boolean;
  value: T;
}

/**
 * Keeps a server baseline and an optional client overlay separate.
 *
 * A server baseline change wins and clears the local overlay. A patch that
 * merely echoes the previous baseline leaves the local overlay in place, so
 * open menus and in-progress selections survive unrelated patches.
 */
export class LocalStateOverlay<T> {
  private readonly normalize: (value: T) => T;
  private readonly equals: (left: T, right: T) => boolean;
  private server: T;
  private local: T | undefined;
  private hasLocal = false;

  constructor(
    private readonly read: () => T,
    options: LocalStateOptions<T> = {},
  ) {
    this.normalize = options.normalize ?? ((value) => value);
    this.equals = options.equals ?? Object.is;
    this.server = this.normalize(this.read());
  }

  get value(): T {
    return this.hasLocal ? (this.local as T) : this.server;
  }

  get serverValue(): T {
    return this.server;
  }

  get hasLocalValue(): boolean {
    return this.hasLocal;
  }

  setLocal(value: T): void {
    this.local = this.normalize(value);
    this.hasLocal = true;
  }

  clearLocal(): void {
    this.local = undefined;
    this.hasLocal = false;
  }

  sync(): LocalStateSync<T> {
    const next = this.normalize(this.read());
    const serverChanged = !this.equals(next, this.server);

    if (serverChanged) {
      this.server = next;
      this.clearLocal();
    }

    return { serverChanged, value: this.value };
  }
}

interface OwnedEntry {
  element: HTMLElement;
  kind: "style" | "attribute";
  name: string;
  value: string;
}

/**
 * Records presentational properties written by a hook and reapplies them
 * after LiveView patches discard attributes and inline styles. Server
 * templates must not author the same properties.
 */
export class OwnedPresentation {
  private readonly entries = new Map<HTMLElement, Map<string, OwnedEntry>>();

  setStyle(element: HTMLElement, property: string, value: string): void {
    this.record(element, { element, kind: "style", name: property, value });
    this.apply({ element, kind: "style", name: property, value });
  }

  setAttribute(element: HTMLElement, name: string, value: string): void {
    this.record(element, { element, kind: "attribute", name, value });
    this.apply({ element, kind: "attribute", name, value });
  }

  clear(element?: HTMLElement): void {
    if (element) {
      this.entries.delete(element);
    } else {
      this.entries.clear();
    }
  }

  /** Drops one owned style property and removes it from the element. */
  clearStyle(element: HTMLElement, property: string): void {
    const owned = this.entries.get(element);
    if (owned) {
      owned.delete(`style:${property}`);
      if (owned.size === 0) this.entries.delete(element);
    }
    element.style.removeProperty(property);
  }

  /** Drops one owned attribute and removes it from the element. */
  clearAttribute(element: HTMLElement, name: string): void {
    const owned = this.entries.get(element);
    if (owned) {
      owned.delete(`attribute:${name}`);
      if (owned.size === 0) this.entries.delete(element);
    }
    element.removeAttribute(name);
  }

  restore(): void {
    for (const [element, owned] of this.entries) {
      if (!element.isConnected) {
        this.entries.delete(element);
        continue;
      }

      for (const entry of owned.values()) this.apply(entry);
    }
  }

  private record(element: HTMLElement, entry: OwnedEntry): void {
    let owned = this.entries.get(element);
    if (!owned) {
      owned = new Map();
      this.entries.set(element, owned);
    }

    owned.set(`${entry.kind}:${entry.name}`, entry);
  }

  private apply(entry: OwnedEntry): void {
    if (entry.kind === "style") {
      entry.element.style.setProperty(entry.name, entry.value);
    } else {
      entry.element.setAttribute(entry.name, entry.value);
    }
  }
}

export interface TransientAcquireOptions {
  append?: boolean;
  onRelease?: (node: Node) => void;
}

/**
 * Tracks client-created nodes keyed inside a container. Prefer placing the
 * container in a `phx-update="ignore"` subtree so LiveView leaves the nodes
 * alone; the registry handles replacement and teardown semantics.
 */
function detachNode(node: Node): void {
  node.parentNode?.removeChild(node);
}

export class TransientNodeRegistry {
  private readonly nodes = new Map<
    Element,
    Map<string, { node: Node; onRelease?: (node: Node) => void }>
  >();

  acquire(
    container: Element,
    key: string,
    node: Node,
    options: TransientAcquireOptions = {},
  ): void {
    this.release(container, key);

    let entries = this.nodes.get(container);
    if (!entries) {
      entries = new Map();
      this.nodes.set(container, entries);
    }

    entries.set(key, { node, onRelease: options.onRelease });
    if (options.append && node.parentNode !== container) container.appendChild(node);
  }

  get(container: Element, key: string): Node | null {
    return this.nodes.get(container)?.get(key)?.node ?? null;
  }

  release(container: Element, key: string): boolean {
    const entries = this.nodes.get(container);
    const entry = entries?.get(key);
    if (!entries || !entry) return false;

    entries.delete(key);
    if (entries.size === 0) this.nodes.delete(container);
    detachNode(entry.node);
    entry.onRelease?.(entry.node);
    return true;
  }

  releaseAll(container?: Element): void {
    if (container) {
      const entries = this.nodes.get(container);
      if (!entries) return;

      this.nodes.delete(container);
      for (const entry of entries.values()) {
        detachNode(entry.node);
        entry.onRelease?.(entry.node);
      }
      return;
    }

    for (const entries of this.nodes.values()) {
      for (const entry of entries.values()) {
        detachNode(entry.node);
        entry.onRelease?.(entry.node);
      }
    }
    this.nodes.clear();
  }
}

function escapeSelector(value: string): string {
  const css = (globalThis as { CSS?: { escape?: (value: string) => string } }).CSS;
  if (css?.escape) return css.escape(value);
  return value.replace(/["\\]/g, "\\$&");
}

function canFocus(element: HTMLElement): boolean {
  if (!element.isConnected) return false;
  if (element.hasAttribute("hidden") || element.hasAttribute("inert")) return false;
  if (element.closest("[hidden], [inert]")) return false;
  if (element.getAttribute("aria-hidden") === "true") return false;
  if ((element as HTMLButtonElement).disabled) return false;
  return true;
}

function focusIsLost(): boolean {
  const active = document.activeElement;
  return active === null || active === document.body || active === document.documentElement;
}

/**
 * Remembers focus across a patch. Restoration is conservative: it only runs
 * when focus was lost to the document, never stealing it from another control.
 */
export class FocusMemory {
  private captured: {
    original: HTMLElement;
    scope: Element;
    key: string | null;
    id: string | null;
    part: string | null;
    partValue: string | null;
  } | null = null;

  capture(active: Element | null, scope: Element): void {
    if (!(active instanceof HTMLElement)) {
      this.captured = null;
      return;
    }

    if (!scope.contains(active)) {
      this.captured = null;
      return;
    }

    const part = active.closest<HTMLElement>("[data-part]");
    this.captured = {
      original: active,
      scope,
      key: active.getAttribute("data-focus-key"),
      id: active.id || null,
      part: part?.getAttribute("data-part") ?? null,
      partValue: part?.getAttribute("data-value") ?? null,
    };
  }

  restore(): boolean {
    const captured = this.captured;
    if (!captured) return false;

    const target = this.resolve(captured);
    if (!target || !canFocus(target)) return false;

    const current = document.activeElement;
    if (current === target) return true;
    if (!focusIsLost()) return false;

    try {
      target.focus({ preventScroll: true });
    } catch {
      target.focus();
    }

    return document.activeElement === target || target.contains(document.activeElement);
  }

  clear(): void {
    this.captured = null;
  }

  private resolve(captured: NonNullable<FocusMemory["captured"]>): HTMLElement | null {
    if (captured.original.isConnected) return captured.original;

    if (captured.key) {
      const byKey = captured.scope.querySelector<HTMLElement>(
        `[data-focus-key="${escapeSelector(captured.key)}"]`,
      );
      if (byKey) return byKey;
    }

    if (captured.id) {
      const byId = document.getElementById(captured.id);
      if (byId instanceof HTMLElement) return byId;
    }

    if (captured.part) {
      const selector = captured.partValue
        ? `[data-part="${escapeSelector(captured.part)}"][data-value="${escapeSelector(captured.partValue)}"]`
        : `[data-part="${escapeSelector(captured.part)}"]`;
      return captured.scope.querySelector<HTMLElement>(selector);
    }

    return null;
  }
}
