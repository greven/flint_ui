/** Buffered corridor keeping a submenu open while the pointer crosses the gap to it. */

export interface Point {
  x: number;
  y: number;
}

/** How far the corridor extends beyond the pointer path and the panel edge. */
export const GRACE_BUFFER = 12;

/** Corridor between `exit` and the near edge of `target`; empty for a zero-sized target. */
export function getGracePolygon(
  exit: Point,
  trigger: DOMRect,
  target: DOMRect,
  buffer = GRACE_BUFFER,
): Point[] {
  if (target.width === 0 && target.height === 0) return [];

  const triggerX = trigger.left + trigger.width / 2;
  const triggerY = trigger.top + trigger.height / 2;
  const targetX = target.left + target.width / 2;
  const targetY = target.top + target.height / 2;

  // Larger center delta picks the axis toward the trigger; apex sits behind the exit point.
  if (Math.abs(targetX - triggerX) >= Math.abs(targetY - triggerY)) {
    const edge = targetX >= triggerX ? target.left : target.right;
    const apexX = exit.x + (targetX >= triggerX ? -buffer : buffer);

    return [
      { x: apexX, y: exit.y - buffer },
      { x: edge, y: target.top - buffer },
      { x: edge, y: target.bottom + buffer },
      { x: apexX, y: exit.y + buffer },
    ];
  }

  const edge = targetY >= triggerY ? target.top : target.bottom;
  const apexY = exit.y + (targetY >= triggerY ? -buffer : buffer);

  return [
    { x: exit.x - buffer, y: apexY },
    { x: target.left - buffer, y: edge },
    { x: target.right + buffer, y: edge },
    { x: exit.x + buffer, y: apexY },
  ];
}

/** Ray-casting containment; boundary handling is approximate. */
export function isPointInPolygon(point: Point, polygon: Point[]): boolean {
  let inside = false;

  for (let i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
    const a = polygon[i];
    const b = polygon[j];

    if (!a || !b) continue;

    const crosses = a.y > point.y !== b.y > point.y;
    const edgeX = ((b.x - a.x) * (point.y - a.y)) / (b.y - a.y) + a.x;

    if (crosses && point.x < edgeX) inside = !inside;
  }

  return inside;
}
