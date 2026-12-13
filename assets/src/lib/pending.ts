/** Cancels activation clicks on pending/disabled buttons and toggles; server handlers must still guard. */

const CONTROL_SELECTOR = ':is([data-element="button"], [data-element="toggle"])';
const PENDING_SELECTOR = `${CONTROL_SELECTOR}[data-loading]`;
const DISABLED_SELECTOR = `${CONTROL_SELECTOR}[data-disabled]`;
const CLICK_SELECTOR = `${PENDING_SELECTOR}, ${DISABLED_SELECTOR}`;

const PENDING_SUBMIT_SELECTOR = [
  `${PENDING_SELECTOR}[type="submit"]`,
  `${PENDING_SELECTOR}:not([type])`,
  `${PENDING_SELECTOR}[data-pending-submit]`,
].join(",");

let installed = false;

function closestFor(target: EventTarget | null, selector: string): Element | null {
  if (!(target instanceof Element)) return null;
  return target.closest(selector);
}

function pendingFor(target: EventTarget | null): Element | null {
  return closestFor(target, PENDING_SELECTOR);
}

function handleClick(event: MouseEvent): void {
  if (!closestFor(event.target, CLICK_SELECTOR)) return;
  event.preventDefault();
  event.stopImmediatePropagation();
}

function pendingSubmitter(event: SubmitEvent): Element | null {
  const submitter = event.submitter;
  if (submitter) return pendingFor(submitter);

  // Synthetic submits may omit the submitter; check for a pending submit button instead.
  return event.target instanceof Element
    ? event.target.querySelector(PENDING_SUBMIT_SELECTOR)
    : null;
}

function handleSubmit(event: SubmitEvent): void {
  if (!pendingSubmitter(event)) return;
  event.preventDefault();
  event.stopImmediatePropagation();
}

export function installPendingGuard(): void {
  if (installed || typeof document === "undefined") return;
  installed = true;
  document.addEventListener("click", handleClick, true);
  document.addEventListener("submit", handleSubmit, true);
}
