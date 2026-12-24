import { describe, expect, it } from "vitest";
import { contracts } from "./contracts.gen";
import { hooks } from "./hooks";

// A stub `this` that absorbs any property access or call, so a hook's
// commands() table can be read without mounting the hook: the table's
// handlers are arrow functions that capture `this` but are not invoked here.
const stub: unknown = new Proxy(function () {}, {
  get: () => stub,
  apply: () => stub,
});

type HookClass = {
  component?: string;
  prototype: { commands: (this: unknown) => Record<string, unknown> };
};

const hookClass = (hook: string) =>
  hooks[hook as keyof typeof hooks] as unknown as HookClass;

describe("behavior contracts", () => {
  for (const [name, contract] of Object.entries(contracts)) {
    describe(name, () => {
      it("is registered in the hooks registry", () => {
        expect(hooks).toHaveProperty(contract.hook);
      });

      it("matches the hook's component slug", () => {
        const Hook = hookClass(contract.hook);
        if (Hook.component) expect(Hook.component).toBe(contract.component);
      });

      it("implements exactly the contracted commands", () => {
        const table = hookClass(contract.hook).prototype.commands.call(stub);
        expect(Object.keys(table).sort()).toEqual([...contract.commands].sort());
      });
    });
  }

  it("every command-capable hook has a contract", () => {
    for (const [hookName, Hook] of Object.entries(hooks)) {
      if (!(Hook as unknown as HookClass).component) continue;
      const entry = Object.values(contracts).find((c) => c.hook === hookName);
      expect(entry, `missing contract for ${hookName}`).toBeDefined();
    }
  });
});
