```@meta
CurrentModule = ClimaParams
```

# API

```@docs
ClimaParams
```

## Constructing Dictionaries

```@docs
ParamDict
merge_parameters
float_type
```

## Retrieving Parameters

```@docs
get_parameter_values
Base.getindex
get_tagged_parameter_values
get_tagged_parameter_names
fuzzy_match
```

## Parameter Structs

```@docs
create_parameter_struct
@params
```

## Logging and Validation

```@docs
log_parameter_information
write_log_file
check_override_parameter_usage
log_component!
```

## Base Methods

```@docs
Base.iterate
Base.print
Base.show
Base.:(==)
```
