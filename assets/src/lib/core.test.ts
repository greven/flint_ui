import { afterEach, describe, expect, it, vi } from "vitest";
import {
  COMMAND_EVENT,
  COMMAND_RESULT_EVENT,
  FlintHook,
  commandError,
  dispatchCommand,
} from "./core";
import type { CommandContext, CommandResult, CommandTable } from "./core";

class TestHook extends FlintHook {
  static component = "widget";

  seen: Array<{
    payload: Record<string, unknown>;
    context: CommandContext;
    result?: CommandResult;
  }> = [];

  table: CommandTable = {};

  protected commands(): CommandTable {
    return this.table;
  }
}

class DescendantHook extends TestHook {
  static component = "widget";
  static commandTargetsDescendants = true;
}

let hooks: TestHook[] = [];

function setup(table: CommandTable = {}, Hook: typeof TestHook = TestHook, id = "widget-1") {
  document.body.innerHTML = `<div id="${id}"></div>`;
  const el = document.getElementById(id) as HTMLElement;
  const view = {
    isDead: false,
    liveSocket: {},
    pushHookEvent: vi.fn(() => Promise.resolve({ reply: null, ref: 0 })),
  };

  const hook = new Hook(view as never, el);
  hook.table = table;
  hook.mounted();
  hooks.push(hook);
  const pushEvent = vi.spyOn(hook, "pushEvent").mockResolvedValue(undefined);

  return { el, hook, view, pushEvent };
}

function serverCommand(envelope: Record<string, unknown>) {
  window.dispatchEvent(
    new CustomEvent("phx:fl:command", {
      detail: {
        component: "widget",
        id: "widget-1",
        command: "ping",
        payload: {},
        source: "server",
        notify: false,
        force: false,
        result_event: null,
        ref: null,
        ...envelope,
      },
    }),
  );
}

afterEach(() => {
  hooks.forEach((hook) => hook.destroyed());
  hooks = [];
  document.body.innerHTML = "";
  vi.restoreAllMocks();
});

describe("FlintHook command protocol", () => {
  it("routes client commands to the matching component root with client defaults", () => {
    const seen: TestHook["seen"] = [];
    const { el } = setup({
      ping: (payload, context) => {
        seen.push({ payload, context });
        return { ok: true, result: { pong: payload.value } };
      },
    });

    const resultListener = vi.fn();
    el.addEventListener(COMMAND_RESULT_EVENT, resultListener);

    dispatchCommand(el, "widget", "ping", { value: 3 });

    expect(seen).toHaveLength(1);
    expect(seen[0]?.payload).toEqual({ value: 3 });
    expect(seen[0]?.context).toMatchObject({
      component: "widget",
      id: "widget-1",
      command: "ping",
      source: "client",
      notify: true,
      force: false,
    });
    expect(resultListener).toHaveBeenCalledTimes(1);
    expect(resultListener.mock.calls[0]?.[0].detail).toMatchObject({
      component: "widget",
      id: "widget-1",
      command: "ping",
      ok: true,
      source: "client",
      result: { pong: 3 },
    });
  });

  it("ignores commands for another component or target", () => {
    const { el } = setup();
    const handler = vi.fn(() => ({ ok: true as const }));
    const { el: ownEl } = setup({ ping: handler });

    el.dispatchEvent(
      new CustomEvent(COMMAND_EVENT, {
        detail: { component: "other", command: "ping" },
        bubbles: true,
      }),
    );
    ownEl.dispatchEvent(new CustomEvent(COMMAND_EVENT, { detail: {}, bubbles: true }));

    expect(handler).not.toHaveBeenCalled();
  });

  it("stops accepted client commands from bubbling to nested instances", () => {
    document.body.innerHTML = `
      <div id="widget-1">
        <div id="widget-2"></div>
      </div>
    `;
    const outerEl = document.getElementById("widget-1") as HTMLElement;
    const innerEl = document.getElementById("widget-2") as HTMLElement;
    const view = { isDead: false, liveSocket: {} };
    const outerHandler = vi.fn(() => ({ ok: true as const }));
    const innerHandler = vi.fn(() => ({ ok: true as const }));
    const outer = new DescendantHook(view as never, outerEl);
    const inner = new DescendantHook(view as never, innerEl);
    outer.table = { ping: outerHandler };
    inner.table = { ping: innerHandler };
    outer.mounted();
    inner.mounted();
    hooks.push(outer, inner);

    dispatchCommand(innerEl, "widget", "ping");

    expect(innerHandler).toHaveBeenCalledTimes(1);
    expect(outerHandler).not.toHaveBeenCalled();
  });

  it("routes server commands by component and id after LiveView patches", () => {
    const seen: TestHook["seen"] = [];
    const { pushEvent } = setup({
      ping: (payload, context) => {
        seen.push({ payload, context });
        return { ok: true, result: { count: 1 } };
      },
    });

    serverCommand({ id: "other", command: "ping" });
    serverCommand({ component: "other", command: "ping" });
    expect(seen).toHaveLength(0);

    serverCommand({
      command: "ping",
      payload: { value: "x" },
      result_event: "ping_result",
      ref: "r-7",
    });

    expect(seen).toHaveLength(1);
    expect(seen[0]?.context).toMatchObject({
      source: "server",
      notify: false,
      force: false,
    });
    expect(pushEvent).toHaveBeenCalledWith("ping_result", {
      component: "widget",
      id: "widget-1",
      command: "ping",
      ok: true,
      source: "server",
      result: { count: 1 },
      ref: "r-7",
    });
  });

  it("allows explicit notify and force overrides", () => {
    const seen: TestHook["seen"] = [];
    const { el } = setup({
      ping: (_payload, context) => {
        seen.push({ payload: {}, context });
        return { ok: true };
      },
    });

    dispatchCommand(el, "widget", "ping", {}, { notify: false, force: true });
    expect(seen[0]?.context).toMatchObject({
      source: "client",
      notify: false,
      force: true,
    });

    serverCommand({ notify: true, force: true });
    expect(seen[1]?.context).toMatchObject({
      source: "server",
      notify: true,
      force: true,
    });
  });

  it("reports unknown, rejected, and thrown commands and pushes opt-in results", () => {
    const warn = vi.spyOn(console, "warn").mockImplementation(() => {});
    const error = vi.spyOn(console, "error").mockImplementation(() => {});
    const results: Array<Record<string, unknown>> = [];
    const { el, pushEvent } = setup({
      reject: () => commandError("disabled", "cannot change"),
      boom: () => {
        throw new Error("kaboom");
      },
    });
    el.addEventListener(COMMAND_RESULT_EVENT, (event) => {
      results.push((event as CustomEvent).detail);
    });

    dispatchCommand(el, "widget", "missing");
    dispatchCommand(el, "widget", "reject", {}, { force: false });
    dispatchCommand(el, "widget", "boom");
    serverCommand({ command: "reject", result_event: "outcome", ref: "r-1" });

    expect(results.map((detail) => [detail.command, detail.ok, detail.reason])).toEqual([
      ["missing", false, "unknown_command"],
      ["reject", false, "disabled"],
      ["boom", false, "error"],
      ["reject", false, "disabled"],
    ]);
    expect(results[1]).toMatchObject({ message: "cannot change", source: "client" });
    expect(results[2]).toMatchObject({ message: "kaboom", source: "client" });
    expect(pushEvent).toHaveBeenCalledTimes(1);
    expect(pushEvent).toHaveBeenCalledWith("outcome", {
      component: "widget",
      id: "widget-1",
      command: "reject",
      ok: false,
      source: "server",
      reason: "disabled",
      message: "cannot change",
      ref: "r-1",
    });
    expect(warn).toHaveBeenCalled();
    expect(error).toHaveBeenCalled();
  });

  it("cleans up DOM and LiveView listeners when destroyed", () => {
    const handler = vi.fn(() => ({ ok: true as const }));
    const { el, hook } = setup({ ping: handler });

    hook.destroyed();

    dispatchCommand(el, "widget", "ping");
    serverCommand({ command: "ping" });
    expect(handler).not.toHaveBeenCalled();
  });
});
