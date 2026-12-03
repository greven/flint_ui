import { FlintHook } from "../lib/core";

const DIGITS = /^[0-9]$/;
const ALPHANUMERIC = /^[A-Za-z0-9]$/;

/**
 * Keeps a pin input's cells, hidden value, and focus in step.
 *
 * The server renders one native text input per character and a hidden input
 * with the joined code. The hook filters each typed character, moves focus to
 * the next cell, fills from paste or autofill, manages Backspace and the arrow
 * keys, and mirrors the joined code into the hidden input so a form-level
 * `phx-change` sees one value. The cells keep the code compact: clearing a cell
 * shifts the later characters left, so the hidden value never contains gaps.
 */
export class PinInput extends FlintHook {
  private controller: AbortController | null = null;
  private inputs: HTMLInputElement[] = [];
  private hidden: HTMLInputElement | null = null;
  private matcher: (char: string) => boolean = (char) => ALPHANUMERIC.test(char);
  private wasComplete = false;

  mounted(): void {
    super.mounted();

    this.controller = new AbortController();
    const options = { signal: this.controller.signal };

    // Listen on the root so server-rendered replacements of the cells keep
    // working without another bind pass.
    this.el.addEventListener("input", this.handleInput, options);
    this.el.addEventListener("keydown", this.handleKeydown, options);
    this.el.addEventListener("paste", this.handlePaste, options);
    this.el.addEventListener("focusin", this.handleFocusIn, options);
    this.el.addEventListener("click", this.handleClick, options);

    this.capture(true);
  }

  updated(): void {
    this.capture(false);
  }

  destroyed(): void {
    this.controller?.abort();
    this.controller = null;
  }

  private get disabled(): boolean {
    return this.el.hasAttribute("data-disabled");
  }

  private get readonly(): boolean {
    return this.el.hasAttribute("data-readonly");
  }

  private get required(): boolean {
    return this.el.hasAttribute("data-required");
  }

  private get requiredMessage(): string {
    return this.el.getAttribute("data-required-message") ?? "Please complete the code.";
  }

  private capture(initial: boolean): void {
    this.refreshParts();

    this.inputs = Array.from(this.el.querySelectorAll<HTMLInputElement>('[data-part="input"]'));
    this.hidden = this.el.querySelector<HTMLInputElement>('[data-part="hidden_input"]');
    this.matcher = this.buildMatcher();

    if (initial) {
      this.wasComplete = this.isComplete();
    }

    this.syncFromHidden(initial);
    this.render();

    if (initial) {
      this.wasComplete = this.isComplete();
    }
  }

  private buildMatcher(): (char: string) => boolean {
    const type = this.el.getAttribute("data-type") ?? "alphanumeric";

    if (type === "numeric") {
      return (char) => DIGITS.test(char);
    }

    if (type === "regex") {
      const pattern = this.el.getAttribute("data-pattern") ?? "";

      if (pattern === "") {
        return (char) => ALPHANUMERIC.test(char);
      }

      try {
        const regex = new RegExp(pattern);
        return (char) => regex.test(char);
      } catch {
        // The server refuses an invalid pattern before rendering, so this only
        // guards a hand-written root.
        return (char) => ALPHANUMERIC.test(char);
      }
    }

    return (char) => ALPHANUMERIC.test(char);
  }

  private filter(text: string): string {
    return Array.from(text)
      .filter((char) => this.matcher(char))
      .join("");
  }

  private isComplete(): boolean {
    return this.inputs.length > 0 && this.inputs.every((input) => input.value !== "");
  }

  private code(): string {
    return this.inputs.map((input) => input.value).join("");
  }

  private hasFocus(): boolean {
    const active = document.activeElement;
    return active !== null && this.el.contains(active);
  }

  /**
   * A server patch can replace the hidden value. While the user is inside the
   * pin input their cells win, so a patch that arrives mid-entry cannot undo
   * the characters they just typed. Otherwise the hidden value is the source
   * of truth and the cells are redrawn from it.
   */
  private syncFromHidden(initial: boolean): void {
    if (!this.hidden) return;

    const joined = this.code();
    if (this.hidden.value === joined) return;

    if (!initial && this.hasFocus()) {
      this.hidden.value = joined;
      return;
    }

    this.writeCode(this.hidden.value);
  }

  /** Distributes a code across the cells from the start, filtering characters. */
  private writeCode(code: string): void {
    const chars = Array.from(this.filter(code)).slice(0, this.inputs.length);

    this.inputs.forEach((input, index) => {
      input.value = chars[index] ?? "";
    });
  }

  private focusInput(index: number): void {
    if (this.inputs.length === 0) return;

    const target = this.inputs[Math.min(Math.max(index, 0), this.inputs.length - 1)];
    if (!target) return;

    target.focus();
    target.select();
  }

  private render(): void {
    for (const input of this.inputs) {
      input.toggleAttribute("data-filled", input.value !== "");
    }

    const complete = this.isComplete();
    this.el.toggleAttribute("data-complete", complete);
    this.updateValidity(complete);
  }

  /**
   * Native `required` only sees the first cell. Keep a custom message on it
   * until the whole code is filled, so form submission blocks on the joined
   * value rather than on the first character.
   */
  private updateValidity(complete: boolean): void {
    const first = this.inputs[0];
    if (!first) return;

    first.setCustomValidity(this.required && !complete ? this.requiredMessage : "");
  }

  /** Mirrors the cells into the hidden input and announces completion. */
  private commit(): void {
    const code = this.code();

    if (this.hidden) {
      const changed = this.hidden.value !== code;
      this.hidden.value = code;

      // Dispatching on every keystroke would round-trip a value that did not
      // change, such as when an invalid character is dropped.
      if (changed) {
        this.hidden.dispatchEvent(new Event("input", { bubbles: true, composed: true }));
        this.hidden.dispatchEvent(new Event("change", { bubbles: true, composed: true }));
      }
    }

    this.render();

    const complete = this.isComplete();

    if (complete && !this.wasComplete) {
      this.el.dispatchEvent(
        new CustomEvent("fl:pin_input:complete", {
          bubbles: true,
          composed: true,
          detail: { value: code },
        }),
      );
    }

    this.wasComplete = complete;
  }

  private handleInput = (event: Event): void => {
    const target = event.target;
    if (!(target instanceof HTMLInputElement)) return;

    const index = this.inputs.indexOf(target);
    if (index === -1 || this.disabled || this.readonly) return;

    const inserted = this.filter(target.value);

    // A password manager can put the whole code into whichever cell it picks.
    // Treat any multi-character insertion as a complete code from the start,
    // not as text appended at that cell, so the fill does not get truncated.
    if (inserted.length > 1) {
      this.writeCode(inserted);
      this.commit();
      this.focusInput(inserted.length);
      return;
    }

    const chars = this.inputs.map((input, position) =>
      position === index ? inserted : input.value,
    );

    this.writeCode(chars.join(""));
    this.commit();

    if (inserted.length === 1) {
      this.focusInput(index + 1);
    } else {
      this.focusInput(index);
    }
  };

  private handleKeydown = (event: KeyboardEvent): void => {
    const target = event.target;
    if (!(target instanceof HTMLInputElement)) return;

    const index = this.inputs.indexOf(target);
    if (index === -1 || this.disabled || this.readonly) return;

    switch (event.key) {
      case "ArrowLeft":
        event.preventDefault();
        this.focusInput(index - 1);
        break;
      case "ArrowRight":
        event.preventDefault();
        this.focusInput(index + 1);
        break;
      case "Home":
        event.preventDefault();
        this.focusInput(0);
        break;
      case "End":
        event.preventDefault();
        this.focusInput(this.inputs.length - 1);
        break;
      case "Backspace":
        event.preventDefault();
        this.clearAt(target.value === "" ? index - 1 : index);
        break;
      case "Delete":
        event.preventDefault();
        this.clearAt(index);
        break;
      default:
        break;
    }
  };

  private clearAt(index: number): void {
    const input = this.inputs[index];
    if (!input) return;

    input.value = "";
    this.writeCode(this.code());
    this.commit();
    this.focusInput(index);
  }

  private handlePaste = (event: ClipboardEvent): void => {
    const target = event.target;
    if (!(target instanceof HTMLInputElement)) return;

    const index = this.inputs.indexOf(target);
    if (index === -1 || this.disabled || this.readonly) return;

    event.preventDefault();

    const inserted = this.filter(event.clipboardData?.getData("text") ?? "");
    if (inserted === "") return;

    const chars = this.inputs.map((input) => input.value);

    for (let offset = 0; offset < inserted.length && index + offset < chars.length; offset++) {
      chars[index + offset] = inserted[offset] ?? "";
    }

    this.writeCode(chars.join(""));
    this.commit();
    this.focusInput(index + inserted.length);
  };

  // Selecting the cell on focus and click makes the next keystroke replace its
  // character instead of appending to it.
  private handleFocusIn = (event: FocusEvent): void => {
    const target = event.target;
    if (!(target instanceof HTMLInputElement)) return;
    if (this.inputs.includes(target)) target.select();
  };

  private handleClick = (event: MouseEvent): void => {
    const target = event.target;
    if (!(target instanceof HTMLInputElement)) return;
    if (this.inputs.includes(target)) target.select();
  };
}
