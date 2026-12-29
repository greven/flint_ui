// Shell Playground hook: theme preview, keyboard shortcuts (d = toggle scheme,
// s = open settings), and cleanup on destroy. Extracted from the LiveView
// template to keep the render function focused on structure.
export const ShellPlayground = {
  mounted() {
    this.controller = new AbortController();
    const root = document.documentElement;
    this.previousInline = root.style.cssText;

    const defaults = this.themeData().defaults;
    const storedAttr = (key, fallback) => {
      const stored = localStorage.getItem(key);
      return stored && stored !== fallback ? stored : null;
    };
    this.previousAttrs = [
      ["data-theme", storedAttr("phx:preset", defaults.theme)],
      ["data-color-scheme", storedAttr("phx:scheme", defaults.scheme)],
      ["data-palette", storedAttr("phx:palette", defaults.palette)],
      ["data-icon-set", storedAttr("phx:icon-set", defaults.icon_set)],
    ];
    this.applyTheme();

    window.addEventListener(
      "keydown",
      (event) => {
        const target = event.target;
        if (
          target instanceof HTMLElement &&
          (target.isContentEditable ||
            ["INPUT", "TEXTAREA", "SELECT"].includes(target.tagName))
        ) {
          return;
        }

        if (event.metaKey || event.ctrlKey || event.altKey || event.shiftKey || event.repeat) {
          return;
        }

        const key = event.key.toLowerCase();

        if (key === "d") {
          event.preventDefault();
          const current =
            document.querySelector("#shell-playground")?.getAttribute("data-color-scheme") ||
            "system";
          const resolved =
            current === "system"
              ? window.matchMedia("(prefers-color-scheme: dark)").matches
                ? "dark"
                : "light"
              : current;
          this.pushEvent("shell_setting", {
            id: "shell-scheme",
            value: resolved === "dark" ? "light" : "dark",
          });
        } else if (key === "s") {
          event.preventDefault();
          document.querySelector("#shell-settings-trigger")?.click();
        }
      },
      { signal: this.controller.signal },
    );
  },

  updated() {
    this.applyTheme();
  },

  destroyed() {
    this.controller.abort();
    const root = document.documentElement;
    root.style.cssText = this.previousInline;
    for (const [attr, value] of this.previousAttrs) {
      if (value === null) {
        root.removeAttribute(attr);
      } else {
        root.setAttribute(attr, value);
      }
    }
  },

  applyTheme() {
    const theme = this.el.getAttribute("data-playground-theme") || "default";
    if (theme === this.appliedTheme) return;
    this.appliedTheme = theme;
    const data = this.themeData();
    const settings = { ...(data.themePresets[theme] || data.themePresets.default) };
    // The playground scopes its own scheme control to its root element,
    // so leave the page's scheme and icon set untouched.
    const root = document.documentElement;
    settings.scheme = root.getAttribute("data-color-scheme") || settings.scheme;
    settings.icon_set = root.getAttribute("data-icon-set") || settings.icon_set;
    window.dispatchEvent(new CustomEvent("phx:preview-theme", { detail: settings }));
  },

  themeData() {
    return JSON.parse(document.getElementById("flint-theme-data").textContent);
  },
};
