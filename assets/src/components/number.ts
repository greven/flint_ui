import { FlintHook } from "../lib/core";

const FINISH_EVENT = "fl:number:finish";
const REPLAY_EVENT = "fl:number:replay";
const DIGITS = ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9"] as const;

type Mode = "ticker" | "roll";
type CurrencyDisplay = "symbol" | "code" | "name" | "narrowSymbol";

function isDigit(char: string): boolean {
  return char >= "0" && char <= "9";
}

function digitValue(char: string): number {
  return char.charCodeAt(0) - "0".charCodeAt(0);
}

function readNumber(el: HTMLElement, key: string, fallback: number): number {
  const raw = el.dataset[key];

  if (raw === undefined || raw === "") return fallback;

  const value = parseFloat(raw);
  return globalThis.Number.isFinite(value) ? value : fallback;
}

function readMode(el: HTMLElement): Mode | null {
  const mode = el.dataset.animate;
  return mode === "ticker" || mode === "roll" ? mode : null;
}

/**
 * Animates a number.
 *
 * `ticker` counts from `data-start-value` to the value the first time the
 * element intersects the viewport, formatting the in-between frames with
 * `Intl.NumberFormat` from the same options the server used. The final frame is
 * always the server-rendered text, so a custom formatter still owns the resting
 * value.
 *
 * `roll` runs when the server-rendered value changes: LiveView replaces the
 * text in `[data-part="value"]`, `updated()` compares it with the previous text,
 * and each changed digit rolls through an odometer strip. It needs no client
 * formatting, so it follows a custom formatter exactly.
 *
 * Both modes leave the server text in place for assistive technology and put
 * the moving copy in the `aria-hidden` visual layer. With reduced motion the
 * hook shows the final value and dispatches the finish event without animating.
 *
 * Dispatch `fl:number:replay` on the element to run a ticker again. It is a
 * no-op for a roll, which waits for the next value change.
 */
export class Number extends FlintHook {
  private valueEl: HTMLElement | null = null;
  private visualEl: HTMLElement | null = null;
  private observer: IntersectionObserver | null = null;
  private frame = 0;
  private timer: ReturnType<typeof setTimeout> | null = null;
  private previous = "";
  private mode: Mode | null = null;
  private reduced = false;

  private readonly replay = (): void => {
    if (this.mode !== "ticker" || this.visualEl === null) return;

    this.reset();
    this.el.removeAttribute("data-animated");
    this.el.removeAttribute("data-animating");
    this.visualEl.replaceChildren();
    this.previous = this.text();
    this.startTicker();
  };

  mounted(): void {
    super.mounted();

    this.valueEl = this.parts.value ?? null;
    this.visualEl = this.parts.visual ?? null;
    this.previous = this.text();
    this.mode = readMode(this.el);
    this.el.addEventListener(REPLAY_EVENT, this.replay);
    this.reduced = window.matchMedia?.("(prefers-reduced-motion: reduce)").matches ?? false;

    if (this.mode === null || this.visualEl === null) return;

    if (this.mode === "ticker") {
      if (this.reduced) {
        this.dispatchFinish(this.currentValue());
      } else {
        this.observe();
      }
    }
  }

  updated(): void {
    this.refreshParts();
    this.valueEl = this.parts.value ?? this.valueEl;

    if (this.mode !== "roll" || this.visualEl === null) return;

    const next = this.text();
    const previous = this.previous;
    this.previous = next;

    if (next === previous) return;

    if (this.reduced) {
      this.dispatchFinish(this.currentValue());
      return;
    }

    this.roll(previous, next);
  }

  destroyed(): void {
    this.el.removeEventListener(REPLAY_EVENT, this.replay);
    this.observer?.disconnect();
    this.observer = null;
    this.reset();
    this.el.removeAttribute("data-animated");
    this.el.removeAttribute("data-animating");
    this.visualEl?.replaceChildren();
  }

  // Ticker

  private observe(): void {
    if (typeof IntersectionObserver === "undefined") {
      this.startTicker();
      return;
    }

    this.observer = new IntersectionObserver((entries) => {
      if (!entries.some((entry) => entry.isIntersecting)) return;

      this.observer?.disconnect();
      this.observer = null;
      this.startTicker();
    });

    this.observer.observe(this.el);
  }

  private startTicker(): void {
    const target = this.currentValue();
    const start = readNumber(this.el, "startValue", 0);
    const duration = readNumber(this.el, "duration", 800);
    const delay = readNumber(this.el, "delay", 0);
    if (this.reduced || start === target || duration <= 0) {
      this.dispatchFinish(target);
      return;
    }

    const begin = () => this.tick(start, target, duration);

    if (delay > 0) {
      this.timer = setTimeout(begin, delay);
    } else {
      begin();
    }
  }

  private tick(start: number, target: number, duration: number): void {
    let formatter: Intl.NumberFormat;

    try {
      formatter = this.formatter();
    } catch {
      this.dispatchFinish(target);
      return;
    }

    this.el.setAttribute("data-animated", "");
    this.el.setAttribute("data-animating", "");

    if (this.visualEl) this.visualEl.textContent = formatter.format(start);

    let started: number | null = null;

    const step = (now: number) => {
      if (started === null) started = now;

      const progress = Math.min(1, (now - started) / duration);

      if (progress >= 1) {
        this.finish(target);
        return;
      }

      const eased = 1 - Math.pow(1 - progress, 3);

      if (this.visualEl) {
        this.visualEl.textContent = formatter.format(start + (target - start) * eased);
      }

      this.frame = requestAnimationFrame(step);
    };

    this.frame = requestAnimationFrame(step);
  }

  private formatter(): Intl.NumberFormat {
    const data = this.el.dataset;
    const style = data.format === "currency" || data.format === "percent" ? data.format : "decimal";

    const options: Intl.NumberFormatOptions = {
      style,
      useGrouping: data.useGrouping !== "false",
    };

    if (data.currency) options.currency = data.currency;

    if (data.currencyDisplay) {
      options.currencyDisplay =
        data.currencyDisplay === "narrow_symbol"
          ? "narrowSymbol"
          : (data.currencyDisplay as CurrencyDisplay);
    }

    const minimum = data.minimumFractionDigits;
    if (minimum !== undefined) options.minimumFractionDigits = parseInt(minimum, 10);

    const maximum = data.maximumFractionDigits;
    if (maximum !== undefined) options.maximumFractionDigits = parseInt(maximum, 10);

    if (data.signDisplay) {
      options.signDisplay =
        data.signDisplay === "except_zero"
          ? "exceptZero"
          : (data.signDisplay as "auto" | "always" | "never");
    }

    return new Intl.NumberFormat(data.locale || "en", options);
  }

  // Roll

  private roll(previous: string, next: string): void {
    this.reset();
    this.el.setAttribute("data-animated", "");
    this.el.setAttribute("data-animating", "");

    const duration = readNumber(this.el, "duration", 800);
    const oldDigits = Array.from(previous).filter(isDigit);
    const newDigits = Array.from(next).filter(isDigit);
    const fragment = document.createDocumentFragment();
    let seen = 0;

    for (const char of Array.from(next)) {
      if (!isDigit(char)) {
        fragment.append(document.createTextNode(char));
        continue;
      }

      const fromRight = newDigits.length - seen - 1;
      seen += 1;

      const old = oldDigits[oldDigits.length - 1 - fromRight];

      if (old === undefined || old === char) {
        fragment.append(document.createTextNode(char));
      } else {
        fragment.append(this.column(old, char, duration));
      }
    }

    this.visualEl?.replaceChildren(fragment);

    const target = this.currentValue();

    this.timer = setTimeout(() => {
      this.timer = null;
      this.visualEl?.replaceChildren(document.createTextNode(next));
      this.el.removeAttribute("data-animating");
      this.dispatchFinish(target);
    }, duration + 50);
  }

  /**
   * One rolling digit: a clipped column over a strip of `0..9` twice, so a
   * decreasing digit rolls forward through the wrap instead of jumping back.
   * The start position is set before the browser paints and the end position
   * on the next frame, which lets the CSS transition run.
   */
  private column(previous: string, next: string, duration: number): HTMLSpanElement {
    const column = document.createElement("span");
    column.dataset.part = "column";

    const strip = document.createElement("span");
    strip.dataset.part = "strip";
    strip.style.transitionDuration = `${duration}ms`;

    for (const digit of [...DIGITS, ...DIGITS]) {
      const cell = document.createElement("span");
      cell.dataset.part = "digit";
      cell.textContent = digit;
      strip.append(cell);
    }

    const down = digitValue(next) < digitValue(previous);
    const start = digitValue(previous) + (down ? DIGITS.length : 0);
    const end = digitValue(next) + (down ? DIGITS.length : 0);

    strip.style.transform = `translateY(${-start}em)`;
    column.append(strip);

    requestAnimationFrame(() => {
      strip.style.transform = `translateY(${-end}em)`;
    });

    return column;
  }

  // Shared

  private finish(value: number): void {
    this.reset();
    this.el.setAttribute("data-animated", "");
    this.el.removeAttribute("data-animating");
    this.visualEl?.replaceChildren(document.createTextNode(this.text()));
    this.dispatchFinish(value);
  }

  private dispatchFinish(value: number): void {
    this.el.dispatchEvent(
      new CustomEvent(FINISH_EVENT, { detail: { value }, bubbles: true }),
    );
  }

  private reset(): void {
    if (this.frame !== 0) {
      cancelAnimationFrame(this.frame);
      this.frame = 0;
    }

    if (this.timer !== null) {
      clearTimeout(this.timer);
      this.timer = null;
    }
  }

  private text(): string {
    return this.valueEl?.textContent?.trim() ?? "";
  }

  private currentValue(): number {
    return readNumber(this.el, "value", 0);
  }
}
