import { awaitAnimationsPromise } from "./util";

/** Private `LiveSocket` member; the public type omits it but the runtime has it. */
interface TransitionSet {
  addAsyncTransition(promise: Promise<void>): void;
}

interface LiveSocketLike {
  transitions?: TransitionSet;
}

interface PresenceOptions {
  liveSocket: LiveSocketLike;
  cssVarPrefix?: string;
  /** Runs while frozen, after size is measured; flip `data-state` here. */
  applyState?: () => void;
}

interface PresenceResult {
  done: Promise<void>;
}

/** Freeze, measure into `--_fl-{prefix}-{height,width}`, release keyframes, await them (joins LiveView's async transition lock when present). */
export function animatePresence(el: HTMLElement, opts: PresenceOptions): PresenceResult {
  const { liveSocket, cssVarPrefix = "presence", applyState } = opts;

  // Freeze so measuring cannot start the wrong keyframes.
  el.style.animationName = "none";

  // Natural content size even when clipped.
  el.style.setProperty(`--_fl-${cssVarPrefix}-height`, `${el.scrollHeight}px`);
  el.style.setProperty(`--_fl-${cssVarPrefix}-width`, `${el.scrollWidth}px`);

  applyState?.();
  el.style.animationName = "";

  const done = awaitAnimationsPromise(el);

  const transitions = liveSocket.transitions;
  if (transitions && typeof transitions.addAsyncTransition === "function") {
    transitions.addAsyncTransition(done);
  }

  return { done };
}
