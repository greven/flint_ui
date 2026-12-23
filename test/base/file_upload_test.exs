defmodule FlintUI.Base.FileUploadTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}
  alias Phoenix.LiveView.{UploadConfig, UploadEntry}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    alias Phoenix.LiveView.{UploadConfig, UploadEntry}

    defp upload(overrides \\ %{}) do
      struct(
        %UploadConfig{
          name: :files,
          ref: "phx-upload-files",
          max_entries: 1,
          max_file_size: 5_242_880,
          accept: ".png,.jpg",
          auto_upload?: false,
          entries: [],
          errors: []
        },
        overrides
      )
    end

    defp entry(overrides \\ %{}) do
      struct(
        %UploadEntry{
          ref: "0",
          upload_ref: "phx-upload-files",
          upload_config: :files,
          uuid: "uuid-0",
          valid?: true,
          done?: false,
          progress: 0,
          client_name: "photo.png",
          client_size: 1_500_000,
          client_type: "image/png"
        },
        overrides
      )
    end

    def default(assigns) do
      ~H"""
      <.file_upload upload={upload()} label="Files" />
      """
    end

    def multiple(assigns) do
      ~H"""
      <.file_upload upload={upload(max_entries: 3)} label="Files" />
      """
    end

    def auto_upload(assigns) do
      ~H"""
      <.file_upload upload={upload(auto_upload?: true)} label="Files" />
      """
    end

    def inline(assigns) do
      ~H"""
      <.file_upload upload={upload()} label="Files" inline />
      """
    end

    def disabled(assigns) do
      ~H"""
      <.file_upload upload={upload()} label="Files" disabled />
      """
    end

    def required(assigns) do
      ~H"""
      <.file_upload upload={upload()} label="Files" required />
      """
    end

    def uploading(assigns) do
      ~H"""
      <.file_upload upload={upload(entries: [entry(progress: 42)])} label="Files" />
      """
    end

    def done(assigns) do
      ~H"""
      <.file_upload upload={upload(entries: [entry(done?: true, progress: 100)])} label="Files" />
      """
    end

    def with_errors(assigns) do
      ~H"""
      <.file_upload
        upload={upload(entries: [entry()], errors: [{"0", :too_large}])}
        label="Files"
      />
      """
    end

    def described(assigns) do
      ~H"""
      <.file_upload
        upload={upload()}
        label="Files"
        description="Images only."
        help="Up to 5 MB."
        errors={["is invalid"]}
      />
      """
    end
  end

  defp upload(overrides \\ %{}) do
    struct(
      %UploadConfig{
        name: :files,
        ref: "phx-upload-files",
        max_entries: 1,
        max_file_size: 5_242_880,
        accept: ".png,.jpg",
        auto_upload?: false,
        entries: [],
        errors: []
      },
      overrides
    )
  end

  defp entry(overrides \\ %{}) do
    struct(
      %UploadEntry{
        ref: "0",
        upload_ref: "phx-upload-files",
        upload_config: :files,
        uuid: "uuid-0",
        valid?: true,
        done?: false,
        progress: 0,
        client_name: "photo.png",
        client_size: 1_500_000,
        client_type: "image/png"
      },
      overrides
    )
  end

  defp render(overrides \\ %{}) do
    overrides = Map.new(overrides)
    upload = Map.get(overrides, :upload, upload())

    overrides =
      overrides
      |> Map.put(:upload, upload)
      |> Map.put_new(:label, "Files")

    render_component(&FlintUI.Base.file_upload/1, overrides) |> TestDOM.parse()
  end

  @root ~s([data-element="file_upload"])

  test "renders the root, label, dropzone, and native input" do
    document = render()

    assert TestDOM.count(document, @root) == 1
    assert TestDOM.attr(document, @root, "data-part") == "root"

    assert TestDOM.attr(document, ~s([data-part="label"]), "for") == "phx-upload-files"
    assert TestDOM.attr(document, ~s([data-part="dropzone"]), "for") == "phx-upload-files"

    assert TestDOM.attr(document, ~s([data-part="dropzone"]), "phx-drop-target") ==
             "phx-upload-files"

    input = ~s([data-part="input"])
    assert TestDOM.attr(document, input, "id") == "phx-upload-files"
    assert TestDOM.attr(document, input, "type") == "file"
  end

  test "derives the dropzone title and constraints from the upload config" do
    document = render()

    assert TestDOM.text(document, ~s([data-part="dropzone_title"])) =~ "Drop a file here"
    assert TestDOM.text(document, ~s([data-part="dropzone_text"])) =~ "PNG, JPG"
    assert TestDOM.text(document, ~s([data-part="dropzone_text"])) =~ "5 MB"
  end

  test "uses the plural title and data-multiple for a multiple upload" do
    document = render(upload: upload(max_entries: 3))

    assert TestDOM.text(document, ~s([data-part="dropzone_title"])) =~ "Drop files here"
    assert TestDOM.attr(document, @root, "data-multiple") == ""
  end

  test "renders an uploading entry with progress and a remove button" do
    document = render(upload: upload(entries: [entry(progress: 42)]))

    entry_sel = ~s([data-part="entry"])
    assert TestDOM.attr(document, entry_sel, "data-state") == "uploading"
    assert TestDOM.text(document, ~s([data-part="entry_name"])) == "photo.png"
    assert TestDOM.text(document, ~s([data-part="entry_status"])) |> String.trim() == "42%"

    progress = ~s([data-part="progress"])
    assert TestDOM.attr(document, progress, "role") == "progressbar"
    assert TestDOM.attr(document, progress, "aria-valuenow") == "42"

    remove = ~s([data-part="entry_remove"])
    assert TestDOM.attr(document, remove, "phx-click") == "cancel_upload"
    assert TestDOM.attr(document, remove, "phx-value-ref") == "0"
    assert TestDOM.attr(document, remove, "aria-label") == "Remove photo.png"
  end

  test "renders a done entry with the uploaded status and no progress bar" do
    document = render(upload: upload(entries: [entry(done?: true, progress: 100)]))

    assert TestDOM.attr(document, ~s([data-part="entry"]), "data-state") == "done"
    assert TestDOM.text(document, ~s([data-part="entry_status"])) =~ "Uploaded"
    assert TestDOM.empty?(document, ~s([data-part="progress"]))
  end

  test "marks the field invalid and shows entry errors" do
    document =
      render(upload: upload(entries: [entry()], errors: [{"0", :too_large}]))

    assert TestDOM.attr(document, ~s([data-part="entry"]), "data-state") == "error"
    assert TestDOM.text(document, ~s([data-part="entry_error"])) =~ "Exceeds the 5 MB limit."
    assert TestDOM.attr(document, @root, "data-invalid") == ""
    assert TestDOM.attr(document, ~s([data-part="input"]), "aria-invalid") == "true"
  end

  test "disables the input and drops the drop target" do
    document = render(disabled: true)

    assert TestDOM.attr(document, @root, "data-disabled") == ""
    assert TestDOM.attr(document, ~s([data-part="input"]), "disabled") == ""
    assert TestDOM.attr(document, ~s([data-part="dropzone"]), "phx-drop-target") == nil
  end

  test "every rendered part attribute is declared in the schema" do
    # Attributes Phoenix.LiveView's live_file_input owns on the native input,
    # native attributes that mirror public props, the entry name's title,
    # and the root's `class` prop (empty when unset).
    ignores =
      ~w(type name accept multiple capture disabled required title class
        data-phx-hook data-phx-upload-ref data-phx-active-refs data-phx-done-refs
        data-phx-preflighted-refs data-phx-error-refs data-phx-auto-upload)

    scenarios = [
      {&TestComponent.default/1, ignores},
      {&TestComponent.multiple/1, ignores},
      {&TestComponent.auto_upload/1, ignores},
      {&TestComponent.inline/1, ignores},
      {&TestComponent.disabled/1, ignores},
      {&TestComponent.required/1, ignores},
      {&TestComponent.uploading/1, ignores},
      {&TestComponent.done/1, ignores},
      {&TestComponent.with_errors/1, ignores},
      {&TestComponent.described/1, ignores}
    ]

    for {fun, ignore} <- scenarios do
      document = render_component(fun, %{}) |> TestDOM.parse()
      PartsContract.assert_emitted_declared(FlintUI.Base.FileUpload, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    file_upload = FlintUI.Base.FileUpload

    default = render_component(&TestComponent.default/1, %{}) |> TestDOM.parse()

    for name <- ~w(invalid disabled uploading) do
      PartsContract.assert_state(file_upload, default, name, false)
    end

    invalid =
      render_component(&TestComponent.with_errors/1, %{}) |> TestDOM.parse()

    PartsContract.assert_state(file_upload, invalid, "invalid")

    disabled = render_component(&TestComponent.disabled/1, %{}) |> TestDOM.parse()
    PartsContract.assert_state(file_upload, disabled, "disabled")

    uploading = render_component(&TestComponent.uploading/1, %{}) |> TestDOM.parse()
    PartsContract.assert_state(file_upload, uploading, "uploading")
    PartsContract.assert_state(file_upload, uploading, "invalid", false)
  end
end
