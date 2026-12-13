import { FlintHook } from "../lib/core";
import { animatePresence } from "../lib/presence";

const CSS_VAR_PREFIX = "collapsible";

enum Events {
  Open = "fl:collapsible:open",
  Close = "fl:collapsible:close",
  Toggle = "fl:collapsible:toggle",
  Change = "fl:collapsible:change",
  BeforeClose = "fl:collapsible:before-close",
}

type CollapsibleState = "open" | "closed";

export class Collapsible extends FlintHook {
  private currentState: CollapsibleState = "closed";
  private hiddenUntilFound = false;
  private animationGeneration = 0;
  private boundTrigger: HTMLElement | null = null;
  private boundContent: HTMLElement | null = null;
  private resizeObserver: ResizeObserver | null = null;

  private isDisabled(): boolean {
    return this.el.hasAttribute("data-disabled");
  }

  private readState(): CollapsibleState {
    return (this.el.getAttribute("data-state") as CollapsibleState) ?? "closed";
  }

  private ownPart(name: string): HTMLElement | null {
    const parts = Array.from(this.el.querySelectorAll<HTMLElement>(`[data-part="${name}"]`));

    for (const part of parts) {
      // The part may itself be another component's root.
      const owner = part.parentElement?.closest("[data-element]") ?? null;
      if (owner === null || owner === this.el || !this.el.contains(owner)) return part;
    }

    return null;
  }

  /* Resolves the content by its derived id first. */
  private resolveContent(): HTMLElement | null {
    if (this.el.id) {
      const found = document.getElementById(`${this.el.id}-content`);

      if (found instanceof HTMLElement && this.el.contains(found)) return found;
    }

    return this.ownPart("content");
  }

  // Re-reads parts and rebinds on every update, since LiveView may replace them.
  private syncParts(): void {
    const prevTrigger = this.boundTrigger;
    const prevContent = this.boundContent;

    this.refreshParts();

    const trigger = this.ownPart("trigger");
    const content = this.resolveContent();

    if (trigger) {
      this.parts.trigger = trigger;
    } else {
      delete this.parts.trigger;
    }

    if (content) {
      this.parts.content = content;
    } else {
      delete this.parts.content;
    }

    if (prevTrigger && prevTrigger !== trigger) {
      prevTrigger.removeEventListener("click", this.handleTriggerClick);
    }

    // Remove unconditionally: `hidden_until_found` may have changed server-side.
    prevContent?.removeEventListener("beforematch", this.handleBeforeMatch);

    // addEventListener de-duplicates identical pairs, so rebinding is safe.
    trigger?.addEventListener("click", this.handleTriggerClick);
    this.boundTrigger = trigger ?? null;

    if (this.hiddenUntilFound) {
      content?.addEventListener("beforematch", this.handleBeforeMatch);
    }
    this.boundContent = content ?? null;

    if (prevContent !== content) {
      this.observeContent();
    }
  }

  private updateCssVars(): void {
    const content = this.parts.content;
    if (!content) return;

    content.style.setProperty(`--_fl-${CSS_VAR_PREFIX}-height`, `${content.scrollHeight}px`);
    content.style.setProperty(`--_fl-${CSS_VAR_PREFIX}-width`, `${content.scrollWidth}px`);
  }

  // Keeps the height var fresh while open.
  private observeContent(): void {
    if (typeof ResizeObserver === "undefined") return;

    this.resizeObserver?.disconnect();
    const content = this.parts.content;
    if (!content) return;

    this.resizeObserver = new ResizeObserver(() => {
      const current = this.parts.content;
      if (!current || this.currentState !== "open") return;
      if (current.getAnimations().length > 0) return;
      this.updateCssVars();
    });

    this.resizeObserver.observe(content);
  }

  private emitChange(state: CollapsibleState): void {
    this.el.dispatchEvent(
      new CustomEvent(Events.Change, {
        bubbles: true,
        detail: { state },
      }),
    );
  }

  // Cancelable guard; `dispatchEvent` returns false when prevented.
  private beforeClose(): boolean {
    return this.el.dispatchEvent(
      new CustomEvent(Events.BeforeClose, {
        bubbles: true,
        cancelable: true,
      }),
    );
  }

  private pushStateEvents(state: CollapsibleState): void {
    const isOpen = state === "open";
    const payload = { id: this.el.id, open: isOpen };
    const { onOpen, onClose, onToggle } = this.el.dataset;

    if (isOpen && onOpen) this.pushEvent(onOpen, payload);
    if (!isOpen && onClose) this.pushEvent(onClose, payload);
    if (onToggle) this.pushEvent(onToggle, payload);
  }

  private setState(state: CollapsibleState, emit = true): void {
    if (state === this.currentState) return;

    // User/JS closes can be cancelled; server updates bypass the guard so the server wins.
    if (emit && state === "closed" && !this.beforeClose()) return;

    const isOpen = state === "open";
    const { trigger, content } = this.parts;
    const gen = ++this.animationGeneration;

    this.currentState = state;

    // `data-animate` gates keyframes so the initial server state never animates.
    this.js().setAttribute(this.el, "data-animate", "");

    const applyState = () => {
      this.js().setAttribute(this.el, "data-state", state);

      if (trigger) {
        this.js().setAttribute(trigger, "data-state", state);
        this.js().setAttribute(trigger, "aria-expanded", isOpen.toString());
      }

      if (content) {
        this.js().setAttribute(content, "data-state", state);
      }
    };

    if (content) {
      // Remove the server's `hidden` so the content can be measured and transitioned.
      this.js().removeAttribute(content, "hidden");

      const { done } = animatePresence(content, {
        liveSocket: this.liveSocket,
        cssVarPrefix: CSS_VAR_PREFIX,
        applyState,
      });

      if (!isOpen) {
        const hide = () => {
          if (this.animationGeneration !== gen) return;
          this.js().setAttribute(content, "hidden", this.hiddenUntilFound ? "until-found" : "");
        };
        done.then(hide).catch(hide);
      }
    } else {
      applyState();
    }

    this.emitChange(state);

    if (emit) this.pushStateEvents(state);
  }

  private handleOpen = () => this.setState("open");

  private handleClose = () => this.setState("closed");

  private handleToggle = () => {
    if (this.isDisabled()) return;
    this.setState(this.currentState === "open" ? "closed" : "open");
  };

  private handleTriggerClick = () => {
    if (this.isDisabled()) return;
    this.setState(this.currentState === "open" ? "closed" : "open");
  };

  private handleBeforeMatch = () => this.setState("open");

  mounted() {
    super.mounted();

    this.hiddenUntilFound = this.el.hasAttribute("data-hidden-until-found");
    this.currentState = this.readState();

    this.syncParts();
    this.updateCssVars();

    // Freeze keyframes left armed by a previous mount so a remount cannot replay.
    if (this.currentState === "open") {
      const content = this.parts.content;
      if (content) content.style.animationName = "none";
    }

    this.el.addEventListener(Events.Open, this.handleOpen);
    this.el.addEventListener(Events.Close, this.handleClose);
    this.el.addEventListener(Events.Toggle, this.handleToggle);
  }

  updated() {
    // The server may have replaced nodes or changed `hidden_until_found` or the state.
    this.hiddenUntilFound = this.el.hasAttribute("data-hidden-until-found");
    this.syncParts();

    const state = this.readState();
    if (state !== this.currentState) {
      this.setState(state, false);
    } else if (state === "open") {
      // The server may have patched in taller/async content while open.
      this.updateCssVars();
    }
  }

  destroyed() {
    this.el.removeEventListener(Events.Open, this.handleOpen);
    this.el.removeEventListener(Events.Close, this.handleClose);
    this.el.removeEventListener(Events.Toggle, this.handleToggle);
    this.boundTrigger?.removeEventListener("click", this.handleTriggerClick);
    this.boundContent?.removeEventListener("beforematch", this.handleBeforeMatch);
    this.resizeObserver?.disconnect();
  }
}
