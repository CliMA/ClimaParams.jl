using Test

import ClimaParams as CP

@testset "Merge and layered ParamDict" begin
    FT = Float32
    toml_1 = joinpath(@__DIR__, "toml", "merge1.toml")
    toml_2 = joinpath(@__DIR__, "toml", "merge2.toml")

    toml_dict_1 = CP.ParamDict(FT; base = toml_1)
    toml_dict_2 = CP.ParamDict(FT; base = toml_2)

    # Individual TOMLs
    (; a) = CP.get_parameter_values(toml_dict_1, "a")
    @test a == 0.0
    @test a isa FT
    (; a) = CP.get_parameter_values(toml_dict_2, "a")
    @test a == 2
    @test a isa Int

    # Direct access and usage logging
    @test toml_dict_1["a"] == 0.0
    @test toml_dict_1["a"] isa FT
    @test toml_dict_2["a"] == 2
    @test toml_dict_2["a"] isa Int
    @test isnothing(CP.check_override_parameter_usage(toml_dict_1, true))
    @test isnothing(CP.check_override_parameter_usage(toml_dict_2, true))

    @testset "merge_parameters" begin
        # Duplicates error by default
        @test_throws ErrorException CP.merge_parameters([toml_1, toml_2])

        # Explicit opt-in override is silent and order-dependent
        merged_dict =
            @test_logs CP.merge_parameters([toml_1, toml_2]; override = true)
        merged_pd = CP.ParamDict(FT; base = merged_dict)
        (; a, b) = CP.get_parameter_values(merged_pd, ["a", "b"])
        @test a == 2
        @test a isa Int
        @test b == 3.0
        @test b isa FT

        merged_rev = CP.merge_parameters([toml_2, toml_1]; override = true)
        merged_rev_pd = CP.ParamDict(FT; base = merged_rev)
        (; a, b) = CP.get_parameter_values(merged_rev_pd, ["a", "b"])
        @test a == 0.0
        @test a isa FT
        @test b == 3.0
        @test b isa FT

        # Per-attribute merge preserves metadata and does not mutate input Dicts
        d1 = Dict(
            "x" => Dict(
                "value" => [1.0, 2.0],
                "type" => "float",
                "description" => "Original.",
            ),
        )
        d2 = Dict("x" => Dict("value" => [3.0, 4.0]))
        merged = CP.merge_parameters([d1, d2]; override = true)
        @test merged["x"]["value"] == [3.0, 4.0]
        @test merged["x"]["type"] == "float"
        @test merged["x"]["description"] == "Original."
        @test d1["x"]["value"] == [1.0, 2.0]
        push!(merged["x"]["value"], 5.0)
        @test d2["x"]["value"] == [3.0, 4.0]

        # Invalid layer type fails immediately
        @test_throws MethodError CP.merge_parameters([123])
    end

    @testset "Three-layer ParamDict" begin
        cm = Dict(
            "cm_shared" => Dict(
                "value" => 1.0,
                "type" => "float",
                "description" => "CM default.",
            ),
            "cm_only" => Dict("value" => 2.0, "type" => "float"),
        )
        ca = Dict(
            "cm_shared" => Dict("value" => 10.0),
            "ca_only" => Dict("value" => "scheme_a", "type" => "string"),
        )
        cl = Dict("cl_only" => Dict("value" => 5.0, "type" => "float"))
        coupler_ov1 = Dict(
            "cm_shared" => Dict("value" => 20.0),
            "cl_only" => Dict("value" => 6.0),
        )
        coupler_ov2 = Dict("cm_shared" => Dict("value" => 30.0))

        # Explicit dependency override via merge_parameters, then coupled ParamDict
        atmos_defaults = CP.merge_parameters([cm, ca]; override = true)
        pd = CP.ParamDict(
            Float64;
            defaults = [atmos_defaults, cl],
            overrides = [coupler_ov1, coupler_ov2],
        )
        @test pd["gravitational_acceleration"] == 9.81
        @test pd["cm_shared"] == 30.0
        @test pd.data["cm_shared"]["description"] == "CM default."
        @test pd["cm_only"] == 2.0
        @test pd["ca_only"] == "scheme_a"
        @test pd["cl_only"] == 6.0

        # override_dict contains only keys from overrides (not base or defaults)
        @test sort!(collect(keys(pd.override_dict))) == ["cl_only", "cm_shared"]
        @test isnothing(CP.check_override_parameter_usage(pd, true))

        # Input Dicts are not mutated (including narrow-eltype Dict{String, String})
        @test !haskey(ca["ca_only"], "used_in")
        @test !haskey(atmos_defaults["cm_shared"], "used_in")
        @test atmos_defaults["cm_shared"]["value"] == 10.0
        @test !haskey(coupler_ov2["cm_shared"], "used_in")
        @test !haskey(pd.override_dict["cm_shared"], "used_in")

        # Duplicate keys across base and defaults or between defaults error
        @test_throws ErrorException CP.ParamDict(
            Float64;
            defaults = Dict(
                "gravitational_acceleration" =>
                    Dict("value" => 9.8, "type" => "float"),
            ),
        )
        @test_throws ErrorException CP.ParamDict(Float64; defaults = [cm, ca])

        # Unknown keys in overrides error immediately
        @test_throws r"Unknown override parameter\(s\): bogus_param" CP.ParamDict(
            Float64;
            defaults = cl,
            overrides = Dict("bogus_param" => Dict("value" => 1.0)),
        )

        # Single path/Dict, nothing, empty base, and empty overrides normalization
        pd_empty_base = CP.ParamDict(
            FT;
            base = Dict(),
            defaults = toml_1,
            overrides = Dict("a" => Dict("value" => 4.0)),
        )
        @test pd_empty_base["a"] == 4.0f0
        @test isnothing(
            CP.ParamDict(FT; defaults = nothing, overrides = nothing).override_dict,
        )
        @test isnothing(CP.ParamDict(FT; overrides = Dict()).override_dict)
        @test isnothing(CP.ParamDict(FT; overrides = [Dict()]).override_dict)
        @test_throws TypeError CP.ParamDict(FT; base = nothing)
    end
end
