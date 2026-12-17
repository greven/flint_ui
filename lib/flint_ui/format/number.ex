defmodule FlintUI.Format.Number do
  @moduledoc false

  defstruct [
    :value,
    :format,
    :currency,
    :currency_display,
    :minimum_fraction_digits,
    :maximum_fraction_digits,
    :use_grouping,
    :sign_display,
    :locale
  ]

  @type t :: %__MODULE__{}

  @formats [:decimal, :currency, :percent]
  @currency_displays [:symbol, :code, :name, :narrow_symbol]
  @sign_displays [:auto, :always, :never, :except_zero]
  @max_fraction_digits 10

  # Currencies whose minor unit is not two digits. Everything else uses two.
  @currency_digits %{
    "BIF" => 0,
    "CLP" => 0,
    "DJF" => 0,
    "GNF" => 0,
    "ISK" => 0,
    "JPY" => 0,
    "KMF" => 0,
    "KRW" => 0,
    "PYG" => 0,
    "RWF" => 0,
    "UGX" => 0,
    "UYI" => 0,
    "VND" => 0,
    "VUV" => 0,
    "XAF" => 0,
    "XOF" => 0,
    "XPF" => 0,
    "BHD" => 3,
    "IQD" => 3,
    "JOD" => 3,
    "KWD" => 3,
    "LYD" => 3,
    "OMR" => 3,
    "TND" => 3
  }

  # Symbols the built-in English formatter knows. The ISO code is the fallback,
  # so an unknown currency still renders unambiguously.
  @currency_symbols %{
    "AED" => "د.إ",
    "ARS" => "AR$",
    "AUD" => "A$",
    "BGN" => "лв.",
    "BRL" => "R$",
    "CAD" => "CA$",
    "CHF" => "CHF",
    "CNY" => "CN¥",
    "CZK" => "Kč",
    "DKK" => "kr.",
    "EGP" => "E£",
    "EUR" => "€",
    "GBP" => "£",
    "HKD" => "HK$",
    "HUF" => "Ft",
    "IDR" => "Rp",
    "ILS" => "₪",
    "INR" => "₹",
    "JPY" => "¥",
    "KRW" => "₩",
    "MXN" => "MX$",
    "MYR" => "RM",
    "NGN" => "₦",
    "NOK" => "kr",
    "NZD" => "NZ$",
    "PHP" => "₱",
    "PLN" => "zł",
    "RUB" => "₽",
    "SAR" => "﷼",
    "SEK" => "kr",
    "SGD" => "S$",
    "THB" => "฿",
    "TRY" => "₺",
    "TWD" => "NT$",
    "UAH" => "₴",
    "USD" => "$",
    "VND" => "₫",
    "ZAR" => "R"
  }

  @doc false
  def resolve!(value, opts) do
    value = normalize_value!(value)

    minimum =
      fraction_digits!(Keyword.get(opts, :minimum_fraction_digits), :minimum_fraction_digits)

    maximum =
      fraction_digits!(Keyword.get(opts, :maximum_fraction_digits), :maximum_fraction_digits)

    if minimum && maximum && minimum > maximum do
      raise ArgumentError,
            "expected minimum_fraction_digits to be less than or equal to " <>
              "maximum_fraction_digits, got: #{minimum} > #{maximum}"
    end

    format = enum!(Keyword.get(opts, :format, :decimal), :format, @formats)

    %__MODULE__{
      value: value,
      format: format,
      currency: currency!(Keyword.get(opts, :currency), format),
      currency_display:
        enum!(
          Keyword.get(opts, :currency_display, :symbol),
          :currency_display,
          @currency_displays
        ),
      minimum_fraction_digits: minimum,
      maximum_fraction_digits: maximum,
      use_grouping: boolean!(Keyword.get(opts, :use_grouping, true), :use_grouping),
      sign_display: enum!(Keyword.get(opts, :sign_display, :auto), :sign_display, @sign_displays),
      locale: locale!(Keyword.get(opts, :locale))
    }
  end

  @doc false
  def format(value, opts) do
    value |> resolve!(opts) |> format_resolved!()
  end

  @doc false
  def format_resolved!(%__MODULE__{} = resolved) do
    opts = %{
      value: resolved.value,
      format: resolved.format,
      currency: resolved.currency,
      currency_display: resolved.currency_display,
      minimum_fraction_digits: resolved.minimum_fraction_digits,
      maximum_fraction_digits: resolved.maximum_fraction_digits,
      use_grouping: resolved.use_grouping,
      sign_display: resolved.sign_display,
      locale: resolved.locale
    }

    FlintUI.Format.Config.apply!(:number, opts, fn -> builtin(resolved) end)
  end

  @doc false
  def normalize_value!(value, name \\ :value)

  def normalize_value!(value, _name) when is_integer(value), do: value
  def normalize_value!(value, _name) when is_float(value), do: value

  def normalize_value!(value, name) when is_binary(value) do
    trimmed = String.trim(value)

    case Integer.parse(trimmed) do
      {number, ""} ->
        number

      _other ->
        case Float.parse(trimmed) do
          {number, ""} ->
            number

          _other ->
            raise ArgumentError, invalid_number_message(name, value)
        end
    end
  end

  def normalize_value!(value, name) do
    raise ArgumentError, invalid_number_message(name, value)
  end

  @doc false
  def number_string(value) when is_integer(value), do: Integer.to_string(value)
  def number_string(value) when is_float(value), do: Float.to_string(value)

  @doc false
  def currency_fraction_digits(currency) when is_binary(currency) do
    currency_digits(String.upcase(currency))
  end

  defp enum!(value, name, allowed) do
    if value in allowed do
      value
    else
      raise ArgumentError,
            "expected #{inspect(name)} to be one of #{inspect(Enum.sort(allowed))}, " <>
              "got: #{inspect(value)}"
    end
  end

  defp boolean!(value, _name) when is_boolean(value), do: value

  defp boolean!(value, name) do
    raise ArgumentError, "expected #{inspect(name)} to be a boolean, got: #{inspect(value)}"
  end

  defp currency!(_currency, :decimal), do: nil
  defp currency!(_currency, :percent), do: nil

  defp currency!(currency, :currency) when is_binary(currency) do
    code = currency |> String.trim() |> String.upcase()

    if code =~ ~r/^[A-Z]{3}$/ do
      code
    else
      raise ArgumentError,
            "expected currency to be an ISO 4217 code when format is \"currency\", " <>
              "got: #{inspect(currency)}"
    end
  end

  defp currency!(currency, :currency) do
    raise ArgumentError,
          "expected currency to be an ISO 4217 code when format is \"currency\", " <>
            "got: #{inspect(currency)}"
  end

  defp fraction_digits!(nil, _name), do: nil

  defp fraction_digits!(value, _name)
       when is_integer(value) and value >= 0 and value <= @max_fraction_digits,
       do: value

  defp fraction_digits!(value, name) do
    raise ArgumentError,
          "expected #{inspect(name)} to be an integer from 0 to #{@max_fraction_digits}, " <>
            "got: #{inspect(value)}"
  end

  defp locale!(nil), do: nil

  defp locale!(value) when is_binary(value) do
    case String.trim(value) do
      "" -> nil
      locale -> locale
    end
  end

  defp locale!(value) do
    raise ArgumentError, "expected locale to be a string, got: #{inspect(value)}"
  end

  defp invalid_number_message(name, value) do
    "expected #{inspect(name)} to be a number or a numeric string, got: #{inspect(value)}"
  end

  # Built-in English formatter

  defp builtin(%__MODULE__{} = resolved) do
    value = resolved.value
    {minimum, maximum} = precision(resolved)
    factor = pow10(maximum)
    rounded = round(abs(value) * scale(resolved.format) * factor)
    integer = div(rounded, factor)
    fraction = fraction_string(rem(rounded, factor), maximum, minimum)

    body =
      group(Integer.to_string(integer), resolved.use_grouping) <>
        if(fraction == "", do: "", else: "." <> fraction)

    # Sign and zero-ness follow the rounded value, so a value that rounds away
    # to zero does not render "-0" or a sign for an empty result.
    signed = if value < 0, do: -rounded, else: rounded
    sign = sign(signed, resolved.sign_display)

    case resolved.format do
      :decimal -> sign <> body
      :percent -> sign <> body <> "%"
      :currency -> sign <> currency_label(resolved) <> body
    end
  end

  defp precision(resolved) do
    {default_minimum, default_maximum} = defaults(resolved.format, resolved.currency)

    case {resolved.minimum_fraction_digits, resolved.maximum_fraction_digits} do
      {nil, nil} -> {default_minimum, default_maximum}
      {minimum, nil} -> {minimum, max(default_maximum, minimum)}
      {nil, maximum} -> {min(default_minimum, maximum), maximum}
      {minimum, maximum} -> {minimum, maximum}
    end
  end

  defp defaults(:decimal, _currency), do: {0, 3}
  defp defaults(:percent, _currency), do: {0, 0}
  defp defaults(:currency, currency), do: {currency_digits(currency), currency_digits(currency)}

  defp currency_digits(currency), do: Map.get(@currency_digits, currency, 2)

  defp scale(:percent), do: 100
  defp scale(_format), do: 1

  defp pow10(0), do: 1
  defp pow10(digits), do: 10 * pow10(digits - 1)

  defp fraction_string(0, 0, _minimum), do: ""

  defp fraction_string(remainder, maximum, minimum) do
    remainder
    |> Integer.to_string()
    |> String.pad_leading(maximum, "0")
    |> trim_fraction(minimum)
  end

  # Trims trailing zeros but never below the minimum, and never touches a
  # leading zero that is part of the fraction (0.05 stays "05").
  defp trim_fraction(fraction, minimum) do
    if String.length(fraction) <= minimum do
      fraction
    else
      case String.trim_trailing(fraction, "0") do
        "" ->
          String.duplicate("0", minimum)

        trimmed ->
          if String.length(trimmed) < minimum do
            String.pad_trailing(trimmed, minimum, "0")
          else
            trimmed
          end
      end
    end
  end

  defp group(integer, true), do: group(integer)
  defp group(integer, false), do: integer

  defp group(integer) do
    integer
    |> String.reverse()
    |> String.codepoints()
    |> Enum.chunk_every(3)
    |> Enum.map_join(",", &Enum.join/1)
    |> String.reverse()
  end

  defp sign(value, :auto) when value < 0, do: "-"
  defp sign(value, :always) when value < 0, do: "-"
  defp sign(_value, :always), do: "+"
  defp sign(value, :except_zero) when value == 0, do: ""
  defp sign(value, :except_zero) when value < 0, do: "-"
  defp sign(_value, :except_zero), do: "+"
  defp sign(_value, _display), do: ""

  defp currency_label(resolved) do
    case resolved.currency_display do
      :symbol ->
        symbol = Map.get(@currency_symbols, resolved.currency, resolved.currency)
        symbol <> if(symbol =~ ~r/^[A-Za-z]/, do: " ", else: "")

      _code_or_name ->
        resolved.currency <> " "
    end
  end
end
