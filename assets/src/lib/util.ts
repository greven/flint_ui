/** Reads a CSS length (`px`/`rem`/`em` or unitless), falling back when it cannot be reduced. */
export function readCssLength(el: HTMLElement, property: string, fallback = 0): number {
  const raw = getComputedStyle(el).getPropertyValue(property).trim();
  const value = Number.parseFloat(raw);

  if (!Number.isFinite(value)) return fallback;

  if (raw.endsWith("rem")) {
    const rootSize = Number.parseFloat(getComputedStyle(document.documentElement).fontSize);

    return Number.isFinite(rootSize) ? value * rootSize : value * 16;
  }

  if (raw.endsWith("em")) {
    const localSize = Number.parseFloat(getComputedStyle(el).fontSize);

    return Number.isFinite(localSize) ? value * localSize : value * 16;
  }

  return value;
}

/** Calls `callback` once all animations on `el` complete or time out. */
export function awaitAnimations(el: HTMLElement, callback: () => void): void {
  awaitAnimationsPromise(el).then(callback).catch(callback);
}

/** Resolves when all animations complete, or after `maxTimeout`; resolves next frame when idle. */
export function awaitAnimationsPromise(el: HTMLElement, maxTimeout = 5000): Promise<void> {
  return new Promise<void>((resolve) => {
    requestAnimationFrame(() => {
      const animations = el.getAnimations();
      if (animations.length === 0) {
        resolve();
        return;
      }

      const timeout = setTimeout(() => resolve(), maxTimeout);

      Promise.all(animations.map((a) => a.finished))
        .then(() => {
          clearTimeout(timeout);
          resolve();
        })
        .catch(() => {
          clearTimeout(timeout);
          resolve();
        });
    });
  });
}
