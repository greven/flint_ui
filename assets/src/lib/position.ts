import {
  arrow,
  autoUpdate,
  computePosition,
  flip,
  offset,
  shift,
  type Middleware,
  type Placement as FloatingPlacement,
} from "@floating-ui/dom";

export type Side = "top" | "bottom" | "left" | "right";

export type Align = "start" | "center" | "end";

/** Resolved placement after collision handling; may differ from the requested one. */
export interface Placement {
  side: Side;
  align: Align;
}

export interface PositionOptions {
  /** Preferred side. Defaults to `"top"`. */
  placement?: Side;
  /** Preferred alignment. Defaults to `"center"`. */
  align?: Align;
  /** Gap between the reference and the floating element, in pixels. */
  offset?: number;
  /** Viewport padding every collision middleware keeps free, in pixels. */
  padding?: number;
  /** Optional arrow element to keep aligned with the reference. */
  arrow?: HTMLElement | null;
  /** Namespace for `--_fl-{prefix}-arrow-{x,y}`. */
  arrowVarPrefix?: string;
  /**
   * Optional element to align over the reference instead of aligning the
   * floating edges. The getter runs on every update so patched content is
   * followed. Falls back to normal placement when the result does not fit.
   */
  anchorItem?: (() => HTMLElement | null) | null;
  /**
   * Optional element the anchor item aligns against, such as the trigger's
   * text box. Defaults to the reference element.
   */
  anchorReference?: (() => HTMLElement | null) | null;
}

export interface Positioner {
  /** Positions once, then tracks scroll/resize/layout shifts. */
  start(): Promise<void>;
  /** Stops tracking. The floating element keeps its last position. */
  stop(): void;
  update(): Promise<void>;
  /** Re-applies the last computed position without measuring again. */
  restore(): void;
  placement(): Placement;
}

const DEFAULT_OFFSET = 6;
const DEFAULT_PADDING = 5;
const ARROW_PADDING = 6;

function toFloatingPlacement(side: Side, align: Align): FloatingPlacement {
  return align === "center" ? side : (`${side}-${align}` as FloatingPlacement);
}

function parsePlacement(value: string, fallbackAlign: Align): Placement {
  const [side, align] = value.split("-") as [Side, Align | undefined];

  return { side, align: align ?? fallbackAlign };
}

/** Positions a floating element next to a reference element. */
export function createPositioner(
  reference: HTMLElement,
  floating: HTMLElement,
  options: PositionOptions = {},
): Positioner {
  const {
    placement: requestedSide = "top",
    align: requestedAlign = "center",
    offset: gap = DEFAULT_OFFSET,
    padding = DEFAULT_PADDING,
    arrow: arrowElement = null,
    arrowVarPrefix = "floating",
    anchorItem = null,
    anchorReference = null,
  } = options;

  let resolved: Placement = { side: requestedSide, align: requestedAlign };
  let stopTracking: (() => void) | null = null;
  let lastPosition: {
    x: number;
    y: number;
    side: Side;
    align: Align;
    itemAligned: boolean;
    bleed: number;
  } | null = null;
  let lastArrow: { x?: number; y?: number } | undefined;

  function middleware(): Middleware[] {
    const list: Middleware[] = [offset(gap), flip({ padding }), shift({ padding })];

    if (arrowElement) {
      list.push(arrow({ element: arrowElement, padding: ARROW_PADDING }));
    }

    return list;
  }

  function applyArrow(data: { x?: number; y?: number } | undefined): void {
    lastArrow = data;

    if (!arrowElement) return;

    if (typeof data?.x === "number") {
      floating.style.setProperty(`--_fl-${arrowVarPrefix}-arrow-x`, `${Math.round(data.x)}px`);
    }

    if (typeof data?.y === "number") {
      floating.style.setProperty(`--_fl-${arrowVarPrefix}-arrow-y`, `${Math.round(data.y)}px`);
    }
  }

  function fitsViewport(x: number, y: number, bleed: number): boolean {
    const { width, height } = floating.getBoundingClientRect();

    return (
      x >= padding &&
      y >= padding &&
      x + width + bleed <= window.innerWidth - padding &&
      y + height <= window.innerHeight - padding
    );
  }

  function itemPosition(item: HTMLElement): { x: number; y: number; bleed: number } | null {
    const controlRect = reference.getBoundingClientRect();
    const target = anchorReference?.() ?? reference;
    const targetRect = target.getBoundingClientRect();
    const floatingRect = floating.getBoundingClientRect();
    const itemRect = item.getBoundingClientRect();

    // A hidden anchor (for example, an option inside a display:none listbox) has no
    // box to align to, and measuring it would make the floating position feedback on
    // itself. Fall back to regular placement until it has layout again.
    if (itemRect.width === 0 && itemRect.height === 0) return null;

    const itemCenter = itemRect.top + itemRect.height / 2 - floatingRect.top;
    const desiredX = targetRect.left - (itemRect.left - floatingRect.left);
    const x = Math.min(desiredX, controlRect.left);
    const y = targetRect.top + targetRect.height / 2 - itemCenter;
    const bleed = Math.max(0, controlRect.left - x);

    return fitsViewport(x, y, bleed) ? { x, y, bleed } : null;
  }

  function applyPosition(
    x: number,
    y: number,
    side: Side,
    align: Align,
    itemAligned: boolean,
    bleed: number,
  ): void {
    lastPosition = { x, y, side, align, itemAligned, bleed };

    floating.style.position = "fixed";
    floating.style.inset = "auto";
    floating.style.margin = "0";

    if (itemAligned) {
      // Layout positioning keeps the aligned text on the same subpixel grid as the trigger.
      floating.style.transform = "none";
      floating.style.left = `${x}px`;
      floating.style.top = `${y}px`;
    } else {
      floating.style.transform = `translate3d(${Math.round(x)}px, ${Math.round(y)}px, 0)`;
      floating.style.left = "0";
      floating.style.top = "0";
    }

    resolved = { side, align };

    floating.dataset.side = side;
    floating.dataset.align = align;
    floating.toggleAttribute("data-item-aligned", itemAligned);

    if (itemAligned) {
      floating.style.setProperty("--_fl-item-align-bleed", `${bleed}px`);
    } else {
      floating.style.removeProperty("--_fl-item-align-bleed");
    }
  }

  async function update(): Promise<void> {
    const item = anchorItem?.() ?? null;
    const anchored = item ? itemPosition(item) : null;

    if (anchored) {
      applyPosition(anchored.x, anchored.y, "bottom", "start", true, anchored.bleed);
      return;
    }

    const result = await computePosition(reference, floating, {
      strategy: "fixed",
      placement: toFloatingPlacement(requestedSide, requestedAlign),
      middleware: middleware(),
    });

    const placement = parsePlacement(result.placement, requestedAlign);

    applyPosition(result.x, result.y, placement.side, placement.align, false, 0);

    applyArrow(result.middlewareData.arrow);
  }

  async function start(): Promise<void> {
    stop();
    await update();

    stopTracking = autoUpdate(
      reference,
      floating,
      () => {
        void update();
      },
      {
        ancestorScroll: true,
        ancestorResize: true,
        elementResize: true,
        layoutShift: true,
        animationFrame: false,
      },
    );
  }

  function stop(): void {
    stopTracking?.();
    stopTracking = null;
  }

  function restore(): void {
    if (lastPosition) {
      const { x, y, side, align, itemAligned, bleed } = lastPosition;
      applyPosition(x, y, side, align, itemAligned, bleed);
    }

    applyArrow(lastArrow);
  }

  return {
    start,
    stop,
    update,
    restore,
    placement: () => resolved,
  };
}
