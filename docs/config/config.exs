# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :mdex_native, syntax_highlighter: :lumis

config :flint_ui_docs,
  namespace: FlintUIDocs,
  generators: [timestamp_type: :utc_datetime]

# Configure the endpoint
config :flint_ui_docs, FlintUIDocsWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [html: FlintUIDocsWeb.ErrorHTML, json: FlintUIDocsWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: FlintUIDocs.PubSub,
  live_view: [signing_salt: "5PwFMPqb"]

# Configure LiveView
config :phoenix_live_view,
  # the attribute set on all root tags. Used for Phoenix.LiveView.ColocatedCSS.
  root_tag_attribute: "phx-r"

# Configure the mailer
#
# By default it uses the "Local" adapter which stores the emails
# locally. You can see the emails in your browser, at "/dev/mailbox".
#
# For production it's recommended to configure a different adapter
# at the `config/runtime.exs`.
config :flint_ui_docs, FlintUIDocsWeb.Mailer, adapter: Swoosh.Adapters.Local

# Configure esbuild (the version is required)
config :esbuild,
  version: "0.25.4",
  docs: [
    args:
      ~w(js/app.js --bundle --target=es2022 --outdir=../priv/static/assets/js --external:/fonts/* --external:/images/* --alias:@=.),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => [Path.expand("../deps", __DIR__), Mix.Project.build_path()]}
  ],
  css: [
    args:
      ~w(css/app.css --bundle --outdir=../priv/static/assets/css --external:/fonts/* --external:/images/*),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => [Path.expand("../deps", __DIR__), Mix.Project.build_path()]}
  ]

# Configure Elixir's Logger
config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

# Use Elixir's built-in JSON module for JSON parsing in Phoenix
config :phoenix, :json_library, JSON

# FlintUI's utility layer is compiled on demand from your templates. In
# production, `mix flint.jit` writes the artifact into `priv/flint/jit.css`.
config :flint_ui, :jit,
  mode: :jit,
  runtime: true,
  sources: ["lib"],
  icon_sets: [:heroicons, :lucide_icons, :phosphor_icons]

# The docs preview switches between all three semantic icon sets. Most apps
# should list only the set or sets they ship.
config :flint_ui, icon_sets: [:heroicons, :lucide_icons, :phosphor_icons]

# App-level semantic icons. The built-in vocabulary follows Nuxt UI's keys;
# these are the docs-only additions used by the themes page.
config :flint_ui,
  app_icons: %{
    card: %{
      lucide_icons: "credit-card",
      heroicons: "credit-card",
      phosphor_icons: "credit-card-duotone"
    },
    components: %{
      lucide_icons: "component",
      heroicons: "squares-2x2",
      phosphor_icons: "grid-four-duotone"
    },
    global: %{
      lucide_icons: "globe",
      heroicons: "globe-alt",
      phosphor_icons: "globe-duotone"
    },
    surfaces: %{
      lucide_icons: "layers",
      heroicons: "square-3-stack-3d",
      phosphor_icons: "stack-duotone"
    },
    key: %{
      lucide_icons: "key-square",
      heroicons: "key",
      phosphor_icons: "key-duotone"
    },
    inbox: %{
      lucide_icons: "inbox",
      heroicons: "inbox",
      phosphor_icons: "tray-duotone"
    },
    undo: %{
      lucide_icons: "undo-2",
      heroicons: "arrow-uturn-left",
      phosphor_icons: "arrow-u-up-left-duotone"
    },
    redo: %{
      lucide_icons: "redo-2",
      heroicons: "arrow-uturn-right",
      phosphor_icons: "arrow-u-up-right-duotone"
    },
    randomize: %{
      lucide_icons: "dices",
      heroicons: "arrows-right-left",
      phosphor_icons: "dice-five-duotone"
    },
    radius: %{
      lucide_icons: "square-round-corner",
      heroicons: "stop",
      phosphor_icons: "square-duotone"
    },
    settings: %{
      lucide_icons: "settings",
      heroicons: "cog",
      phosphor_icons: "gear-duotone"
    },
    trophy: %{
      lucide_icons: "settings",
      heroicons: "trophy",
      phosphor_icons: "trophy-duotone"
    },
    typography: %{
      lucide_icons: "type",
      heroicons: "language",
      phosphor_icons: "text-aa"
    }
  }

# Reuse the app's Gettext catalogs for form errors, without a CoreComponents
# helper module.
config :flint_ui, :gettext_backend, FlintUIDocsWeb.Gettext

# The docs use the flint utilities, so the show/hide helpers use those classes.
config :flint_ui, :helpers, css: :flint

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
