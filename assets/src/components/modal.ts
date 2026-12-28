import { FlintHook } from "../lib/core";
import { focusFirst } from "../lib/focus";
import {
  registerOverlay,
  rememberOpener,
  restoreOpener,
  unregisterOverlay,
} from "../lib/overlay";
import { lockScroll, unlockScroll } from "../lib/scroll-lock";
import { awaitAnimationsPromise } from "../lib/util";
import { contracts } from "../contracts.gen";

const contract = contracts.modal;

type ModalState = "open" | "closed";

interface ShowOptions {
  emit?: boolean;
}

interface HideOptions {
  emit?: boolean;
}

/** Client half of a native `<dialog>` modal: server-driven state, scroll lock, backdrop dismissal. */
export class Modal extends FlintHook {
  static component = contract.component;

  private state: ModalState = "closed";
  private closeOnEsc = true;
  private closeOnBackdrop = true;
  private lockScroll = true;

  private scrollLocked = false;
  private opener: HTMLElement | null = null;
  private pointerDownOnBackdrop = false;
  private toggleEls: HTMLElement[] = [];

  private syncedOpened = false;
  private generation = 0;

  private readConfig(): void {
    this.closeOnEsc = this.el.hasAttribute("data-close-on-esc");
    this.closeOnBackdrop = this.el.hasAttribute("data-close-on-backdrop");
    this.lockScroll = this.el.hasAttribute("data-lock-scroll");
  }

  private serverOpened(): boolean {
    return this.el.getAttribute("data-opened") === "true";
  }

  private dialog(): HTMLDialogElement {
    return this.el as HTMLDialogElement;
  }

  private setState(state: ModalState): void {
    this.js().setAttribute(this.el, "data-state", state);
    this.syncToggles();
  }

  private findToggles(): HTMLElement[] {
    return Array.from(
      document.querySelectorAll<HTMLElement>("[data-modal-toggle]"),
    ).filter((toggle) => {
      const value = toggle.getAttribute("data-modal-toggle");
      return value === this.el.id || (value === "" && this.el.contains(toggle));
    });
  }

  private bindToggles(): void {
    for (const toggle of this.toggleEls) {
      toggle.removeEventListener("click", this.handleToggle);
    }

    this.toggleEls = this.findToggles();

    for (const toggle of this.toggleEls) {
      toggle.addEventListener("click", this.handleToggle);
    }

    this.syncToggles();
  }

  private syncToggles(): void {
    for (const toggle of this.toggleEls) {
      if (this.el.id)
        this.js().setAttribute(toggle, "aria-controls", this.el.id);
      this.js().setAttribute(
        toggle,
        "aria-expanded",
        this.state === "open" ? "true" : "false",
      );
    }
  }

  private dispatch(event: string, detail?: Record<string, unknown>): void {
    this.el.dispatchEvent(new CustomEvent(event, { bubbles: true, detail }));
  }

  private emitChange(state: ModalState): void {
    this.dispatch(contract.events.change, { state });
  }

  private pushStateEvents(state: ModalState, emit: boolean): void {
    if (!emit) return;

    const isOpen = state === "open";
    const payload = { id: this.el.id, open: isOpen };
    const dataset = this.el.dataset;
    const callbacks = contract.callbacks;
    const onOpen = dataset[callbacks.on_open];
    const onClose = dataset[callbacks.on_close];
    const onToggle = dataset[callbacks.on_toggle];

    if (isOpen && onOpen) this.pushEvent(onOpen, payload);
    if (!isOpen && onClose) this.pushEvent(onClose, payload);
    if (onToggle) this.pushEvent(onToggle, payload);
  }

  private syncScrollLock(): void {
    if (this.lockScroll && !this.scrollLocked) {
      lockScroll();
      this.scrollLocked = true;
      return;
    }

    if (!this.lockScroll && this.scrollLocked) {
      unlockScroll();
      this.scrollLocked = false;
    }
  }

  private releaseScroll(): void {
    if (!this.scrollLocked) return;

    unlockScroll();
    this.scrollLocked = false;
  }

  private focusInitial(): void {
    const content = this.parts.content;
    if (!content) return;

    focusFirst(content, content);
  }

  private show(options: ShowOptions = {}): void {
    const { emit = true } = options;

    if (this.state === "open") return;

    this.opener = rememberOpener(this.el);

    try {
      // Reset an already-open or server-rendered dialog so showModal() cannot throw.
      if (this.el.hasAttribute("open")) this.dialog().close();
      this.dialog().showModal();
    } catch {
      return;
    }

    registerOverlay(this.el, true);
    this.generation += 1;
    this.state = "open";
    this.setState("open");
    this.syncScrollLock();
    this.focusInitial();
    this.emitChange("open");
    this.pushStateEvents("open", emit);
  }

  private hide(options: HideOptions = {}): void {
    const { emit = true } = options;

    if (this.state !== "open") {
      this.releaseScroll();
      unregisterOverlay(this.el);
      return;
    }

    this.state = "closed";
    this.setState("closed");
    unregisterOverlay(this.el);
    this.emitChange("closed");
    this.pushStateEvents("closed", emit);

    const generation = ++this.generation;

    awaitAnimationsPromise(this.el).then(() => {
      if (generation !== this.generation || this.state !== "closed") return;

      try {
        if (this.el.hasAttribute("open")) this.dialog().close();
      } catch {
        // Already hidden or detached.
      }

      this.releaseScroll();
      const opener = this.opener;
      this.opener = null;
      restoreOpener(opener);
    });
  }

  private handleCancel = (event: Event): void => {
    // Take over the native close so exit animation and events stay on one path.
    event.preventDefault();

    if (this.closeOnEsc) this.hide({ emit: true });
  };

  private handleNativeClose = (): void => {
    unregisterOverlay(this.el);

    if (this.state === "open") {
      // Closed outside the hook, e.g. a `method="dialog"` form.
      this.state = "closed";
      this.setState("closed");
      this.emitChange("closed");
      this.pushStateEvents("closed", true);
      this.releaseScroll();
      const opener = this.opener;
      this.opener = null;
      restoreOpener(opener);
      return;
    }

    this.releaseScroll();
  };

  private handlePointerDown = (event: PointerEvent): void => {
    this.pointerDownOnBackdrop = event.target === this.el;
  };

  private handleClick = (event: MouseEvent): void => {
    const startedOnBackdrop = this.pointerDownOnBackdrop;
    this.pointerDownOnBackdrop = false;

    if (this.state !== "open" || !this.closeOnBackdrop) return;
    if (!startedOnBackdrop || event.target !== this.el) return;

    this.hide({ emit: true });
  };

  private handleToggle = (event: Event): void => {
    event.preventDefault();

    if (this.state === "open") {
      this.hide({ emit: true });
    } else {
      this.show({ emit: true });
    }
  };

  protected commands() {
    return {
      open: (
        _payload: Record<string, unknown>,
        context: { notify: boolean },
      ) => {
        this.show({ emit: context.notify });
        return { ok: true as const };
      },
      close: (
        _payload: Record<string, unknown>,
        context: { notify: boolean },
      ) => {
        this.hide({ emit: context.notify });
        return { ok: true as const };
      },
      toggle: (
        _payload: Record<string, unknown>,
        context: { notify: boolean },
      ) => {
        if (this.state === "open") {
          this.hide({ emit: context.notify });
        } else {
          this.show({ emit: context.notify });
        }
        return { ok: true as const };
      },
    };
  }

  mounted() {
    super.mounted();

    // `open` is hook-owned (showModal/close); the server never renders it.
    // Keep morphdom from stripping it mid-patch.
    this.js().ignoreAttributes(this.el, ["open"]);

    this.readConfig();
    this.bindToggles();
    this.syncedOpened = this.serverOpened();
    this.setState("closed");

    this.el.addEventListener("cancel", this.handleCancel);
    this.el.addEventListener("close", this.handleNativeClose);
    this.el.addEventListener("pointerdown", this.handlePointerDown);
    this.el.addEventListener("click", this.handleClick);

    if (this.syncedOpened) this.show({ emit: false });
  }

  updated() {
    super.updated();
    this.readConfig();

    const nextOpened = this.serverOpened();
    const openedChanged = nextOpened !== this.syncedOpened;

    this.syncedOpened = nextOpened;

    if (this.state === "open" && !this.el.hasAttribute("open")) {
      this.state = "closed";
      this.setState("closed");
      unregisterOverlay(this.el);
      this.releaseScroll();
    }

    if (openedChanged) {
      if (nextOpened) {
        this.show({ emit: false });
      } else {
        this.hide({ emit: false });
      }
    }

    if (this.state === "open") this.syncScrollLock();

    this.bindToggles();
  }

  destroyed() {
    this.generation += 1;

    this.el.removeEventListener("cancel", this.handleCancel);
    this.el.removeEventListener("close", this.handleNativeClose);
    this.el.removeEventListener("pointerdown", this.handlePointerDown);
    this.el.removeEventListener("click", this.handleClick);

    for (const toggle of this.toggleEls) {
      toggle.removeEventListener("click", this.handleToggle);
    }

    super.destroyed();

    this.releaseScroll();
    this.opener = null;
    unregisterOverlay(this.el);

    try {
      if (this.el.hasAttribute("open")) this.dialog().close();
    } catch {
      // Already hidden or detached.
    }
  }
}
