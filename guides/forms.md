# Forms

## Fields and validation

`input` renders the control, label, supporting text, and errors as one
accessible field. Pass a form field so its ID, name, value, and errors come
from your form.

```heex
<.form for={@form} phx-change="validate" phx-submit="save">
  <.field_group>
    <.input field={@form[:email]} type="email" label="Email" />
    <.input field={@form[:password]} type="password" label="Password" />
  </.field_group>
  <.button type="submit">Create account</.button>
</.form>
```

Build `@form` from your changeset. Errors appear after a field is used, and
invalid controls expose their errors to assistive technology. Add a `legend`
to `field_group` when the fields need a named group.

## Choices

Use a native select for simple, progressive forms:

```heex
<.input
  field={@form[:country]}
  type="select"
  label="Country"
  options={@countries}
/>
```

Use the `select` component when you need search or custom option content.

## Uploads

Use `file_upload` with LiveView uploads, not a plain file input:

```heex
<.form for={%{}} as={:upload} phx-change="validate" phx-submit="save">
  <.file_upload upload={@uploads.photos} label="Photos" />
  <.button type="submit">Upload</.button>
</.form>
```

Configure the upload in `mount` and consume its entries on save. See the
[file upload component](`FlintUI.Base.FileUpload`) for storage callbacks,
progress, and validation.
