# FlintUI integration tests

This is a separate Mix project for consumer-level integration tests, following
Phoenix's `integration_test` pattern. It keeps generated applications, dependency
installation, and asset builds out of FlintUI's fast unit suite.

The suite generates a temporary Phoenix application with `phx.new`, adds the
current checkout as a path dependency, installs a locally packed npm tarball,
and runs the real `mix flint.setup` and `mix flint.add` tasks. The integration
project declares every generated-host dependency and checks in `mix.lock`; each
host reuses that lockfile, dependency cache, and build cache, just as Phoenix's
integration suite does. The host's npm esbuild version comes from the root
`assets/package-lock.json` as well. Phoenix's generated `CoreComponents` import
and `Layouts.flash_group/1` are removed after setup, and generated call sites are
pointed at `FlintUI.flash_group/1`, following
the installer's documented migration notice; the installer itself is not mocked
or changed. The suite verifies:

- setup wiring for Elixir, CSS, JavaScript, and JIT configuration;
- styled and headless component rendering in the host application;
- packaged theme and JavaScript resolution, including a CSS token override;
- ejected component compilation, import isolation, and preservation of host edits.

## Requirements

- Elixir and Mix, with the `phx_new` archive installed (`mix archive.install hex phx_new`).
- Node.js and npm.
- Access to the Hex/npm caches or network needed by the generated host app.

## Run

From this directory:

```bash
mise exec -- mix setup
mise exec -- mix test
```

`mix setup` installs and compiles the locked host dependencies, then builds the
current checkout's Elixir and npm artifacts. The tests pack those artifacts and remove
every generated host app afterward. Set `FLINT_INTEGRATION_VERBOSE=1` to print
each external command and its output.

Host dependency versions are intentionally locked for repeatable runs. After
changing the dependency requirements in `mix.exs`, refresh them explicitly with
`mise exec -- mix deps.update <dependency>` (or `mix deps.unlock --all` followed
by `mix deps.get` when a full refresh is intended), then rerun `mix setup` and
the suite. Review and commit the resulting `mix.lock` change.

From the repository root, `mise exec -- mix test.integration` runs the test
phase after the setup phase has been run.
