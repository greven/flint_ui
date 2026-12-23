defmodule FlintUI.Base.FileUpload do
  @moduledoc """
  Renders a LiveView upload surface: a dropzone, selected files, progress, and
  validation errors.

  A plain `<input type="file">` posts a multipart form, but it does not
  participate in LiveView uploads. LiveView binds uploads through
  `Phoenix.Component.live_file_input/1`, which emits the upload ref and the
  `Phoenix.LiveFileUpload` hook. This component renders that input inside a
  labelled dropzone and presents the server-owned upload state around it.

  The application still owns the upload configuration and storage:

      def mount(_params, _session, socket) do
        {:ok,
         allow_upload(socket, :photos,
           accept: ~w(.png .jpg),
           max_entries: 3,
           max_file_size: 5_000_000,
           auto_upload: true
         )}
      end

      def handle_event("validate", _params, socket), do: {:noreply, socket}

      def handle_event("cancel_upload", %{"ref" => ref}, socket) do
        {:noreply, cancel_upload(socket, :photos, ref)}
      end

      def handle_event("save", _params, socket) do
        stored =
          consume_uploaded_entries(socket, :photos, fn %{path: path}, entry ->
            # Store the file, then return the value you want.
            {:ok, {entry.client_name, path}}
          end)

        {:noreply, assign(socket, stored: stored)}
      end

  And render it inside a form that handles the upload events:

      <.form for={%{}} as={:upload} phx-change="validate" phx-submit="save">
        <.file_upload upload={@uploads.photos} label="Photos" />
        <.button type="submit">Upload</.button>
      </.form>

  ## What the component owns

  The component renders the dropzone, the native `live_file_input`, the selected
  file rows, per-file progress, upload errors, and the remove buttons. It uses
  LiveView's `phx-drop-target` for drag and drop, so the dropzone gets the
  `phx-drop-target-active` class while a file is dragged over it. There is no
  FlintUI hook: the `Phoenix.LiveFileUpload` hook owned by the input does the
  upload work.

  ## Upload status

  Each selected file gets a derived state:

    * `:ready` - valid, not uploaded yet, and the upload is manual.
    * `:uploading` - the upload is in progress. With `auto_upload: true` this
      starts as soon as the file is selected.
    * `:done` - the file reached the LiveView server. This means *uploaded*, not
      persisted; persistence happens in `consume_uploaded_entries/3`.
    * `:error` - the file failed validation or the upload failed.

  Use the `:entry` slot to replace the default row. It receives a file map with
  `entry`, `name`, `size`, `size_label`, `type`, `progress`, `state`, `errors`,
  `image?`, and `remove` attributes for a remove button.

      <.file_upload upload={@uploads.photos} label="Photos" multiple>
        <:entry :let={file}>
          <.live_img_preview :if={file.image?} entry={file.entry} />
          <span>{file.name}</span>
          <.progress :if={file.state == :uploading} value={file.progress} />
          <button {file.remove}>Remove</button>
        </:entry>
      </.file_upload>

  ## Validation errors

  The component maps LiveView's upload reasons to readable messages:
  `:too_large`, `:not_accepted`, `:too_many_files`, and external or writer
  failures. Custom validator reasons fall back to a humanized form; override
  them with `error_messages`. `errors` adds form-level messages, like the input
  field's error list.

  Upload errors are shown per file, except `:too_many_files`, which belongs to
  the upload as a whole.

  ## Accessibility

  `label` names the hidden file input. `hint` adds a short muted note at the end
  of the label row. The dropzone copy is linked with
  `aria-describedby`, not used as the name. The input carries `aria-invalid`
  when the upload or a file has an error. Progress bars expose
  `role="progressbar"` with the file name, and per-file errors use
  `role="alert"`. Remove buttons are named `Remove <file name>`.

  Drag and drop is an enhancement: the native input is always focusable and
  opens the file picker with `Enter` or `Space`.

  ## Disabled and required

  `disabled` turns the input off, removes the drop zone, and styles the field as
  disabled. `required` is forwarded to the native input. The caller still owns
  any server-side requirement check; a disabled upload is not submitted.

  ## Keyboard

  - `Tab` - moves focus into the dropzone and through the remove buttons.
  - `Enter` / `Space` - opens the native file picker from the dropzone.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "file_upload", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the field root."},
        %{name: "[data-disabled]", value: "boolean", doc: "Present when the upload is disabled."},
        %{
          name: "[data-invalid]",
          value: "boolean",
          doc: "Present when the upload or one of its files has an error."
        },
        %{
          name: "[data-uploading]",
          value: "boolean",
          doc: "Present while at least one file is uploading."
        },
        %{
          name: "[data-multiple]",
          value: "boolean",
          doc: "Present when the upload accepts more than one file."
        },
        %{
          name: "[data-auto-upload]",
          value: "boolean",
          doc: "Present when the upload config starts uploads automatically."
        },
        %{
          name: "[data-inline]",
          value: "boolean",
          doc: "Present when the dropzone uses the compact horizontal layout."
        }
      ],
      label_group: [
        %{
          name: "[data-part]",
          value: "label_group",
          doc: "Wraps the label and its description so the label stack has its own rhythm."
        }
      ],
      label: [
        %{
          name: "[data-part]",
          value: "label",
          doc: "The field label. It points at the file input."
        },
        %{name: "for", value: "string", doc: "The upload ref, which is also the input id."},
        %{name: "id", value: "string", doc: "The label id, derived from the field id."}
      ],
      label_text: [
        %{name: "[data-part]", value: "label_text", doc: "The label text and sublabel row."}
      ],
      sublabel: [
        %{
          name: "[data-part]",
          value: "sublabel",
          doc: "A short muted qualifier shown after the label text."
        }
      ],
      hint: [
        %{
          name: "[data-part]",
          value: "hint",
          doc:
            "Hint text shown inline after the label and sublabel. It stays inside the label, so it is announced with the control's name."
        }
      ],
      description: [
        %{
          name: "[data-part]",
          value: "description",
          doc:
            "Explanatory text shown between the label and the dropzone and exposed through `aria-describedby`."
        },
        %{name: "id", value: "string", doc: "The description id, derived from the field id."}
      ],
      dropzone: [
        %{
          name: "[data-part]",
          value: "dropzone",
          doc:
            "The clickable drop target. It contains the native file input and the dropzone copy."
        },
        %{name: "for", value: "string", doc: "The upload ref, which opens the file picker."},
        %{
          name: "phx-drop-target",
          value: "string",
          doc: "The upload ref, enabling LiveView drag and drop. Omitted while disabled."
        },
        %{
          name: "[data-field-control]",
          value: "boolean",
          doc: "Opts the dropzone into the shared field primitive."
        }
      ],
      dropzone_icon: [
        %{
          name: "[data-part]",
          value: "dropzone_icon",
          doc: "The decorative upload glyph, or the `:icon` slot content."
        },
        %{
          name: "aria-hidden",
          value: "true",
          doc: "The glyph is decorative; the label and copy carry the meaning."
        }
      ],
      dropzone_copy: [
        %{
          name: "[data-part]",
          value: "dropzone_copy",
          doc: "The title and supporting text block inside the dropzone."
        }
      ],
      dropzone_title: [
        %{
          name: "[data-part]",
          value: "dropzone_title",
          doc: "The primary dropzone instruction. Defaults to a file-count-aware prompt."
        },
        %{
          name: "id",
          value: "string",
          doc: "The title id, derived from the field id and linked with `aria-describedby`."
        }
      ],
      dropzone_text: [
        %{
          name: "[data-part]",
          value: "dropzone_text",
          doc:
            "The constraint line under the title, derived from the accepted types and size limit when omitted."
        },
        %{
          name: "id",
          value: "string",
          doc: "The constraint id, derived from the field id and linked with `aria-describedby`."
        }
      ],
      input: [
        %{
          name: "[data-part]",
          value: "input",
          doc:
            "The native file input rendered by `Phoenix.Component.live_file_input/1`. The visual theme keeps it visually hidden but focusable."
        },
        %{name: "id", value: "string", doc: "The upload ref. LiveView owns this id."},
        %{
          name: "aria-invalid",
          value: "\"true\"",
          doc: "Set when the upload or a file has an error."
        },
        %{
          name: "aria-describedby",
          value: "string",
          doc:
            "The description, help, dropzone copy, and error message ids, appended to a caller-supplied value."
        },
        %{
          name: "aria-labelledby",
          value: "string",
          doc: "The label id, or a caller-supplied value."
        }
      ],
      entries: [
        %{
          name: "[data-part]",
          value: "entries",
          doc: "The list of selected files, omitted when the upload is empty."
        },
        %{
          name: "aria-label",
          value: "string",
          doc: "The list's accessible name, defaulting to `Selected files`."
        }
      ],
      entry: [
        %{name: "[data-part]", value: "entry", doc: "One selected file row."},
        %{
          name: "[data-state]",
          value: "\"ready\" | \"uploading\" | \"done\" | \"error\"",
          doc: "The derived upload state of the file."
        }
      ],
      preview: [
        %{
          name: "[data-part]",
          value: "preview",
          doc: "The file thumbnail or decorative file-type glyph."
        },
        %{
          name: "aria-hidden",
          value: "true",
          doc: "The preview is decorative; the file name carries the meaning."
        }
      ],
      entry_body: [
        %{
          name: "[data-part]",
          value: "entry_body",
          doc: "The file name, size, progress, and error stack."
        }
      ],
      entry_name: [
        %{
          name: "[data-part]",
          value: "entry_name",
          doc: "The client file name, truncated when it overflows."
        }
      ],
      entry_size: [
        %{
          name: "[data-part]",
          value: "entry_size",
          doc: "The client file size, formatted for display."
        }
      ],
      progress: [
        %{
          name: "[data-part]",
          value: "progress",
          doc: "The progress bar wrapper while the file is uploading."
        },
        %{name: "role", value: "\"progressbar\"", doc: "Exposes the upload percentage."},
        %{name: "aria-valuenow", value: "integer", doc: "The current percentage, from 0 to 100."},
        %{name: "aria-valuemin", value: "\"0\"", doc: "The minimum percentage."},
        %{name: "aria-valuemax", value: "\"100\"", doc: "The maximum percentage."},
        %{
          name: "aria-label",
          value: "string",
          doc: "The accessible name, derived from the file name."
        }
      ],
      progress_bar: [
        %{
          name: "[data-part]",
          value: "progress_bar",
          doc: "The filled bar. Its inline size follows the upload percentage."
        },
        %{
          name: "style",
          value: "string",
          doc: "The inline size, following the upload percentage."
        }
      ],
      entry_error: [
        %{
          name: "[data-part]",
          value: "entry_error",
          doc: "One validation or upload error for the file."
        },
        %{name: "role", value: "\"alert\"", doc: "Announces the error when it appears."}
      ],
      entry_status: [
        %{
          name: "[data-part]",
          value: "entry_status",
          doc: "The short state label, such as `Uploading 42%`, `Uploaded`, or `Ready`."
        }
      ],
      entry_remove: [
        %{
          name: "[data-part]",
          value: "entry_remove",
          doc: "The remove button. It dispatches the configured cancel event with the entry ref."
        },
        %{
          name: "type",
          value: "\"button\"",
          doc: "The remove button never submits the form."
        },
        %{
          name: "phx-click",
          value: "string",
          doc: "The configured `cancel_event`, `cancel_upload` by default."
        },
        %{
          name: "phx-value-ref",
          value: "string",
          doc: "The upload entry ref the server passes to `cancel_upload/3`."
        },
        %{
          name: "aria-label",
          value: "string",
          doc: "The accessible name, derived from `remove_label` and the file name."
        }
      ],
      help: [
        %{
          name: "[data-part]",
          value: "help",
          doc: "Supporting text shown below the dropzone and exposed through `aria-describedby`."
        },
        %{name: "id", value: "string", doc: "The help id, derived from the field id."}
      ],
      error: [
        %{
          name: "[data-part]",
          value: "error",
          doc:
            "One form-level error. Each message carries its own id and is exposed through `aria-describedby`."
        },
        %{
          name: "id",
          value: "string",
          doc: "The error id, derived from the field id and the message index."
        }
      ],
      error_icon: [
        %{
          name: "[data-part]",
          value: "error_icon",
          doc: "The decorative warning icon that precedes an error message."
        },
        %{
          name: "aria-hidden",
          value: "true",
          doc: "The icon is decorative; the error text carries the message."
        }
      ]
    ],
    states: [
      {"invalid", attr: "[data-invalid]", doc: "The upload or one of its files has an error."},
      {"disabled", attr: "[data-disabled]", doc: "The upload is disabled."},
      {"uploading", attr: "[data-uploading]", doc: "At least one selected file is uploading."}
    ]
  ]

  alias FlintUI.Field

  @impl true
  def meta do
    %Meta{
      name: :file_upload,
      type: :form,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{
        keys: "Tab",
        description: "Moves focus into the dropzone and through the remove buttons."
      },
      %Meta.Keyboard{
        keys: "Enter / Space",
        description: "Opens the native file picker from the focused dropzone."
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    derived = derive(assigns)

    %{
      root: %{
        "data-element" => "file_upload",
        "data-part" => "root",
        "data-disabled" => derived.disabled,
        "data-invalid" => derived.invalid?,
        "data-uploading" => derived.uploading?,
        "data-multiple" => derived.multiple?,
        "data-auto-upload" => derived.auto_upload?,
        "data-inline" => derived.inline
      },
      label_group: %{
        "data-part" => "label_group"
      },
      label: %{
        "data-part" => "label"
      },
      label_text: %{
        "data-part" => "label_text"
      },
      sublabel: %{
        "data-part" => "sublabel"
      },
      hint: %{
        "data-part" => "hint"
      },
      description: %{
        "data-part" => "description"
      },
      dropzone: %{
        "data-part" => "dropzone",
        "data-field-control" => true
      },
      dropzone_icon: %{
        "data-part" => "dropzone_icon",
        "aria-hidden" => "true"
      },
      dropzone_copy: %{
        "data-part" => "dropzone_copy"
      },
      dropzone_title: %{
        "data-part" => "dropzone_title"
      },
      dropzone_text: %{
        "data-part" => "dropzone_text"
      },
      input: %{
        "data-part" => "input"
      },
      entries: %{
        "data-part" => "entries"
      },
      entry: %{
        "data-part" => "entry"
      },
      preview: %{
        "data-part" => "preview"
      },
      entry_body: %{
        "data-part" => "entry_body"
      },
      entry_name: %{
        "data-part" => "entry_name"
      },
      entry_size: %{
        "data-part" => "entry_size"
      },
      entry_status: %{
        "data-part" => "entry_status"
      },
      progress: %{
        "data-part" => "progress"
      },
      progress_bar: %{
        "data-part" => "progress_bar"
      },
      entry_error: %{
        "data-part" => "entry_error",
        "role" => "alert"
      },
      entry_remove: %{
        "data-part" => "entry_remove"
      },
      help: %{
        "data-part" => "help"
      },
      error: %{
        "data-part" => "error"
      },
      error_icon: %{
        "data-part" => "error_icon",
        "aria-hidden" => "true"
      }
    }
  end

  # The public attrs are also the docs API, so keep `doc: false` on internal
  # connectors only.
  @doc false

  schema_attrs(:render,
    attrs: [
      # The styled wrapper puts its presentational hooks on the field root while the
      # caller's global attributes stay on the native input. This connector is
      # internal.
      %{name: :root_attrs, type: :map, default: %{}, doc: false},
      %{
        name: :upload,
        type: Phoenix.LiveView.UploadConfig,
        required: true,
        doc:
          "The upload config from `allow_upload/3`. The component renders its entries, progress, and errors."
      },
      %{
        name: :id,
        type: :any,
        default: nil,
        doc:
          "The field id used for the description, help, and error links. The input keeps the upload ref as its id."
      },
      %{name: :label, type: :string, default: nil, doc: "The field label."},
      %{
        name: :sublabel,
        type: :string,
        default: nil,
        doc: "A short qualifier shown beside the label, such as `Optional`."
      },
      %{
        name: :description,
        type: :string,
        default: nil,
        doc:
          "Explanatory text shown between the label and the dropzone and linked with `aria-describedby`."
      },
      %{
        name: :hint,
        type: :string,
        default: nil,
        doc:
          "Hint text shown inline after the label and sublabel, at the end of the label row. It is announced with the control's name."
      },
      %{
        name: :help,
        type: :string,
        default: nil,
        doc: "Supporting text shown below the control and linked with `aria-describedby`."
      },
      %{
        name: :errors,
        type: :list,
        default: [],
        doc:
          "Form-level errors, as translated strings or raw `{message, options}` tuples. Upload errors come from the upload config."
      },
      %{
        name: :title,
        type: :string,
        default: nil,
        doc:
          "The dropzone heading. Defaults to a file-count-aware prompt such as `Drop files here or click to browse`."
      },
      %{
        name: :text,
        type: :string,
        default: nil,
        doc:
          "The constraint line under the heading. Defaults to the accepted types, size limit, and file count from the upload config."
      },
      %{
        name: :entries_label,
        type: :string,
        default: nil,
        doc: "The accessible name of the selected-file list. Defaults to `Selected files`."
      },
      %{
        name: :inline,
        type: :boolean,
        default: false,
        doc: "Uses the compact horizontal dropzone layout."
      },
      %{
        name: :preview,
        type: :boolean,
        default: true,
        doc: "Shows a client-side image preview for image entries instead of a file-type glyph."
      },
      %{
        name: :show_progress,
        type: :boolean,
        default: true,
        doc: "Shows the progress bar while an entry is uploading."
      },
      %{
        name: :disabled,
        type: :boolean,
        default: false,
        doc: "Whether the upload is disabled. The drop target is removed as well."
      },
      %{
        name: :required,
        type: :boolean,
        default: false,
        doc: "Whether the native file input is required."
      },
      %{
        name: :capture,
        type: :string,
        default: nil,
        doc:
          "The native `capture` attribute, such as `user` or `environment`, for mobile capture."
      },
      %{
        name: :cancel_event,
        type: :string,
        default: "cancel_upload",
        doc:
          "The server event dispatched by a remove button. It receives the entry ref as `phx-value-ref`."
      },
      %{
        name: :remove_label,
        type: :string,
        default: "Remove %{name}",
        doc: "The remove button's accessible name. `%{name}` is replaced with the file name."
      },
      %{
        name: :error_messages,
        type: :map,
        default: %{},
        doc:
          "Overrides for upload error messages, keyed by the LiveView reason, such as `%{too_large: \"That file is too large.\"}`."
      },
      %{name: :class, type: :any, default: nil, doc: "Additional classes for the field root."},
      %{
        name: :rest,
        type: :global,
        include: ~w(autofocus form webkitdirectory),
        doc: "Additional HTML and LiveView attributes, rendered on the native file input."
      }
    ],
    slots: [
      %{name: :icon, doc: "Replaces the decorative upload glyph inside the dropzone."},
      %{
        name: :entry,
        doc: "Replaces the content of one selected-file row. Receives the derived file map.",
        attrs: [
          %{name: :entry, type: :map, doc: "The raw `Phoenix.LiveView.UploadEntry`."},
          %{name: :name, type: :string, doc: "The client file name."},
          %{name: :size, type: :integer, doc: "The client file size in bytes."},
          %{name: :size_label, type: :string, doc: "The formatted file size."},
          %{name: :type, type: :string, doc: "The client MIME type."},
          %{name: :progress, type: :integer, doc: "The upload percentage from 0 to 100."},
          %{
            name: :state,
            type: :atom,
            values: [:ready, :uploading, :done, :error],
            doc: "The derived upload state."
          },
          %{name: :errors, type: :list, doc: "The mapped error messages for the file."},
          %{name: :image?, type: :boolean, doc: "Whether the client type is an image."},
          %{
            name: :remove,
            type: :map,
            doc:
              "Attributes for a remove button, including the cancel event, ref, and accessible name."
          }
        ]
      }
    ]
  )

  @impl true
  def render(assigns) do
    assigns = prepare(assigns)

    ~H"""
    <div {@flint_parts[:root]} {@root_attrs} class={@class}>
      <div :if={@label || @sublabel || @hint || @description} {@flint_parts[:label_group]}>
        <label :if={@label || @sublabel || @hint} id={@label_id} {@flint_parts[:label]} for={@ref}>
          <span {@flint_parts[:label_text]}>
            <span :if={@label}>{@label}</span>
            <span :if={@sublabel} {@flint_parts[:sublabel]}>{@sublabel}</span>
            <span :if={@hint} {@flint_parts[:hint]}>{@hint}</span>
          </span>
        </label>

        <p :if={@description} id={@description_id} {@flint_parts[:description]}>
          {@description}
        </p>
      </div>

      <label
        {@flint_parts[:dropzone]}
        for={@ref}
        phx-drop-target={if @disabled, do: nil, else: @ref}
      >
        <span {@flint_parts[:dropzone_icon]}>
          <%= if @icon != [] do %>
            {render_slot(@icon)}
          <% else %>
            <svg
              viewBox="0 0 24 24"
              width="28"
              height="28"
              fill="none"
              stroke="currentColor"
              stroke-width="1.5"
              stroke-linecap="round"
              stroke-linejoin="round"
              focusable="false"
            >
              <path d="M12 16V4" />
              <path d="m7 9 5-5 5 5" />
              <path d="M4 15v3a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-3" />
            </svg>
          <% end %>
        </span>

        <span {@flint_parts[:dropzone_copy]}>
          <span id={@dropzone_title_id} {@flint_parts[:dropzone_title]}>{@title}</span>
          <span :if={@text} id={@dropzone_text_id} {@flint_parts[:dropzone_text]}>{@text}</span>
        </span>

        <.live_file_input
          upload={@upload}
          disabled={@disabled}
          required={@required}
          capture={@capture}
          {@input_rest}
          {@flint_parts[:input]}
        />
      </label>

      <ul :if={@files != []} {@flint_parts[:entries]} aria-label={@entries_label}>
        <li :for={file <- @files} {@flint_parts[:entry]} data-state={file.state}>
          <%= if @entry != [] do %>
            {render_slot(@entry, file)}
          <% else %>
            <span {@flint_parts[:preview]} aria-hidden="true">
              <.file_preview file={file} preview={@preview} />
            </span>

            <div {@flint_parts[:entry_body]}>
              <span {@flint_parts[:entry_name]} title={file.name}>{file.name}</span>
              <span :if={file.size_label} {@flint_parts[:entry_size]}>{file.size_label}</span>

              <div
                :if={@show_progress and file.state == :uploading}
                {@flint_parts[:progress]}
                role="progressbar"
                aria-valuemin="0"
                aria-valuemax="100"
                aria-valuenow={file.progress}
                aria-label={"Uploading #{file.name}"}
              >
                <div
                  {@flint_parts[:progress_bar]}
                  style={"inline-size: #{file.progress}%"}
                >
                </div>
              </div>

              <p :for={message <- file.errors} {@flint_parts[:entry_error]}>
                <Field.error_icon attrs={@flint_parts[:error_icon]} />
                {message}
              </p>
            </div>

            <span :if={file.state == :done} {@flint_parts[:entry_status]}>
              <svg
                viewBox="0 0 24 24"
                width="16"
                height="16"
                fill="none"
                stroke="currentColor"
                stroke-width="2"
                stroke-linecap="round"
                stroke-linejoin="round"
                aria-hidden="true"
                focusable="false"
              >
                <circle cx="12" cy="12" r="9" />
                <path d="m8.5 12.5 2.5 2.5 4.5-5" />
              </svg>
              Uploaded
            </span>

            <span :if={file.state == :uploading} {@flint_parts[:entry_status]}>
              {file.progress}%
            </span>

            <span :if={file.state == :ready} {@flint_parts[:entry_status]}>
              Ready to upload
            </span>

            <button {@flint_parts[:entry_remove]} {file.remove}>
              <svg
                viewBox="0 0 24 24"
                width="16"
                height="16"
                fill="none"
                stroke="currentColor"
                stroke-width="2"
                stroke-linecap="round"
                aria-hidden="true"
                focusable="false"
              >
                <path d="M6 6l12 12M18 6 6 18" />
              </svg>
            </button>
          <% end %>
        </li>
      </ul>

      <p :if={@help} id={@help_id} {@flint_parts[:help]}>{@help}</p>

      <p :for={message <- @global_errors} {@flint_parts[:error]}>
        <Field.error_icon attrs={@flint_parts[:error_icon]} />
        {message}
      </p>

      <p
        :for={{message, index} <- Enum.with_index(@field_errors, 1)}
        id={Field.error_id(@id, index)}
        {@flint_parts[:error]}
      >
        <Field.error_icon attrs={@flint_parts[:error_icon]} />
        {message}
      </p>
    </div>
    """
  end

  schema_attrs(:file_preview,
    attrs: [
      %{name: :file, type: :map, required: true, doc: false},
      %{name: :preview, type: :boolean, default: true, doc: false}
    ]
  )

  defp file_preview(%{preview: true, file: %{image?: true}} = assigns) do
    ~H"""
    <.live_img_preview entry={@file.entry} alt="" />
    """
  end

  defp file_preview(assigns) do
    ~H"""
    <svg
      viewBox="0 0 24 24"
      width="20"
      height="20"
      fill="none"
      stroke="currentColor"
      stroke-width="1.5"
      stroke-linecap="round"
      stroke-linejoin="round"
      focusable="false"
    >
      <path :if={@file.image?} d="M4 5h16v14H4z" />
      <circle :if={@file.image?} cx="9" cy="10" r="1.5" />
      <path :if={@file.image?} d="m4 17 4.5-4.5L13 17l3-3 4 4" />
      <path :if={!@file.image?} d="M6 3h8l4 4v14H6z" />
      <path :if={!@file.image?} d="M14 3v4h4" />
    </svg>
    """
  end

  defp prepare(assigns) do
    derived = derive(assigns)

    assigns
    |> assign(derived)
    |> assign(:input_rest, input_rest(assigns, derived))
  end

  defp derive(assigns) do
    upload = Map.fetch!(assigns, :upload)
    overrides = Map.get(assigns, :error_messages) || %{}
    id = Map.get(assigns, :id) || "#{upload.ref}-field"
    field_errors = Field.translate_errors(Map.get(assigns, :errors) || [])
    global_errors = global_errors(upload, overrides)

    files =
      upload.entries
      |> Enum.reject(& &1.cancelled?)
      |> Enum.map(&file(&1, upload, assigns, overrides))

    invalid? = field_errors != [] or global_errors != [] or Enum.any?(files, &(&1.errors != []))
    text = Map.get(assigns, :text) || default_text(upload)

    %{
      upload: upload,
      ref: upload.ref,
      id: id,
      files: files,
      global_errors: global_errors,
      field_errors: field_errors,
      invalid?: invalid?,
      uploading?: Enum.any?(files, &(&1.state == :uploading)),
      disabled: Map.get(assigns, :disabled, false),
      required: Map.get(assigns, :required, false),
      multiple?: upload.max_entries > 1,
      auto_upload?: upload.auto_upload?,
      inline: Map.get(assigns, :inline, false),
      label: Map.get(assigns, :label),
      sublabel: Map.get(assigns, :sublabel),
      hint: Map.get(assigns, :hint),
      description: Map.get(assigns, :description),
      help: Map.get(assigns, :help),
      title: Map.get(assigns, :title) || default_title(upload),
      text: text,
      entries_label: Map.get(assigns, :entries_label) || default_entries_label(upload),
      label_id: if(Map.get(assigns, :label), do: "#{id}-label"),
      description_id: Field.description_id(id, Map.get(assigns, :description)),
      help_id: Field.help_id(id, Map.get(assigns, :help)),
      dropzone_title_id: "#{id}-dropzone-title",
      dropzone_text_id: if(text, do: "#{id}-dropzone-text"),
      described_by: described_by(assigns, id, upload, field_errors),
      class: Map.get(assigns, :class),
      root_attrs: Map.get(assigns, :root_attrs, %{})
    }
  end

  defp file(entry, upload, assigns, overrides) do
    errors = entry_errors(upload, entry, overrides)
    state = state(entry, upload, errors)

    %{
      entry: entry,
      name: entry.client_name,
      size: entry.client_size,
      size_label: format_bytes(entry.client_size),
      type: entry.client_type,
      progress: entry.progress,
      state: state,
      errors: errors,
      image?: image?(entry),
      remove: remove_attrs(entry, assigns)
    }
  end

  defp state(entry, upload, errors) do
    cond do
      errors != [] or not entry.valid? -> :error
      entry.done? -> :done
      entry.cancelled? -> :ready
      upload.auto_upload? or entry.progress > 0 -> :uploading
      true -> :ready
    end
  end

  defp remove_attrs(entry, assigns) do
    label =
      (Map.get(assigns, :remove_label) || "Remove %{name}")
      |> String.replace("%{name}", entry.client_name || "file")

    %{
      "type" => "button",
      "phx-click" => Map.get(assigns, :cancel_event) || "cancel_upload",
      "phx-value-ref" => entry.ref,
      "aria-label" => label
    }
  end

  defp entry_errors(upload, entry, overrides) do
    errors =
      upload
      |> Phoenix.Component.upload_errors(entry)
      |> Enum.map(&error_message(&1, upload, overrides))

    if errors == [] and not entry.valid? do
      ["This file could not be uploaded."]
    else
      errors
    end
  end

  defp global_errors(upload, overrides) do
    upload
    |> Phoenix.Component.upload_errors()
    |> Enum.map(fn
      :too_many_files ->
        Map.get(overrides, :too_many_files) ||
          "Select no more than #{upload.max_entries} #{file_word(upload.max_entries)}."

      reason ->
        error_message(reason, upload, overrides)
    end)
  end

  defp error_message(reason, upload, overrides) do
    Map.get(overrides, reason) ||
      case reason do
        :too_large ->
          "Exceeds the #{format_bytes(upload.max_file_size)} limit."

        :not_accepted ->
          "This file type is not accepted."

        :external_client_failure ->
          "The upload failed. Try again."

        {:writer_failure, _reason} ->
          "The file could not be saved."

        {:external_metadata_failure, _meta} ->
          "The upload could not be prepared."

        reason when is_atom(reason) ->
          humanize_reason(reason)

        _reason ->
          "This file could not be uploaded."
      end
  end

  defp humanize_reason(reason) do
    reason
    |> Atom.to_string()
    |> String.replace("_", " ")
    |> String.capitalize()
    |> Kernel.<>(".")
  end

  defp described_by(assigns, id, upload, field_errors) do
    Field.described_by(Map.get(assigns, :rest, %{}), [
      Field.description_id(id, Map.get(assigns, :description)),
      Field.help_id(id, Map.get(assigns, :help)),
      dropzone_copy_ids(id, assigns, upload),
      Field.error_ids(id, field_errors)
    ])
  end

  defp dropzone_copy_ids(id, _assigns, _upload),
    do: ["#{id}-dropzone-title", "#{id}-dropzone-text"]

  defp input_rest(assigns, derived) do
    rest = Map.get(assigns, :rest, %{})
    labelledby = derived.label_id || Field.rest_attr(rest, :"aria-labelledby")

    rest
    |> Map.drop([
      :"aria-invalid",
      "aria-invalid",
      :"aria-describedby",
      "aria-describedby",
      :"aria-labelledby",
      "aria-labelledby"
    ])
    |> Field.put_present(:"aria-describedby", derived.described_by)
    |> Field.put_present(:"aria-invalid", derived.invalid? && "true")
    |> Field.put_present(:"aria-labelledby", labelledby)
  end

  defp default_title(upload) do
    if upload.max_entries > 1 do
      "Drop files here or click to browse"
    else
      "Drop a file here or click to browse"
    end
  end

  defp default_text(upload) do
    [
      accept_summary(upload.accept),
      "up to #{format_bytes(upload.max_file_size)}",
      if(upload.max_entries > 1, do: "max #{upload.max_entries} files")
    ]
    |> Enum.reject(&is_nil/1)
    |> Enum.join(", ")
  end

  defp default_entries_label(upload) do
    if upload.max_entries > 1, do: "Selected files", else: "Selected file"
  end

  defp accept_summary(:any), do: "Any file type"
  defp accept_summary([]), do: nil

  defp accept_summary(accept) when is_binary(accept) do
    accept
    |> String.split(",")
    |> Enum.map(&String.trim/1)
    |> accept_summary()
  end

  defp accept_summary(accept) when is_list(accept) do
    accept
    |> Enum.map(&accept_label/1)
    |> Enum.reject(&is_nil/1)
    |> Enum.uniq()
    |> Enum.join(", ")
  end

  defp accept_label("." <> extension), do: String.upcase(extension)

  defp accept_label(type) when is_binary(type) do
    case String.split(type, "/") do
      ["image", "*"] -> "Images"
      ["audio", "*"] -> "Audio"
      ["video", "*"] -> "Videos"
      [_category, "*"] -> "Files"
      [_category, subtype] -> String.upcase(subtype)
      _other -> type
    end
  end

  defp accept_label(_type), do: nil

  defp image?(entry) do
    String.starts_with?(entry.client_type || "", "image/")
  end

  defp file_word(1), do: "file"
  defp file_word(_count), do: "files"

  defp format_bytes(nil), do: nil
  defp format_bytes(bytes) when is_integer(bytes) and bytes < 1_024, do: "#{bytes} B"

  defp format_bytes(bytes) when is_integer(bytes) do
    {value, unit} =
      cond do
        bytes < 1_048_576 -> {bytes / 1_024, "KB"}
        bytes < 1_073_741_824 -> {bytes / 1_048_576, "MB"}
        bytes < 1_099_511_627_776 -> {bytes / 1_073_741_824, "GB"}
        true -> {bytes / 1_099_511_627_776, "TB"}
      end

    "#{format_size(value)} #{unit}"
  end

  defp format_size(value) when value >= 10, do: Integer.to_string(round(value))

  defp format_size(value) do
    value
    |> :erlang.float_to_binary(decimals: 1)
    |> String.trim_trailing(".0")
  end
end
