"""
    ClimaParams

Centralized parameter management for the CliMA ecosystem.

`ClimaParams` reads physical constants and tunable model parameters from TOML
files and returns them as typed Julia values. A base default file bundled with
the package (`src/parameters.toml`) holds shared constants and stable physics
library defaults; packages layer their own defaults and experiments layer
overrides on top of it.

The entry point is [`ParamDict`](@ref). Values are read out with
[`get_parameter_values`](@ref) or by indexing. Every read is recorded, so
[`log_parameter_information`](@ref) can write a reproducible record of the
parameters a simulation used.

# Examples

```julia
import ClimaParams as CP

param_dict = CP.ParamDict(Float64)
params = CP.get_parameter_values(param_dict, ["gravitational_acceleration"])
params.gravitational_acceleration
```
"""
module ClimaParams

using TOML, Preferences
import Dates: DateTime

export ParamDict

export float_type,
    get_parameter_values,
    write_log_file,
    log_parameter_information,
    merge_parameters,
    get_tagged_parameter_values,
    get_tagged_parameter_names,
    fuzzy_match,
    @params

const NAMESTYPE =
    Union{AbstractVector{S}, NTuple{N, S} where {N}} where {S <: AbstractString}

const DEFAULT_PARAMS_FILEPATH = joinpath(@__DIR__, "parameters.toml")

"""
    ParamDict{FT}
    ParamDict(FT; defaults = (), overrides = (), base = DEFAULT_PARAMS_FILEPATH)

A parameter dictionary holding the effective set of parameters layered from:

1. `base`: base defaults as a TOML filepath or `AbstractDict` (default: `src/parameters.toml`).
2. `defaults`: package default TOML path(s) or `AbstractDict`(s). Duplicate keys across
   `base` and `defaults` throw an error; use [`merge_parameters`](@ref) with `override = true`
   for intentional dependency overrides.
3. `overrides`: ordered experiment/calibration TOML path(s) or `AbstractDict`(s). Later
   entries override earlier ones per attribute, unknown keys throw an error, and only this
   layer populates `override_dict`.

`FT` is the floating-point type that `"float"` parameters are converted to.

# Fields
- `data::Dict`: The main dictionary holding the complete, merged set of parameter values and their metadata.
- `override_dict::Union{Nothing, Dict}`: A dictionary containing only parameters from `overrides`, used for usage tracking. Is `nothing` when no overrides are provided.
"""
struct ParamDict{FT}
    "The main dictionary holding the complete, merged set of parameter values and their metadata."
    data::Dict
    "A dictionary containing only parameters from `overrides`, used for usage tracking. Is `nothing` when no overrides are provided."
    override_dict::Union{Nothing, Dict}
end

# Wrap a single filepath or Dict before iterating (both are iterable in Julia).
_as_iterable(::Nothing) = ()
_as_iterable(x::Union{AbstractString, AbstractDict}) = (x,)
_as_iterable(xs) = xs

function ParamDict(
    ::Type{FT};
    defaults = (),
    overrides = (),
    base::Union{AbstractString, AbstractDict} = DEFAULT_PARAMS_FILEPATH,
) where {FT <: AbstractFloat}
    data = merge_parameters(
        Iterators.flatten(((base,), _as_iterable(defaults)));
        override = false,
    )
    merged_overrides = merge_parameters(_as_iterable(overrides); override = true)
    isempty(merged_overrides) && return ParamDict{FT}(data, nothing)

    unknown = setdiff(keys(merged_overrides), keys(data))
    isempty(unknown) || error(
        "Unknown override parameter(s): $(join(sort!(collect(unknown)), ", ")).",
    )
    for (name, entry) in merged_overrides
        merge!(data[name], deepcopy(entry))
    end
    return ParamDict{FT}(data, merged_overrides)
end

"""
    float_type(pd::ParamDict)

Return the float type `FT` with which the parameter dictionary `pd` was initialized.

Downstream constructors should derive `FT` from this function rather than
hard-coding a float type.

# Examples

```julia
param_dict = CP.ParamDict(Float32)
CP.float_type(param_dict)  # Float32
```
"""
float_type(::ParamDict{FT}) where {FT} = FT

"""
    iterate(pd::ParamDict, [state])

Iterate over the underlying `name => metadata` pairs of `pd`.

The second element of each pair is the raw metadata `Dict` read from the TOML
file (`"value"`, `"type"`, `"description"`, ...), *not* the typed value.
Use [`Base.getindex`](@ref) or [`get_parameter_values`](@ref) to obtain typed
values.
"""
Base.iterate(pd::ParamDict, state) = Base.iterate(pd.data, state)
Base.iterate(pd::ParamDict) = Base.iterate(pd.data)


"""
    getindex(pd::ParamDict, name)

Retrieve the parameter `name`, converted to the type declared in the TOML file.

The parameter is logged as used by the component `"getindex"`, so values read
this way still appear in the file written by [`write_log_file`](@ref).

# Arguments
- `name`: The name of the parameter to retrieve.

# Returns
The parameter's value, cast to the type given by its `type` metadata (e.g.
`FT`, `Int`, `String`, `Bool`, `DateTime`). Array-valued parameters return a
`Vector` of that type.

# Examples

```julia
param_dict = CP.ParamDict(Float64)
param_dict["planet_radius"]  # 6.371e6
```

See also [`get_parameter_values`](@ref).
"""
function Base.getindex(pd::ParamDict, i)
    val = _getindex(pd, i)
    log_component!(pd, (i,), "getindex")
    return val
end

"""
    _getindex(pd::ParamDict, name)

Retrieve the parameter `name`, converted to the type declared in the TOML file,
without logging it as used.

Called from [`Base.getindex`](@ref) and [`get_parameter_values`](@ref), which
handle logging themselves.
"""
function _getindex(pd::ParamDict, i)
    param_data = getindex(pd.data, i)
    param_value = param_data["value"]
    param_type = get(param_data, "type", nothing)
    isnothing(param_type) && error("No type found for parameter `$i`")

    if param_value isa AbstractVector
        val = map(x -> _get_typed_value(pd, x, i, param_type), param_value)
    else
        val = _get_typed_value(pd, param_value, i, param_type)
    end
    return val
end

"""
    log_component!(pd::ParamDict, names::NAMESTYPE, component::AbstractString)

Log that a set of parameters is used by the model `component`.

This function modifies the parameter dictionary in-place by adding or appending
the `component` string to a `"used_in"` entry for each parameter specified in `names`.
This is crucial for tracking which parameters are active in a simulation.

# Arguments
- `pd`: The parameter dictionary to be modified.
- `names`: A vector or tuple of strings with the names of parameters to log.
- `component`: The name of the model component using the parameters.
"""
function log_component!(
    pd::ParamDict,
    names::NAMESTYPE,
    component::AbstractString,
)
    component_key = "used_in"
    data = pd.data
    for name in names
        for (key, val) in data
            name ≠ key && continue
            data[key][component_key] = if component_key in keys(data[key])
                unique([data[key][component_key]..., component])
            else
                [component]
            end
        end
    end
end

"""
    _get_typed_value(pd::ParamDict, val, valname, valtype)

Convert a raw parameter `val` to the Julia type named by the `valtype` string
from the TOML file.

Called from [`_getindex`](@ref).

# Arguments
- `pd`: The parameter dictionary, used to get the float type.
- `val`: The raw value of the parameter.
- `valname`: The name of the parameter, used in error messages.
- `valtype`: The type string: `"float"`, `"integer"`, `"string"`, `"bool"`, or `"datetime"`.

# Returns
The value `val` converted to the corresponding type. Throws an error for an
unrecognized `valtype`.
"""
function _get_typed_value(
    pd::ParamDict{FT},
    val,
    valname::AbstractString,
    valtype,
) where {FT}
    valid_types = Dict(
        "float" => FT,
        "integer" => Int,
        "string" => String,
        "bool" => Bool,
        "datetime" => DateTime,
    )
    if valtype in keys(valid_types)
        return valid_types[valtype](val)
    else
        error(
            """ For parameter with identifier: $valname, the attribute: type = $valtype, is not recognised,
            please select from: $(keys(valid_types))
            """,
        )
    end
end

"""
    get_parameter_values(pd, name, [component])
    get_parameter_values(pd, names, [component])
    get_parameter_values(pd, name_map, [component])
    get_parameter_values(pd, name_map...; component = nothing)

Retrieve parameter values from `pd` as a `NamedTuple`, converted to the types
declared in the TOML file.

Parameters can be requested either by name, in which case the TOML names become
the `NamedTuple` keys, or through a `name_map`, which renames them to shorter
local names.

If `component` is given, the parameters are also logged as used by that
component, so they appear with a `used_in` entry in the file written by
[`write_log_file`](@ref).

# Arguments
- `name::AbstractString`: A single parameter name.
- `names`: A `Vector` or `Tuple` of parameter names.
- `name_map`: A `Dict`, `NamedTuple`, or iterable of `Pair`s mapping the TOML
  parameter name to the desired local name, e.g.
  `"gravitational_acceleration" => "g"`. Keys and values may be `String`s or
  `Symbol`s.
- `component`: The name of the model component reading these parameters. In the
  varargs method it is a keyword argument; in all others it is the third
  positional argument.

# Returns
A `NamedTuple` keyed by the parameter names, or by the local names when a
`name_map` is used.

!!! note "Field order"
    With a `name_map`, the fields of the returned `NamedTuple` follow the
    iteration order of the underlying `Dict`, not the order in which the pairs
    were written. Splat the result into keyword arguments, as
    [`create_parameter_struct`](@ref) does, rather than into positional ones.

# Examples

```julia
# Retrieve by name
params = CP.get_parameter_values(
    toml_dict,
    ["gravitational_acceleration", "planet_radius"],
)
params.gravitational_acceleration  # 9.81

# Retrieve, rename, and log the use
params = CP.get_parameter_values(
    toml_dict,
    Dict("gravitational_acceleration" => "g"),
    "Thermodynamics",
)
params.g  # 9.81

# Varargs form; `component` is a keyword argument here
params = CP.get_parameter_values(
    toml_dict,
    :gravitational_acceleration => :g,
    :planet_radius => :R_p;
    component = "Thermodynamics",
)
```

See also [`get_tagged_parameter_values`](@ref) and [`create_parameter_struct`](@ref).
"""
function get_parameter_values(
    pd::ParamDict,
    names::AbstractString,
    component = nothing,
)
    return get_parameter_values(pd, [names], component)
end

function get_parameter_values(
    pd::ParamDict,
    names::NAMESTYPE,
    component::Union{AbstractString, Nothing} = nothing,
)
    if !isnothing(component)
        log_component!(pd, names, component)
    end
    return NamedTuple(map(x -> Symbol(x) => _getindex(pd, x), names))
end



function get_parameter_values(
    pd::ParamDict,
    name_map::Union{AbstractVector{Pair{S, S}}, NTuple{N, Pair}},
    component = nothing,
) where {S, N}
    return get_parameter_values(pd, Dict(name_map), component)
end

function get_parameter_values(
    pd::ParamDict,
    name_map::Vararg{Pair};
    component = nothing,
)
    return get_parameter_values(
        pd,
        Dict(Symbol(key) => Symbol(value) for (key, value) in name_map),
        component,
    )
end

function get_parameter_values(
    pd::ParamDict,
    name_map::Dict{S, S},
    component = nothing,
) where {S <: AbstractString}

    return get_parameter_values(
        pd,
        Dict(Symbol(key) => Symbol(value) for (key, value) in name_map),
        component,
    )
end

function get_parameter_values(
    pd::ParamDict,
    name_map::NamedTuple,
    component = nothing,
)
    return get_parameter_values(pd, Dict(pairs(name_map)), component)
end

function get_parameter_values(
    pd::ParamDict,
    name_map::Dict{Symbol, Symbol},
    component = nothing,
)
    params = get_parameter_values(pd, string.(keys(name_map)), component)
    return (;
        [
            short_name => getfield(params, long_name) for
            (long_name, short_name) in name_map
        ]...
    )
end

"""
    create_parameter_struct(param_struct_type, toml_dict, name_map, [nested_structs])

Construct an instance of a parameter struct from a TOML dictionary.

Retrieve all required parameter values using `name_map` and instantiate
`param_struct_type`, including any `nested_structs`.

This function makes several assumptions about the parameter struct:
- It has a constructor that accepts keyword arguments for its fields.
- Its first type parameter is the floating-point type (e.g., `MyParams{FT}`).
- All nested parameter structs required by the constructor are passed via `nested_structs`.

# Arguments
- `param_struct_type`: The type of the parameter struct to be created (e.g., `MyParams`).
- `toml_dict::ParamDict`: The TOML dictionary containing the parameter values.
- `name_map`: A `Dict` or other iterable of `Pair`s to map TOML names to struct field names.
- `nested_structs`: A `NamedTuple` of already-constructed nested parameter structs, if any.

# Examples

```julia
Base.@kwdef struct GravityParameters{FT}
    g::FT
    planet_radius::FT
end

name_map = Dict("gravitational_acceleration" => "g", "planet_radius" => "planet_radius")
params = CP.create_parameter_struct(GravityParameters, toml_dict, name_map)
```
"""
function create_parameter_struct(
    param_struct_type,
    toml_dict,
    name_map,
    nested_structs = (;),
)
    params = get_parameter_values(toml_dict, name_map)
    FT = float_type(toml_dict)
    return param_struct_type{FT, typeof.(values(nested_structs))...}(;
        params...,
        nested_structs...,
    )
end

# Read a TOML file or copy an AbstractDict into `Dict{String, Any}` entries so
# caller dicts are not mutated and narrow-eltype dicts (e.g. `Dict{String, String}`)
# can store `"used_in" => Vector{String}` during usage logging.
_read_parameters(path::AbstractString) = TOML.parsefile(path)
_read_parameters(dict::AbstractDict) = Dict{String, Any}(
    String(k) =>
        Dict{String, Any}(String(ak) => deepcopy(av) for (ak, av) in v) for
    (k, v) in dict
)

"""
    merge_parameters(layers; override::Bool = false)

Parse and merge parameter `layers` (an iterable of TOML file paths or `AbstractDict`s)
into a `Dict{String, Any}`.

When `override = false` (default), any duplicate parameter key throws an error.
When `override = true`, later layers merge per-attribute into earlier entries so
partial overrides preserve existing metadata such as `type` and `description`.
"""
function merge_parameters(layers; override::Bool = false)
    merged = Dict{String, Any}()
    for layer in layers
        for (name, entry) in _read_parameters(layer)
            if haskey(merged, name)
                override || error("Duplicate parameter entry: `$name`.")
                merge!(merged[name], entry)
            else
                merged[name] = entry
            end
        end
    end
    return merged
end

"""
    check_override_parameter_usage(pd::ParamDict, strict::Bool)

Verify that every parameter supplied in an override file was used during the
simulation, by checking for the `"used_in"` log entry.

Does nothing when `pd` was created without an override file.

# Arguments
- `strict`: If `true`, throw an error when any override parameter is unused. If
  `false`, only warn.
"""
check_override_parameter_usage(pd::ParamDict, strict::Bool) =
    check_override_parameter_usage(pd, strict, pd.override_dict)

check_override_parameter_usage(pd::ParamDict, strict::Bool, ::Nothing) = nothing

function check_override_parameter_usage(
    pd::ParamDict,
    strict::Bool,
    override_dict,
)
    unused_override = Dict()
    for (key, _) in override_dict
        logged_val = pd.data[key]
        unused_override[key] = !("used_in" in keys(logged_val))
    end
    if any(values(unused_override))
        unused_override_keys = collect(keys(unused_override))
        filter!(key -> unused_override[key], unused_override_keys)
        @warn(
            string(
                "Keys are present in parameter file but not used ",
                "in the simulation. \n Typically this is due to ",
                "a mismatch in parameter name in toml and in source. ",
                "Offending keys: $(unused_override_keys)",
            )
        )
        if strict
            @error(
                "At least one override parameter set and not used in simulation"
            )
            error(
                "Halting simulation due to unused parameters." *
                "\n Typically this is due to a typo in the parameter name." *
                "\n change `strict` flag to `false` to prevent this causing an exception",
            )
        end
    end
    return nothing
end

"""
    check_override_parameter_usage(pd::ParamDict, params, strict::Bool)

Verify that the subset of override parameters listed in `params` was used during
the simulation, by checking for the `"used_in"` log entry.

Throws an error if `pd` was created without an override file, or if any name in
`params` is absent from it.

# Arguments
- `params`: An iterable of parameter names, each of which must appear in the
  override file.
- `strict`: If `true`, throw an error when any of these parameters is unused. If
  `false`, only warn.
"""
function check_override_parameter_usage(pd::ParamDict, params, strict::Bool)
    isnothing(pd.override_dict) &&
        error("Override file was not provided when creating ParamDict")
    params = Set(params)
    params_not_in_override =
        filter(param -> param ∉ keys(pd.override_dict), params)
    isempty(params_not_in_override) || error(
        "Parameters ($(join(params_not_in_override, ", "))) does not exist in override file",
    )
    override_dict = Dict(k => v for (k, v) in pd.override_dict if k in params)
    return check_override_parameter_usage(pd, strict, override_dict)
end

"""
    write_log_file(pd::ParamDict, filepath::AbstractString)

Save all *used* parameters to a TOML file at `filepath`.

Only parameters that have been logged with [`log_component!`](@ref) are written,
so the result is a record of the parameters an experiment read. The
file is itself a valid parameter file and can be passed back as `overrides`
to reproduce the run.

# Arguments
- `pd`: The parameter dictionary containing usage logs.
- `filepath`: The path where the log file will be saved.
"""
function write_log_file(pd::ParamDict, filepath::AbstractString)
    used_parameters = Dict()
    for (key, val) in pd.data
        if "used_in" in keys(val)
            used_parameters[key] = val
        end
    end
    open(filepath, "w") do io
        TOML.print(io, used_parameters)
    end
end


"""
    log_parameter_information(pd::ParamDict, filepath; strict::Bool = false)

Perform end-of-setup parameter handling: write the log file and check the
override file for unused entries.

Calls [`write_log_file`](@ref) to save the used parameters, then
[`check_override_parameter_usage`](@ref) to verify that every override parameter
was read by some component. Call it after all parameter structs have been
constructed and before the run starts.

# Arguments
- `filepath`: The path for the output log file.

# Keyword Arguments
- `strict = false`: If `true`, error when override parameters are unused;
  otherwise warn.

# Examples

```julia
param_dict = CP.ParamDict(Float64; overrides = "my_experiment.toml")
# ... construct parameter structs ...
CP.log_parameter_information(param_dict, "parameter_log.toml")
```
"""
function log_parameter_information(
    pd::ParamDict,
    filepath::AbstractString;
    strict::Bool = false,
)
    #[1.] write the parameters to log file
    write_log_file(pd, filepath)
    #[2.] send warnings or errors if parameters were not used
    check_override_parameter_usage(pd, strict)
end

"""
    print(pd::ParamDict, io::IO = stdout)

Print the full contents of `pd`, including all metadata, as TOML.

The arguments are in the opposite order to the Julia convention. There is
deliberately no `print(io::IO, pd)` method: defining one would also capture
`println(pd)`, `string(pd)`, and string interpolation, which fall through to
`show` and give a one-line summary.

Use [`write_log_file`](@ref) to write only the parameters that were used.
"""
Base.print(td::ParamDict, io::IO = stdout) = TOML.print(io, td.data)

"""
    show(io::IO, pd::ParamDict)

Show a one-line summary of `pd`: its float type and the number of parameters it
holds.
"""
function Base.show(io::IO, d::ClimaParams.ParamDict{FT}) where {FT}
    n = length(d.data)
    print(io, "ParamDict{$FT} with $n parameters")
end

"""
    ==(pd1::ParamDict, pd2::ParamDict)

Compare two parameter dictionaries.

Two `ParamDict`s are equal when they share a float type and hold identical
parameter data and override data. Because usage logging writes a `used_in` entry
into the data, two dictionaries built from the same files compare unequal once
different parameters have been read from them.
"""
function Base.:(==)(pd1::ParamDict{FT1}, pd2::ParamDict{FT2}) where {FT1, FT2}
    return FT1 == FT2 &&
           pd1.data == pd2.data &&
           pd1.override_dict == pd2.override_dict
end

"""
    get_tagged_parameter_names(pd::ParamDict, tag)

Return the names of all parameters carrying the given `tag`, or any of the given
`tags`.

Tag matching is case-insensitive and ignores punctuation and whitespace; see
[`fuzzy_match`](@ref).

# Arguments
- `tag::Union{AbstractString, Vector{<:AbstractString}}`: The tag, or vector of tags, to search for.

# Returns
`Vector{String}`: the names of the parameters carrying the tag(s), in
unspecified order. Empty if no parameter carries the tag.

!!! note "The default file is untagged"
    No parameter in the bundled `parameters.toml` currently carries a `tag`, so
    these functions only return entries supplied through `defaults` or `overrides`. See
    [Parameter tags](@ref).
"""
function get_tagged_parameter_names(pd::ParamDict, tag::AbstractString)
    data = pd.data
    ret_values = String[]
    for (key, val) in data
        if any(fuzzy_match.(tag, get(val, "tag", [])))
            push!(ret_values, key)
        end
    end
    return ret_values
end

get_tagged_parameter_names(
    pd::ParamDict,
    tags::Vector{S},
) where {S <: AbstractString} =
    vcat(map(x -> get_tagged_parameter_names(pd, x), tags)...)

"""
    fuzzy_match(s1::AbstractString, s2::AbstractString)

Compare two strings for equality, ignoring case and select punctuation.

The characters `[' ', '_', '*', '.', ',', '-', '(', ')']` are stripped from both strings before comparison.
"""
function fuzzy_match(s1::AbstractString, s2::AbstractString)
    strip_chars(x) = replace(x, [' ', '_', '*', '.', ',', '-', '(', ')'] => "")
    return lowercase(strip_chars(s1)) == lowercase(strip_chars(s2))
end

"""
    get_tagged_parameter_values(pd::ParamDict, tag)

Return the values of all parameters carrying the given `tag`, or any of the given
`tags`.

# Arguments
- `tag::Union{AbstractString, Vector{<:AbstractString}}`: The tag, or vector of tags, to search for.

# Returns
A `NamedTuple` keyed by parameter name. Empty if no parameter carries the tag.

# Examples

```julia
param_dict = CP.ParamDict(Float64; defaults = "tagged_parameters.toml")
CP.get_tagged_parameter_values(param_dict, "SurfaceFluxes")
```

See also [`get_tagged_parameter_names`](@ref).
"""
get_tagged_parameter_values(pd::ParamDict, tag::AbstractString) =
    get_parameter_values(pd, get_tagged_parameter_names(pd, tag))

get_tagged_parameter_values(
    pd::ParamDict,
    tags::Vector{S},
) where {S <: AbstractString} =
    merge(map(x -> get_tagged_parameter_values(pd, x), tags)...)

const CLIMA_PARAMS_MODE = @load_preference("CLIMA_PARAMS_MODE", "type")
@static if !(CLIMA_PARAMS_MODE in ("bits", "type"))
    error("`CLIMA_PARAMS_MODE` preference must be either \"bits\" or \"type\"")
end

"""
    @params struct ... end

Modify a struct definition based on the `CLIMA_PARAMS_MODE` preference value
(see [`Preferences.jl`](https://github.com/JuliaPackaging/Preferences.jl)):
 - With `CLIMA_PARAMS_MODE` set to "bits", `@params` is equivalent to `@kwdef`.
 - With `CLIMA_PARAMS_MODE` set to "type" (default), `@params` sets every struct
   field to `nothing`, moving the actual field values into a new `Tuple` type
   parameter. It also defines the same constructors as `@kwdef`, and it modifies
   `getproperty` to extract values from the struct's type instead of its fields.

From a user perspective, the resulting struct can be constructed, accessed, and
used for method dispatch the same way with either value of `CLIMA_PARAMS_MODE`.
The main difference between the two modes has to do with `Core` functions like
`getfield`/`fieldtype`, which return actual field values/types in "bits" mode,
but always return `nothing`/`Nothing` in "type" mode. So, although `fieldnames`
and `propertynames` return the same names in both "bits" mode and "type" mode,
only `getproperty` can be used to obtain the same field values in either mode,
and only `typeof(getproperty(...))` can be used to get the same field types.

The default value of `CLIMA_PARAMS_MODE` is "type", which turns the struct into
a singleton whose field values are stored in instruction memory instead of
registers. This lowers the register usage of GPU kernels, and it also lowers the
latency of code that uses one set of field values, which get constant-folded
during compilation. For applications that construct many sets of field values,
such as calibration runs, setting `CLIMA_PARAMS_MODE` to "bits" keeps the struct
as a non-singleton, so that its fields can be updated without any recompilation.

To switch from "type" mode to "bits" mode, add this to the local `Project.toml`:
```
[preferences.ClimaParams]
CLIMA_PARAMS_MODE = "bits"
```
If `ClimaParams.jl` is not an explicit dependency, the following is also needed:
```
[extras]
ClimaParams = "5c42b081-d73a-476f-9059-fd94b934656c"
```
Alternatively, `Preferences.@set_preferences!` can be used to enable "bits" mode
from a Julia script. Since `CLIMA_PARAMS_MODE` must be known during compilation,
changing its value requires restarting Julia (it is not tracked by `Revise.jl`).
"""
macro params(expr)
    kwdef_expr = macroexpand(__module__, :(@kwdef $expr))
    CLIMA_PARAMS_MODE == "bits" && return esc(kwdef_expr)

    expr_with_new_param(x, param) =
        x isa Symbol ? :($x{$param}) :
        Meta.isexpr(x, :curly) ? (push!(x.args, param); x) :
        (x.args[1] = expr_with_new_param(x.args[1], param); x)
    expr_without_supertype(x) = Meta.isexpr(x, :curly) ? x : x.args[1]

    value_expr(x) = x isa Symbol ? x : x.args[1]
    inferred_constraint_expr(x) = x isa Symbol ? :Any : x.args[2]
    converted_value_expr(x) =
        x isa Symbol ? x : :(convert($(x.args[2]), $(x.args[1])))

    is_inferred_from_expr(param, x) =
        Meta.isexpr(x, :curly) ? is_inferred(param, x.args) : param == x
    is_inferred(param, inferred_constraint_exprs) =
        any(Base.Fix1(is_inferred_from_expr, param), inferred_constraint_exprs)

    # Add a new type parameter and set every field's type to Nothing. Record the
    # original parameter and field expressions, and also the typename Symbol T.
    struct_expr = kwdef_expr.args[2].args[2]
    struct_expr.args[1] && error("Mutable structs are not supported by @params")
    struct_expr.args[2] = expr_with_new_param(struct_expr.args[2], gensym())
    (T, param_exprs..., _) = expr_without_supertype(struct_expr.args[2]).args
    field_exprs = Any[]
    for (index, inner_expr) in enumerate(struct_expr.args[3].args)
        (Meta.isexpr(inner_expr, :function) || Meta.isexpr(inner_expr, :(=))) &&
            error("Inner constructors are not supported by @params")
        inner_expr isa Symbol || Meta.isexpr(inner_expr, :(::)) || continue
        struct_expr.args[3].args[index] = :($(value_expr(inner_expr))::Nothing)
        push!(field_exprs, inner_expr)
    end

    # Modify the two default constructors generated in "bits" mode (one without
    # field type conversion, and another with conversion) to store field values
    # in the new type parameter as a Tuple. If the other type parameters cannot
    # all be inferred, or if none of the fields have constraints that require
    # conversion, only one of the default constructors needs to be generated.
    fields = Iterators.map(value_expr, field_exprs)
    nothing_fields = Iterators.map(Returns(:nothing), field_exprs)
    constraints = Iterators.map(inferred_constraint_expr, field_exprs)
    other_params = Iterators.map(value_expr, param_exprs)
    all_inferred = all(Base.Fix2(is_inferred, constraints), other_params)
    check_isbits = :(
        isbits(values) || error("Only isbits values are supported by @params")
    )
    if all_inferred
        new_param = :(values = ($(fields...),); $check_isbits; values)
        non_converting_constructor =
            isempty(param_exprs) ?
            :($T($(field_exprs...)) = $T{$new_param}($(nothing_fields...))) :
            :(
                $T($(field_exprs...)) where {$(param_exprs...)} =
                    $T{$(other_params...), $new_param}($(nothing_fields...))
            )
        push!(kwdef_expr.args, non_converting_constructor)
    end
    if !all_inferred || any(!=(:Any), constraints)
        converted_fields = Iterators.map(converted_value_expr, field_exprs)
        new_param = :(values = ($(converted_fields...),); $check_isbits; values)
        converting_constructor =
            isempty(param_exprs) ?
            :($T($(fields...)) = $T{$new_param}($(nothing_fields...))) :
            :(
                $T{$(other_params...)}($(fields...)) where {$(param_exprs...)} =
                    $T{$(other_params...), $new_param}($(nothing_fields...))
            )
        push!(kwdef_expr.args, converting_constructor)
    end

    # Modify getproperty to extract field values from the new type parameter.
    any_params = Iterators.map(Returns(:(<:Any)), param_exprs)
    T_with_any_params = :($T{$(any_params...), values})
    field_names = Iterators.map(QuoteNode, fields)
    getproperty_method = :(
        Base.getproperty(::$T_with_any_params, name::Symbol) where {values} =
            getfield(NamedTuple{($(field_names...),)}(values), name)
    )
    push!(kwdef_expr.args, getproperty_method)

    return esc(kwdef_expr)
end

end # module
