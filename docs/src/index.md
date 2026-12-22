```@meta
CurrentModule = ClimaParams
```

# ClimaParams.jl

ClimaParams.jl provides the parameter interface and shared base constants for
the [Climate Modeling Alliance (CliMA)](https://github.com/CliMA) ecosystem.
Shared physical constants and stable physics library defaults live in
`ClimaParams.jl` (`base`), model packages own their own defaults (`defaults`),
and experiments or calibrations layer `overrides` on top into one
[`ParamDict`](@ref). Entries can also carry `prior` and `constraint` fields for
[EnsembleKalmanProcesses.jl](https://github.com/CliMA/EnsembleKalmanProcesses.jl);
see [Calibration Metadata](@ref).

## Installation

```julia
julia> ]
pkg> add ClimaParams
```

## Quickstart

```@example quickstart
import ClimaParams as CP

param_dict = CP.ParamDict(Float64)
constants = CP.get_parameter_values(
    param_dict,
    ["gravitational_acceleration", "planet_radius", "light_speed"],
)
params = CP.get_parameter_values(
    param_dict,
    Dict("universal_gas_constant" => "R", "gravitational_acceleration" => "g"),
)
params.R
```

To layer package defaults or customize values for an experiment, pass `defaults`
and `overrides` to [`ParamDict`](@ref); see [Layering and Overrides](@ref).

## Best Practices

1. **Give parameters descriptive, globally unique names** (no namespaces across layers).
2. **Write a `description` with SI units and a literature source.**
3. **Use name maps** to keep short local symbols in model code.
4. **Pass a component name** when reading parameters so the run log records who read what.
5. **Build immutable parameter structs** at setup rather than indexing `ParamDict` inside kernels.
6. **Call [`log_parameter_information`](@ref)** after setup to write a reproducible log and catch unused override keys (unknown override keys already fail at [`ParamDict`](@ref) construction).
