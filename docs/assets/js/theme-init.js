// Deferred theme initialization. Reads configuration from the JSON data island
// emitted by the root layout, applies custom property overrides from
// localStorage, and wires up cross-tab sync + LiveView preview events.
// The critical data-* attributes (scheme, theme, palette, icon-set) are
// already set by the tiny inline script in <head> before first paint.
(() => {
  const dataEl = document.getElementById("flint-theme-data");
  if (!dataEl) return;

  const data = JSON.parse(dataEl.textContent);
  const {
    defaults,
    neutralRamps,
    primaryHues,
    hueRoles,
    fonts,
    fontFields,
    fontStorageKeys,
    neutralShades,
    hueSuffixes,
    iconSets,
    presetSchema,
    themePresets,
    crankDeclarations,
    crankBaselineDeclarations,
    crankFields,
    maxCodeLength,
  } = data;

  const root = document.documentElement;
  const presetBase62 =
    "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz";
  const sharedParams = window.location.pathname.endsWith("/themes")
    ? new URLSearchParams(window.location.search)
    : null;

  const decodePreset = (code) => {
    if (
      !code ||
      code.length < 2 ||
      code.length > maxCodeLength ||
      code[0] !== presetSchema.version
    ) {
      return null;
    }
    // BigInt: preset codes pack up to 92 bits, beyond double precision.
    let bits = 0n;
    for (const character of code.slice(1)) {
      const digit = presetBase62.indexOf(character);
      if (digit === -1) return null;
      bits = bits * 62n + BigInt(digit);
    }
    const settings = {};
    let offset = 0;
    for (const field of presetSchema.fields) {
      const mask = (1n << BigInt(field.bits)) - 1n;
      const index = Number((bits >> BigInt(offset)) & mask);
      settings[field.key] = field.values[index] ?? field.values[0];
      offset += field.bits;
    }
    if ((bits >> BigInt(offset)) !== 0n) return null;
    return settings;
  };

  const sharedPreset = sharedParams ? decodePreset(sharedParams.get("preset")) : null;
  const shared = sharedPreset !== null;
  const initialValue = (field, stored) =>
    shared ? sharedPreset[field] ?? defaults[field] : stored;

  // The effective default for a field is what the active theme preset
  // sets (or the global default when no theme overrides it).
  const effectiveDefault = (field) => {
    const theme = root.getAttribute("data-theme");
    if (theme && themePresets[theme]) {
      return themePresets[theme][field] ?? defaults[field];
    }
    return defaults[field];
  };

  // During initialization, fields without a stored user preference should
  // compare against the global default (letting theme CSS apply cleanly).
  let initializing = true;
  const compareDefault = (field, key) => {
    if (initializing && localStorage.getItem(key) === null) return defaults[field];
    return effectiveDefault(field);
  };

  const setScheme = (scheme, persist = true) => {
    if (scheme === "system") {
      if (persist) localStorage.removeItem("phx:scheme");
      root.removeAttribute("data-color-scheme");
    } else {
      if (persist) localStorage.setItem("phx:scheme", scheme);
      root.setAttribute("data-color-scheme", scheme);
    }
  };
  const setPreset = (preset, persist = true) => {
    if (!preset || preset === "default") {
      if (persist) localStorage.removeItem("phx:preset");
      root.removeAttribute("data-theme");
    } else {
      if (persist) localStorage.setItem("phx:preset", preset);
      root.setAttribute("data-theme", preset);
    }
  };
  const setPalette = (palette, persist = true) => {
    if (!palette || palette === defaults.palette) {
      if (persist) localStorage.removeItem("phx:palette");
      root.removeAttribute("data-palette");
    } else {
      if (persist) localStorage.setItem("phx:palette", palette);
      root.setAttribute("data-palette", palette);
    }
  };
  const setIconSet = (iconSet, persist = true) => {
    if (!iconSet || iconSet === "lucide" || !iconSets.includes(iconSet)) {
      if (persist) localStorage.removeItem("phx:icon-set");
      root.removeAttribute("data-icon-set");
    } else {
      if (persist) localStorage.setItem("phx:icon-set", iconSet);
      root.setAttribute("data-icon-set", iconSet);
    }
  };
  const setRadius = (radius, persist = true) => {
    if (!radius || radius === compareDefault("radius", "phx:radius")) {
      if (persist) localStorage.removeItem("phx:radius");
      root.style.removeProperty("--fl-radius");
    } else {
      if (persist) localStorage.setItem("phx:radius", radius);
      root.style.setProperty("--fl-radius", radius);
    }
  };
  const setHueRole = (role, hue, persist = true) => {
    if (!hue || hue === compareDefault(role, `phx:${role}`) || !primaryHues.includes(hue)) {
      if (persist) localStorage.removeItem(`phx:${role}`);
      hueSuffixes.forEach((suffix) =>
        root.style.removeProperty(`--fl-color-${role}${suffix}`),
      );
    } else {
      if (persist) localStorage.setItem(`phx:${role}`, hue);
      hueSuffixes.forEach((suffix) =>
        root.style.setProperty(
          `--fl-color-${role}${suffix}`,
          `var(--fl-color-${hue}${suffix})`,
        ),
      );
    }
  };
  const setNeutral = (neutral, persist = true) => {
    if (!neutral || neutral === compareDefault("neutral", "phx:neutral") || !neutralRamps[neutral]) {
      if (persist) localStorage.removeItem("phx:neutral");
      neutralShades.forEach((shade) =>
        root.style.removeProperty(`--fl-color-gray-${shade}`),
      );
    } else {
      if (persist) localStorage.setItem("phx:neutral", neutral);
      Object.entries(neutralRamps[neutral]).forEach(([property, value]) =>
        root.style.setProperty(property, value),
      );
    }
  };
  const ensureFontStylesheet = (id, font) => {
    if (!font.stylesheet) return;
    if (
      [...document.querySelectorAll("link[data-fl-font]")].some(
        (link) => link.dataset.flFont === id,
      )
    ) {
      return;
    }

    const link = document.createElement("link");
    link.rel = "stylesheet";
    link.dataset.flFont = id;
    link.href = font.stylesheet;
    document.head.appendChild(link);
  };
  const setFont = (field, id, persist = true) => {
    const property = fontFields[field];
    const key = fontStorageKeys[field];
    if (!property || !key) return;

    const font = fonts[id];
    if (font) ensureFontStylesheet(id, font);

    if (!id || id === compareDefault(field, key) || !font || !font.stack) {
      if (persist) localStorage.removeItem(key);
      root.style.removeProperty(property);
    } else {
      if (persist) localStorage.setItem(key, id);
      root.style.setProperty(property, font.stack);
    }
  };
  // Token-layer cranks apply as inline custom properties, like radius and colors.
  const setCrank = (field, value, persist = true, allowBaseline = false) => {
    const key = "phx:" + field.replaceAll("_", "-");
    const declarations = crankDeclarations[field] || {};
    (crankApplied[field] || []).forEach(([prop]) => root.style.removeProperty(prop));
    let pairs = declarations[value] || [];
    if (pairs.length === 0 && allowBaseline && value !== effectiveDefault(field)) {
      pairs = crankBaselineDeclarations[field] || [];
    }
    pairs.forEach(([prop, val]) => root.style.setProperty(prop, val));
    crankApplied[field] = pairs;
    if (persist) {
      if (!value || value === compareDefault(field, key)) localStorage.removeItem(key);
      else localStorage.setItem(key, value);
    }
  };
  const crankApplied = {};

  // --- Initialization ---
  // The inline script already set data-color-scheme, data-theme, data-palette,
  // and data-icon-set from localStorage. Here we apply the custom property
  // overrides. When a shared URL preset is present, it overrides everything.
  if (shared) {
    if (!root.hasAttribute("data-color-scheme")) {
      setScheme(initialValue("scheme", localStorage.getItem("phx:scheme") || defaults.scheme));
    }
    if (!root.hasAttribute("data-theme")) {
      setPreset(initialValue("theme", localStorage.getItem("phx:preset") || defaults.theme));
    }
    if (!root.hasAttribute("data-palette")) {
      setPalette(initialValue("palette", localStorage.getItem("phx:palette") || defaults.palette));
    }
    if (!root.hasAttribute("data-icon-set")) {
      setIconSet(
        initialValue("icon_set", localStorage.getItem("phx:icon-set") || defaults.icon_set),
      );
    }
  }

  setRadius(initialValue("radius", localStorage.getItem("phx:radius") || defaults.radius));
  hueRoles.forEach((role) =>
    setHueRole(
      role,
      initialValue(role, localStorage.getItem(`phx:${role}`) || defaults[role]),
    ),
  );
  setNeutral(initialValue("neutral", localStorage.getItem("phx:neutral") || defaults.neutral));
  Object.keys(fontFields).forEach((field) => {
    const stored = localStorage.getItem(fontStorageKeys[field]) || defaults[field];
    setFont(field, initialValue(field, stored));
  });
  crankFields.forEach((field) => {
    const key = "phx:" + field.replaceAll("_", "-");
    const stored = localStorage.getItem(key);
    setCrank(field, initialValue(field, stored || defaults[field]), true, stored !== null);
  });

  initializing = false;

  // --- Cross-tab sync ---
  window.addEventListener("storage", (e) => {
    if (e.key === "phx:scheme") setScheme(e.newValue || defaults.scheme);
    if (e.key === "phx:preset") setPreset(e.newValue || defaults.theme);
    if (e.key === "phx:palette") setPalette(e.newValue || defaults.palette);
    if (e.key === "phx:icon-set") setIconSet(e.newValue || defaults.icon_set);
    if (e.key === "phx:radius") setRadius(e.newValue || defaults.radius);
    if (e.key === "phx:neutral") setNeutral(e.newValue || defaults.neutral);
    hueRoles.forEach((role) => {
      if (e.key === `phx:${role}`) {
        setHueRole(role, e.newValue || defaults[role]);
      }
    });
    Object.keys(fontFields).forEach((field) => {
      if (e.key === fontStorageKeys[field]) {
        setFont(field, e.newValue || defaults[field]);
      }
    });
    crankFields.forEach((field) => {
      const key = "phx:" + field.replaceAll("_", "-");
      if (e.key === key) setCrank(field, e.newValue || defaults[field], true, true);
    });
  });

  // --- LiveView preview events ---
  // Server-rendered fields (rendered as data-* attributes by the LiveView, not
  // CSS) cannot be applied here; the ThemesLive hook restores them from these
  // keys on mount, so commits must persist them for a refresh to round-trip.
  const serverFields = [
    "size",
    "button_variant",
    "button_depth",
    "button_uppercase",
    "card_variant",
    "card_depth",
    "input_variant",
  ];

  const applyPreview = (settings, persist = true) => {
    setScheme(settings.scheme, persist);
    setPreset(settings.theme, persist);
    setPalette(settings.palette, persist);
    setIconSet(settings.icon_set, persist);
    setRadius(settings.radius, persist);
    hueRoles.forEach((role) => setHueRole(role, settings[role], persist));
    setNeutral(settings.neutral, persist);
    Object.keys(fontFields).forEach((field) => {
      if (settings[field] !== undefined) setFont(field, settings[field], persist);
    });
    crankFields.forEach((field) => {
      if (settings[field] !== undefined) setCrank(field, settings[field], persist, true);
    });
    serverFields.forEach((field) => {
      if (!persist || settings[field] === undefined) return;
      const key = "phx:" + field.replaceAll("_", "-");
      if (settings[field] === defaults[field]) localStorage.removeItem(key);
      else localStorage.setItem(key, settings[field]);
    });
  };

  window.addEventListener("phx:set-scheme", (e) => setScheme(e.detail));
  window.addEventListener("phx:set-preset", (e) => setPreset(e.detail));
  window.addEventListener("phx:set-palette", (e) => setPalette(e.detail));
  window.addEventListener("phx:set-icon-set", (e) => setIconSet(e.detail));
  window.addEventListener("phx:set-theme-preview", (e) => applyPreview(e.detail));
  window.addEventListener("phx:preview-theme", (e) => applyPreview(e.detail, false));
})();
