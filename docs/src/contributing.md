```@meta
CurrentModule = ClimaParams
```

# Adding and Changing Parameters

## Adding a new parameter

- **Component-specific parameter (most cases):**
  1. Add the entry (`value`, `type`, `description`) to your package's default
     TOML file (e.g. `toml/default_parameters.toml`).
  2. Pass that file to [`ParamDict`](@ref) via `defaults` (or pre-merge with
     [`merge_parameters`](@ref) using `override = true` if your package also
     overrides a dependency's default).
  3. Read it into your parameter struct via [`get_parameter_values`](@ref).
  No PR to `ClimaParams.jl` is needed; experiment TOMLs in `overrides` can now
  override it.
- **Shared constant or stable-library parameter:** Open a PR to
  `ClimaParams.jl` adding it to `src/parameters.toml` following the conventions
  below.

## Conventions for `src/parameters.toml`

Add a parameter to `src/parameters.toml` only when it is a **shared
physical/planetary constant** or a default for a **stable physics library**
(Thermodynamics, SurfaceFluxes, Insolation, RRTMGP, or shared seawater
constants), does not vary in space or time within a simulation, and depends only
on constants and other ClimaParams parameters.

- **Naming:** Globally unique `snake_case`, spelled out (e.g.
  `molar_mass_dry_air`; map to short symbols via [Name Maps](@ref)). Prefix or
  suffix scheme families (`raupach_*`, `charnock_*`, `*_grachev`). Renaming or
  removing an existing key is a breaking change.
- **Descriptions:** Complete sentence(s) ending in a period, SI units in
  parentheses using Unicode superscripts (`(m s⁻²)`, `(unitless)`), LaTeX math
  delimited by `$` (escaped backslashes in TOML strings), and
  `Source: Author et al. (year), DOI: 10.xxxx/yyyy.` for empirical values.
- **Placement:** Place entries under the appropriate `##` section / `#`
  subsection (separated by a blank line; comments immediately above a key are
  notes, not headings). The [Parameter List](@ref) page follows file order.
- **Values & calibration metadata:** Values must be in SI units matching `type`.
  Do not add `prior` or `constraint` to `src/parameters.toml`; those belong in
  calibration `overrides` (see [Calibration Metadata](@ref)).

## Pull request checklist

1. Add or update the entry in `src/parameters.toml` (state old/new value and
   source if changing an existing default) and add a `NEWS.md` bullet.
2. Name the downstream package or PR that reads the parameter.
3. Run tests (`test/toml_format.jl` checks the conventions above):
   ```
   julia --project=. -e 'using Pkg; Pkg.test()'
   ```
4. Format any Julia edits:
   ```
   julia -e 'using JuliaFormatter; format(".")'
   ```
5. Build docs if you touched `docs/`:
   ```
   julia --project=docs -e 'using Pkg; Pkg.develop(path="."); Pkg.instantiate()'
   julia --project=docs docs/make.jl
   ```
