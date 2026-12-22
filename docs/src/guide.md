```@meta
CurrentModule = ClimaParams
```

# Guide

ClimaParams.jl layers TOML parameter files into a typed [`ParamDict`](@ref),
reads values into parameter structs at setup, and logs everything a run used.

## TOML Format and Types

Each parameter is a TOML table keyed by its globally unique name:

| Attribute        | Required | Meaning                                                                      |
|:-----------------|:---------|:------------------------------------------------------------------------------|
| `value`          | yes      | Scalar or array value.                                                        |
| `type`           | yes      | Declared type; see [Parameter Types](@ref).                                   |
| `description`    | recommended | Units (SI) and literature source.                                          |
| `tag`            | no       | Array of strings for bulk retrieval; see [Parameter tags](@ref).              |
| `prior`, `constraint`, `L1`, `L2` | no | Calibration metadata passed through untouched; see [Calibration Metadata](@ref). |

```toml
[molar_mass_dry_air]
value = 0.02897
type = "float"
description = "Molar mass of dry air (kg mol⁻¹)."
```

### Parameter Types

| `type`       | Julia type                            |
|:-------------|:--------------------------------------|
| `"float"`    | the `FT` given to [`ParamDict`](@ref) |
| `"integer"`  | `Int`                                 |
| `"string"`   | `String`                              |
| `"bool"`     | `Bool`                                |
| `"datetime"` | `Dates.DateTime`                      |

Conversion is by construction (e.g. an `"integer"` entry with value `2.5` throws
an `InexactError`). Array values use the same `type` as scalars and return a
`Vector` of that type.

## Layering and Overrides

[`ParamDict`](@ref) combines three layers in order (`base` < `defaults` < `overrides`):

| Layer | Purpose | Duplicate keys | Unknown keys | Tracked in `override_dict` |
|:------|:--------|:---------------|:-------------|:---------------------------|
| `base` | Shared constants & stable libraries (`src/parameters.toml`) | Errors against `defaults` | — | No |
| `defaults` | Package-owned default TOMLs / `Dict`s | Errors across `base` and `defaults` | — | No |
| `overrides` | Experiment & calibration TOMLs / `Dict`s | Later entry wins (per attribute) | Errors at construction | Yes |

- **Intentional dependency overrides**: Because `defaults` errors on duplicate keys (catching accidental collisions in coupled runs), pre-merge intentional dependency overrides with [`merge_parameters`](@ref) using `override = true` (silent, per-attribute merge) and pass the returned `Dict` in `defaults`.
- **Adding a new parameter**: Declare it in `defaults` (your package's default TOML), not in `overrides` — `overrides` can only modify keys already present in `base` or `defaults`.
- **Empty base for tests**: `base` requires a file path or `AbstractDict` (not `nothing`); pass `base = Dict()` for an isolated dictionary without `src/parameters.toml`.

Overrides merge per attribute, preserving omitted fields like `type` and `description`:

```toml
# Override file
[molar_mass_dry_air]
value = 0.03
```

```julia
import ClimaParams as CP

FT = Float64

# Standalone component with an explicit dependency override
atmos_defaults = CP.merge_parameters([CM_toml, CA_toml]; override = true)
param_dict = CP.ParamDict(FT; defaults = atmos_defaults, overrides = "experiment.toml")

# Coupled run (errors on duplicates across base, atmos_defaults, and CL_toml)
param_dict = CP.ParamDict(
    FT;
    defaults = [atmos_defaults, CL_toml],
    overrides = ["site.toml", "coupler_experiment.toml"],
)
```

Each of `defaults` and `overrides` accepts `nothing`, a single TOML path / `Dict`, or an iterable of them.

## Reading Values

Construct a [`ParamDict`](@ref) with the target floating-point type `FT`
(recoverable via [`float_type`](@ref)), then read values with
[`get_parameter_values`](@ref) or direct indexing:

```@example guide
import ClimaParams as CP

param_dict = CP.ParamDict(Float64)
CP.float_type(param_dict)

params = CP.get_parameter_values(
    param_dict,
    ["universal_gas_constant", "gravitational_acceleration"],
)
params.gravitational_acceleration
```

```@example guide
param_dict["gravitational_acceleration"]
```

Pass a component name as the third argument to record usage for
[`write_log_file`](@ref) and [`check_override_parameter_usage`](@ref):

```@example guide
CP.get_parameter_values(param_dict, ["gravitational_acceleration"], "Ocean")
```

### Name Maps

Name maps rename global TOML names to short local names (`NamedTuple`, `Dict`,
or varargs `Pair`s):

```@example guide
name_map = (;
    :gravitational_acceleration => :g,
    :angular_velocity_planet_rotation => :omega,
)
CP.get_parameter_values(param_dict, name_map, "Atmosphere")
```

```@example guide
CP.get_parameter_values(
    param_dict,
    Dict("gravitational_acceleration" => "g"),
    "Atmosphere",
)
```

In the varargs form, `component` is a keyword argument:

```@example guide
CP.get_parameter_values(
    param_dict,
    :gravitational_acceleration => :g,
    :angular_velocity_planet_rotation => :omega;
    component = "Atmosphere",
)
```

!!! warning "Field order"
    Name maps are converted to a `Dict` internally, so returned `NamedTuple`
    fields follow `Dict` iteration order. Access fields by name or splat into
    keyword arguments, never positional arguments.

### Parameter tags

Tags group related parameters for bulk retrieval (matching is case-insensitive
and ignores punctuation; see [`fuzzy_match`](@ref)). The bundled
`src/parameters.toml` is currently untagged, so tags come from `defaults` or
`overrides`:

```@example guide
component_defaults = Dict(
    "my_diffusivity" => Dict(
        "value" => 1.0,
        "type" => "float",
        "tag" => ["MyComponent"],
    ),
    "my_damping_timescale" => Dict(
        "value" => 3600.0,
        "type" => "float",
        "tag" => ["MyComponent", "Turbulence"],
    ),
)
tagged_dict = CP.ParamDict(Float64; defaults = component_defaults)

CP.get_tagged_parameter_values(tagged_dict, "mycomponent")
CP.get_tagged_parameter_values(tagged_dict, ["MyComponent", "Turbulence"])
```

## Parameter Structs

Avoid reading `ParamDict` inside model kernels; construct an immutable `isbits`
struct once at setup:

```@example structs
import ClimaParams as CP

Base.@kwdef struct ThermodynamicsParameters{FT}
    universal_gas_constant::FT
    molar_mass_dry_air::FT
    temperature_triple_point::FT
    R_d::FT = universal_gas_constant / molar_mass_dry_air
end

function ThermodynamicsParameters(param_dict::CP.ParamDict)
    name_map = Dict(
        "universal_gas_constant" => "universal_gas_constant",
        "molar_mass_dry_air" => "molar_mass_dry_air",
        "temperature_triple_point" => "temperature_triple_point",
    )
    parameters = CP.get_parameter_values(param_dict, name_map, "Thermodynamics")
    FT = CP.float_type(param_dict)
    return ThermodynamicsParameters{FT}(; parameters...)
end

ThermodynamicsParameters(::Type{FT}) where {FT <: AbstractFloat} =
    ThermodynamicsParameters(CP.ParamDict(FT))

ThermodynamicsParameters(Float64).R_d
```

[`create_parameter_struct`](@ref) handles this in one call (and forwards nested
structs):

```@example structs
name_map = Dict(
    "universal_gas_constant" => "universal_gas_constant",
    "molar_mass_dry_air" => "molar_mass_dry_air",
    "temperature_triple_point" => "temperature_triple_point",
)
CP.create_parameter_struct(ThermodynamicsParameters, CP.ParamDict(Float64), name_map)
```

For GPU kernels, extract only the sub-struct needed before broadcasting rather
than capturing a large nested parameter set, or define structs with
[`@params`](@ref).

## Logging and Reproducibility

After constructing all component parameter structs, call
[`log_parameter_information`](@ref):

```julia
CP.log_parameter_information(param_dict, "parameter_log.toml"; strict = false)
```

This writes every read parameter (with a `used_in` list of components) to a
valid TOML file and checks that every key in `overrides` was used:

```toml
[molar_mass_dry_air]
value = 0.03
type = "float"
description = "Molar mass of dry air (kg mol⁻¹)."
used_in = ["Thermodynamics"]
```

!!! note "Reproducibility"
    Pass the log file back as `overrides` alongside the same `defaults` to
    reproduce the run, or as `base = log_file` to load only the logged
    parameters.

!!! warning "Unused override checks"
    Unknown keys (typos or missing `defaults`) fail immediately at
    [`ParamDict`](@ref) construction. [`log_parameter_information`](@ref) checks
    the complementary case: valid override keys that no active component read
    (e.g. a disabled scheme). It warns by default; pass `strict = true` to
    error. Parameters in `base` and `defaults` are never flagged as unused.
