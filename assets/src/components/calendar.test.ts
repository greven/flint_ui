import { afterEach, describe, expect, it, vi } from "vitest";
import { Calendar } from "./calendar";

const mounted: Calendar[] = [];

function setup(values: string[] = [], onChange = "calendar_changed") {
  document.body.innerHTML = `
    <div
      id="calendar"
      data-element="calendar"
      data-part="root"
      data-calendar
      data-selection="single"
      data-values='${JSON.stringify(values)}'
      data-view="day"
      data-locale="en-US"
      data-week-start="1"
      data-weekday-format="two_letter"
      data-today="2026-12-07"
      data-month="2026-12-01"
      data-disabled-dates="[]"
      data-on-change="${onChange}"
      phx-hook="FlintUI.Calendar"
    >
      <div data-part="view" id="calendar-view" phx-update="ignore"></div>
    </div>
  `;

  const el = document.getElementById("calendar") as HTMLElement;
  const view = {
    isDead: false,
    liveSocket: { transitions: { addAsyncTransition: () => undefined } },
  };

  const hook = new Calendar(view as never, el);
  hook.mounted();
  mounted.push(hook);

  const pushEvent = vi.spyOn(hook, "pushEvent").mockImplementation(async () => {});

  return { el, hook, pushEvent };
}

function click(target: Element): void {
  target.dispatchEvent(new MouseEvent("click", { bubbles: true, cancelable: true }));
}

afterEach(() => {
  mounted.splice(0).forEach((hook) => hook.destroyed());
  document.body.innerHTML = "";
});

describe("calendar hook", () => {
  it("pushes the changed values when a day is selected", () => {
    const { el, pushEvent } = setup();

    click(el.querySelector('[data-part="day"][data-date="2026-12-15"]')!);

    expect(pushEvent).toHaveBeenCalledWith("calendar_changed", {
      id: "calendar",
      selection: "single",
      values: ["2026-12-15"],
    });
  });

  it("reads the weekday format from the root", () => {
    const { el } = setup();

    expect(el.querySelector('[data-part="weekday"]')!.textContent).toBe("Mo");
  });

  it("applies a server value change to the grid", () => {
    const { el, hook } = setup(["2026-12-06"]);

    el.dataset.values = JSON.stringify(["2026-12-15"]);
    hook.updated();

    expect(
      el.querySelector('[data-part="day"][data-date="2026-12-15"]')!.hasAttribute("data-selected"),
    ).toBe(true);
    expect(
      el.querySelector('[data-part="day"][data-date="2026-12-06"]')!.hasAttribute("data-selected"),
    ).toBe(false);
  });
});
