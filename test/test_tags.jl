import ClimaParams as CP
using Test

@testset "Tags" begin
    tagged_defaults = Dict(
        "tag_param_a" =>
            Dict("value" => 1.0, "type" => "float", "tag" => ["MyScheme"]),
        "tag_param_b" => Dict(
            "value" => 2.0,
            "type" => "float",
            "tag" => ["MyScheme", "Other"],
        ),
        "untagged_param" => Dict("value" => 3.0, "type" => "float"),
    )
    pd = CP.ParamDict(Float32; defaults = tagged_defaults)
    expected_names = ["tag_param_a", "tag_param_b"]
    expected_params = CP.get_parameter_values(pd, expected_names)

    @test pairs(expected_params) ==
          pairs(CP.get_tagged_parameter_values(pd, ["my sch*eme"]))
    @test expected_names ==
          sort(CP.get_tagged_parameter_names(pd, ["my sch*eme"]))
end
