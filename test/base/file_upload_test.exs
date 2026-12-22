defmodule FlintUI.Base.FileUploadTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM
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

  defp render(overrides \\ %{}) do
    overrides = Map.new(overrides)
    upload = Map.get(overrides, :upload, upload())

    overrides =
      overrides
      |> Map.put(:upload, upload)
      |> Map.put_new(:label, "Files")

    render_component(&FlintUI.file_upload/1, overrides) |> TestDOM.parse()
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
      render(
        upload: upload(entries: [entry()], errors: [{"0", :too_large}])
      )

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
end
