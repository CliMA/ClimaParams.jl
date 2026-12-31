ClimaParams.jl Release Notes
========================
main
-------

v1.3.17
-------
- Remove `snow_deposition_liquid_attenuation_strength`,
  `snow_deposition_liquid_attenuation_temperature`,
  `snow_deposition_liquid_attenuation_temperature_width`, and
  `snow_deposition_liquid_attenuation_reference_humidity` (added in v1.3.16 for
  the closed `CloudMicrophysics.jl#903` and unused across CliMA packages).
- Add six parameters for dry-air transport and 1-moment snow vapor exchange:
  `water_vapor_diffusivity_at_freezing`,
  `water_vapor_diffusivity_temperature_exponent`,
  `air_dynamic_viscosity_at_freezing`,
  `air_dynamic_viscosity_sutherland_temperature`,
  `air_thermal_conductivity_sutherland_temperature`, and
  `snow_capacitance_to_diameter_ratio` (`0.25`).
- The 1-moment snow scheme uses `thermal_conductivity_of_air`
  (`0.024 W m⁻¹ K⁻¹`) as the reference conductivity at freezing and
  `SB2006_reference_air_density` (`1.225 kg m⁻³`) to scale the fall speed
  for ventilation. Overrides of these parameters also affect their existing
  uses in constant air transport and the SB2006 scheme, respectively.
- Correct the unit in the description of `M1996_area_coeff_gamma`. The value 0.2285 is in the cgs
  units of Mitchell (1996), cm^(2-σ), not in m^(2-σ), and is unchanged.
- State in the description of `BF1995_mass_coeff_alpha` that it holds for the mean dimension of the
  particles, and how to convert it to SI.

v1.3.16
-------
- Add `snow_deposition_liquid_attenuation_strength` (default `0.0`),
  `snow_deposition_liquid_attenuation_temperature` (`260.0 K`),
  `snow_deposition_liquid_attenuation_temperature_width` (`2.0 K`), and
  `snow_deposition_liquid_attenuation_reference_humidity` (`1e-6 kg kg⁻¹`) for
  the `DepositionWithLiquidAttenuation` 1-moment snow deposition option.

v1.3.15
-------
- Add `mole_fraction_of_water_in_seawater` (0.98), which lowers the saturation vapor pressure over the
  ocean by Raoult's law.
- Restrict the `io` argument of `print(pd::ParamDict, io)` to `IO`, so that loading ClimaParams
  does not invalidate compiled `print` methods of other packages.

v1.3.14
-------
- Add `Chen2022_small_ice_terminal_velocity_max` (default 1.5 m/s), the asymptotic bound on the
  cloud ice terminal velocity in the CloudMicrophysics 1-moment scheme.
- Add `temperature_graupel_removal` (263.15 K) for the graupel removal of the 1-moment scheme.

v1.3.13
-------
- Change the default `temperature_rain_collision_snow` to 272.15 K (1 K below freezing).

v1.3.12
-------
- Change the default `temperature_rain_collision_snow` to 260K.
  Delete `temperature_rain_collision_rain`.

v1.3.11
-------
- No news

v1.3.10
-------
- Add `temperature_rain_collision_snow` (233 K) and `temperature_rain_collision_rain` (273.15 K), the
  temperatures between which the liquid fraction of the products of rain collisions with cloud ice and
  snow ramps from 0 to 1 in the LiquidFractionRamp option of the CloudMicrophysics 1-moment scheme.

v1.3.8
-------
- Add `ogw_tofd_coefficient` (default `1.0`), the amplitude of the Beljaars et al. (2004)
  turbulent orographic form drag in the ClimaAtmos orographic gravity wave scheme relative to
  the IFS (`1` reproduces the IFS, `0` disables it).

v1.3.7
-------
- Add `temperature_cloud_ice_deposition_max` and `temperature_cloud_ice_vapor_nucleation`, the
  temperature limits of vapor deposition onto cloud ice for the TemperatureDependentIceNumber cloud ice
  formation of the CloudMicrophysics 1-moment scheme.

v1.3.6
-------
- Add max snow and rain sedimentation velocity for Chen 2022 precipitation
  sedimentation scheme
- Change the default of `ogw_smoothing_scale_fraction` from `0.15` to `1.0`.
- Change the default of `precipitation_evaporation_coefficient` from `0.0` to
  `1.36e-4` s⁻¹.

v1.3.3
-------
- Normalize the dimensional inputs of the Khairoutdinov and Kogan (2000)
  warm-rain rates: add `KK2000_reference_cloud_droplet_number_concentration`
  (`N_ref`, 1e6 m⁻³, i.e. 1 cm⁻³, the unit of the original fit) and
  `KK2000_reference_air_density` (`ρ_ref`, 1 kg m⁻³), so that the rates read
  `A q_lcl^a (N_d/N_ref)^b (ρ/ρ_ref)^c` and `A (q_lcl q_rai)^a (ρ/ρ_ref)^b`
  with `A` in s⁻¹. The default of `KK2000_autoconversion_coeff_A` changes
  from `7.42e13` (the coefficient for `N_d` in m⁻³) to the published `1350`;
  the two agree to 0.02 %, the rounding of that unit conversion.

v1.3.2
-------
- Add `precipitation_timescale_updraft_ratio` (default `1.0`, unitless): the
  0-moment precipitation formation timescale for EDMF updraft condensate in
  ClimaAtmos is this ratio times `precipitation_timescale`. A ratio (rather than
  a second absolute timescale) keeps the two timescales tied by default and is
  easier to calibrate.
- Add parameters for the Kessler (1969) / IFS (Tiedtke 1993) below-cloud evaporation
  of the 0-moment precipitation flux (CloudMicrophysics `Evaporation0M`):
  `precipitation_evaporation_coefficient` (`k_E`, `0.0` = off; IFS uses 5.44e-4 s^-1),
  `precipitation_evaporation_rh_crit` (`RH_c`, 0.9),
  `precipitation_evaporation_area_fraction` (`a_p`, 0.3),
  `precipitation_evaporation_flux_scale` (`α₂`, 5.09e-3 kg m^-2 s^-1), and
  `precipitation_evaporation_exponent` (`α₃`, 0.5777).

v1.3.1
-------
- Add the parameters of the Raupach (1994) canopy roughness model in
  SurfaceFluxes.jl (`RaupachRoughnessParams`), with the defaults of the paper:
  `raupach_element_drag_coefficient` (`C_R`, 0.3),
  `raupach_substrate_drag_coefficient` (`C_S`, 0.003),
  `raupach_displacement_coefficient` (`c_d1`, 7.5),
  `raupach_frontal_area_ratio` (frontal per plant area index, 0.5),
  `raupach_minimum_frontal_area_index` (`λ_min`, 0.0),
  `raupach_max_ustar_to_canopy_wind_ratio` (`(u★/U_h)_max`, 0.3), and
  `raupach_roughness_sublayer_depth_ratio` (`c_w`, 2.0), which sets the
  roughness-sublayer influence function `Ψ_h = ln c_w - 1 + 1/c_w`.

v1.3.0
-------
- Add `sgs_variance_vertical_scale_factor` (default `1.0`): multiplier
  `c_Δz` on the vertical grid scale `Δz` in the resolved vertical-gradient
  SGS variance term in ClimaAtmos, `variance += c_g (c_Δz Δz)² (∂_z ψ)²`.
- Change the default of `sgs_variance_horizontal_scale_factor` from `3.0`
  to `1.0`, so the horizontal effective coefficient is `c_g · c_Δx² = 1/12`
  — the uniform-box exact value, matching the new vertical factor.

v1.2.1
-------
- Restore the parameters removed or renamed in v1.1.17 and v1.2.0, which broke
  downstream packages. They are deprecated and will be removed in v2.0:
  - `mixing_length_alpha`, `mixing_length_l_0`, `mixing_length_tke_max`,
    `mixing_length_min`
  - `rain_autoconversion_timescale_stratiform`,
    `cloud_liquid_water_specific_humidity_autoconversion_threshold_stratiform`

v1.2.0
-------
- Rename the stratiform Kessler autoconversion parameters to dimensionless
  scale factors on their convective counterparts, both with default `1.0`
  (so the classic velocity-independent Kessler scheme is recovered by default):
  - `rain_autoconversion_timescale_stratiform` (was 1000.0 s) →
    `rain_autoconversion_timescale_stratiform_scale` (1.0, unitless);
    stratiform timescale is `rain_autoconversion_timescale` times this.
  - `cloud_liquid_water_specific_humidity_autoconversion_threshold_stratiform`
    (was 5e-4) →
    `cloud_liquid_water_specific_humidity_autoconversion_threshold_stratiform_scale`
    (1.0, unitless); stratiform threshold is
    `cloud_liquid_water_specific_humidity_autoconversion_threshold` times this.

v1.1.17
-------
- Rework the EDMF empirical `l_TKE` closure parameters:
  - Rename `mixing_length_alpha` → `mixing_length_tke_coeff` (now a
    dimensionless prefactor on the Lopez-Gomez balance timescale).
  - Rename `mixing_length_l_0` → `mixing_length_tke_l_inf`; default
    changed from `100.0` to `200.0` (m).
  - Remove `mixing_length_tke_max` (obsolete; TKE reference scale is now
    adaptive via `(l_inf/τ_ε)²`).
  - Add `mixing_length_tke_tau_max` (600 s), the upper cap on the eddy
    turnover timescale `τ_ε = c_tke·√(c_d/a_pd)`.
  - Change default of `EDMF_interface_entr_efficiency` back to `0.4`

v1.1.16
-------
- Add the ClimaAtmos SGS-variance parameters `sgs_variance_geometric_coeff`
  (1/12), `sgs_variance_horizontal_scale_factor` (3.0),
  `sgs_variance_max_rel_std` (0.5), `sgs_variance_geometric_Ri_factor` (1.0)
  and the SGS-quadrature condensate parameters `sgs_liquid_uniform_fraction`
  (1.0), `sgs_ice_uniform_fraction` (1.0).

v1.1.15
-------
- Add `microphysics_max_latent_heating_rate` (default 2K/60min)
- Add `microphysics_pool_exhaustion_newton_iterations` (default 2)

v1.1.14
-------
- Add EDMF mixing-length closure parameters for the empirical `l_TKE`
  ceiling and its `α_kε` correction: `mixing_length_alpha`,
  `mixing_length_tke_0`, `mixing_length_tke_max`.
- Change default of `mixing_length_l_min` from `10` to `1.0` (m); this
  parameter now controls the floor on the SGS master `l_final` in
  ClimaAtmos.
- Change default of `EDMF_interface_entr_efficiency` from `0.4` to `0.0`
  (interfacial cloud-top entrainment closure disabled by default).

v1.1.13
-------
- Set the stratiform rain formation defaults equal to the convective ones

v.1.1.12
-------
- Update ice number for cloud microphysics vapor - ice
- Add threshold for stratiform rain formation

v.1.1.11
--------
- No news

v1.1.10
-------
- Add P3 related parameters ([#317](https://github.com/CliMA/ClimaParams.jl/pull/317)):
  `P3_ice_nucleation_diameter`,
  `P3_cooper_deposition_max_concentration`,
  `P3_cooper_deposition_temperature_threshold`,
  `P3_cooper_deposition_ice_supersaturation_threshold`,
  `P3_cooper_deposition_prefactor`,
  `P3_cooper_deposition_exponent_coefficient`,
  `P3_mu_smoothing_sharpness`,
  `P3_ice_sticking_efficiency_cold`,
  `P3_ice_sticking_efficiency_warm`,
  `P3_ice_sticking_efficiency_T_cold`,
  `P3_ice_collection_rime_shutoff_start`,
  `P3_ice_collection_rime_shutoff_end`,
  `P3_ice_number_adjustment_timescale`.
  Considered experimental and may be removed or renamed in future minor releases.

v1.1.9
-------
- Reorder `parameters.toml` so each parameter sits with its primary consumer:
  move the Earth reference/thermodynamic parameters (`potential_temperature_reference_pressure`,
  `mean_sea_level_pressure`, `temperature_surface_reference`, `temperature_min_reference`,
  `reference_temperature_exponent`, `reference_relative_humidity`,
  `reference_moisture_cutoff_pressure`) into Thermodynamic Constants, move the
  1-moment rate scalings (`microph_scaling_acnv`, `microph_scaling_accr`,
  `microph_scaling_evap`, `microph_scaling_dep_sub`, `microph_scaling_melt`) into
  the 1-Moment microphysics scheme, move `c_smag` into Diffusion, and promote
  Ocean to its own top-level section. Values are unchanged.

v1.1.8
-------
- Add `ogw_smoothing_scale_fraction` (0.15) for orographic gravity wave topography preprocessing.
- Documentation overhaul: corrected the `create_toml_dict` multi-file
  signature, replaced the parameter-struct examples with runnable ones, and
  fixed docstring type annotations throughout.
- Add a generated [Parameter list](https://CliMA.github.io/ClimaParams.jl/dev/parameters/)
  page covering every parameter in the default file.
- Add a [Calibration metadata](https://CliMA.github.io/ClimaParams.jl/dev/calibration/)
  page documenting the `prior` and `constraint` fields read by
  EnsembleKalmanProcesses.jl.
- Add an [Adding and changing parameters](https://CliMA.github.io/ClimaParams.jl/dev/contributing/)
  page and a `test/toml_format.jl` test enforcing the `parameters.toml`
  conventions.
- Proofread and standardize the `parameters.toml` descriptions: spelling,
  units, symbols, and citations. Values are unchanged.
- Group `parameters.toml` with `##` for top-level sections and `#` for
  subsections, and give the sea salt aerosol parameters their own section.
- Remove the unused `alias` field from `cloud_fraction_steepness_scale`.
- Reorder `parameters.toml` so the universal physical constants and planetary
  parameters come first, group the aerosol parameters (including sea salt
  emission) under their own heading, and add subsections to the microphysics
  and EDMF blocks. The [Parameter List](https://CliMA.github.io/ClimaParams.jl/dev/parameters/)
  page follows the file order. Values are unchanged.
- Upgrade the documentation build to Documenter 1.

v1.1.7
--------
- Change `temperature_surface_reference` from 290 K to 288 K and `temperature_min_reference` from 220 K to 215 K to match the dycore manuscript ([#253](https://github.com/CliMA/ClimaParams.jl/pull/253))

v1.1.6
-------
 - Add `ssa_size_bin_divisions` at MERRA-2 size bins to define bin edges and total number
 - Add refrence factors `ssa_r_ref`, `ssa_u_ref`
 - Add three modes (`ssa_gong_logfit_mode{1,2,3}`) of lognormal Gong approximation parameters in form (F, r, σg)
 - Add bin flux scales for number and mass moments `ssa_gong_logfit_bin_0M_flux`, `ssa_gong_logfit_bin_3M_flux`
 - Add parameterization constants `ssa_gong_wind_exponent`, `ssa_r80_per_dry`, `ssa_residence`
 - Add 1-moment microphysics homogeneous and heterogeneous freezing parameters

v1.1.5
-------
- Add reference-state shape parameters: `reference_temperature_exponent` (7), `reference_relative_humidity` (0.5), `reference_moisture_cutoff_pressure` (25000 Pa).

v1.1.4
-------
- Add parameters for vertical velocity dependent rain formation.
- Add more entrainment parameters.

v1.1.3
-------
- Correct Earth's orbital parameters at the J2000 epoch and document their sources.
  - `orbit_obliquity_at_epoch`: was 23.43278°, the obliquity at ~2050 rather than at J2000. Now 23.43927944° (84381.406″), the IAU 2006 value.
  - `mean_anomaly_at_epoch`, `longitude_perihelion_at_epoch`, and `orbit_eccentricity_at_epoch` now use the JPL (Standish) 1800-2050 Earth-Moon barycenter elements as a single self-consistent set, replacing a mix of sources.
  - `anomalistic_year_length`: was 31558464 s, described as 365.25 * `day` (which is 31557600 s). Now 31558433.5 s, derived from the same JPL rates.
  - `astronomical_unit` and `length_orbit_semi_major`: 149597870000 m -> 149597870700 m, exact by the IAU 2012 definition.

v1.1.2
-------
- Add `EDMF_interface_entr_efficiency` parameter.

v1.1.1
-------
- Add Beres convective non-orographic gravity wave source parameters (`nogw_beres_*`).
- Change default value of `nogw_cmax` to enable the Beres steady source.

v1.1.0
-------
- Add EDMF surface mass-flux closure parameters `EDMF_sfc_mass_flux_ustar_coeff`, `EDMF_convective_zi`, and `EDMF_sfc_mass_flux_cap_fraction`.
- Add cloud-fraction augmented-σ floor parameters `cloud_fraction_eps_rel` and `cloud_fraction_sigma_abs`.
- Rename `alpha_rayleigh_sgs_tracer` → `alpha_rayleigh_tracer`.
- Rename `EDMF_surface_area` → `EDMF_max_surface_area`.
- Change default value of `threshold_smooth_transition_steepness` from 2.0 to 10.0.

v1.0.18
-------
- Normalize units for Barklie Gokhale 1959 parameters for CloudMicrophysics.jl ([#295](https://github.com/CliMA/ClimaParams.jl/pull/295))

v1.0.17
-------
- Add fixed terminal velocity parameters ([#292](https://github.com/CliMA/ClimaParams.jl/pull/292))

v1.0.11
-------
- Add gravity-wave parameters ([#238](https://github.com/CliMA/ClimaParams.jl/pull/238))

v1.0.9
------
- Add ML cloud fraction closure parameter template ([#270](https://github.com/CliMA/ClimaParams.jl/pull/270))

v1.0.8
------
- Add gustiness parameters ([#269](https://github.com/CliMA/ClimaParams.jl/pull/269))

v1.0.7
--------
- Add global mean molar fraction values for atmospheric gases ([#267](https://github.com/CliMA/ClimaParams.jl/pull/267))

v1.0.6
--------
- Add constant horizontal diffusion coefficient ([#266](https://github.com/CliMA/ClimaParams.jl/pull/266))

v1.0.5
--------
- Add Charnock coefficient ([#264](https://github.com/CliMA/ClimaParams.jl/pull/264))

v1.0.4
--------
- Add parameter for setting a fixed CO2 value ([#262](https://github.com/CliMA/ClimaParams.jl/pull/262))
- Add method for `check_override_parameter_usage` to check if a subset of
  parameters in override file was used ([#261](https://github.com/CliMA/ClimaParams.jl/pull/261))

v1.0.1
--------
- Add parameters for cloud top height diagnostic ([#251](https://github.com/CliMA/ClimaParams.jl/pull/251))

v1.0.0
--------
- Breaking: Removed the AbstractTOMLDict type ([#247](https://github.com/CliMA/ClimaParams.jl/pull/247))
- Added direct indexing `td["gravitational_acceleration"] ([#239](https://github.com/CliMA/ClimaParams.jl/pull/239))

v0.12.1
--------

- Log parameter when getindex is called ([#243](https://github.com/CliMA/ClimaParams.jl/pull/243))
- Change epoch_time to a DateTime ([#248](https://github.com/CliMA/ClimaParams.jl/pull/248))


v0.12.0
--------
- Change some parameter names ([#242](https://github.com/CliMA/ClimaParams.jl/pull/242))
- Change epoch_time to string ([#246](https://github.com/CliMA/ClimaParams.jl/pull/246))

v0.11.0
--------
- Update the specific heat of ice

v0.10.35
--------
- Add wet growth timescale parameter for P3 scheme ([#236](https://github.com/CliMA/ClimaParams.jl/pull/236))

v0.10.34
--------
- Add parameters for P3 scheme ([#235](https://github.com/CliMA/ClimaParams.jl/pull/235))
- Remove duplicate parameters for SB2006 ventilation parameterization ([#234](https://github.com/CliMA/ClimaParams.jl/pull/234))

v0.10.31
--------
- Add parameters for detrainment ramp and ustar^3 surface tke flux formulation. ([#231](https://github.com/CliMA/ClimaParams.jl/pull/231))

v0.10.30
--------
- Update the value of Prandtl max number ([#230](https://github.com/CliMA/ClimaParams.jl/pull/230))

v0.10.29
--------
- Add maximum value for Prandtl number ([#229](https://github.com/CliMA/ClimaParams.jl/pull/229))

v0.10.28
--------
- Add minimum value for inverse lambda parameter for 1-moment cloud microphysics ([#228](https://github.com/CliMA/ClimaParams.jl/pull/228))

v0.10.27
--------
- Add one more parameter for data driven number concnetration parameterization ([#227](https://github.com/CliMA/ClimaParams.jl/pull/227))

v0.10.26
--------
- Consolidate GCM-driven SCM relaxation parameters from separate shallow/deep versions into single parameters ([#225](https://github.com/CliMA/ClimaParams.jl/pull/225))

v0.10.25
--------
- Add parameter vectors for data-driven mixing length and perturbation pressure closures ([#220](https://github.com/CliMA/ClimaParams.jl/pull/220))
- Adds 8 timescale parameters for relaxing forced single column model profiles ([#210](https://github.com/CliMA/ClimaParams.jl/pull/210))

v0.10.24
--------
- Add parameters for data driven number concnetration parameterization ([#224](https://github.com/CliMA/ClimaParams.jl/pull/224))

v0.10.23
--------
- Add parameters for scaling factors for tracer hyperdiffusion and vertical diffusion. ([#223](https://github.com/CliMA/ClimaParams.jl/pull/223))

v0.10.22
--------
- Rename Middle Eastern Dust and add Asian Dust ABDINM. ([#221](https://github.com/CliMA/ClimaParams.jl/pull/221))

v0.10.21
--------
- Add parameter for constant slope parameterization in CloudMicrophysics.jl P3 scheme. ([#218](https://github.com/CliMA/ClimaParams.jl/pull/218))

v0.10.20
--------
- Add parameters for ABDINM and ABIFM for Asian, Saharan, Middle Eastern, and generic Dust ([#216](https://github.com/CliMA/ClimaParams.jl/pull/216))

v0.10.19
--------
- Add parameters for cloud effective radius diagnostics ([#215](https://github.com/CliMA/ClimaParams.jl/pull/215))

v0.10.18
--------
- Add parameters for ABDINM and ABIFM for Illite and Arizona Test Dust ([#214](https://github.com/CliMA/ClimaParams.jl/pull/214))

v0.10.17
--------
- Add parameters for DecayWithHeightDiffusion scheme ([#212](https://github.com/CliMA/ClimaParams.jl/pull/213))

v0.10.16
--------
- Add apparent snow and cloud ice density based on doi:10.1029/2020JD034157 ([#212](https://github.com/CliMA/ClimaParams.jl/pull/212))

v0.10.15
--------
- Add snow aspect ratio coefficients for Chen et al 2022 terminal velocity parameterization ([#211](https://github.com/CliMA/ClimaParams.jl/pull/211))

v0.10.14
------
- Remove all dependencies ([#208](https://github.com/CliMA/ClimaParams.jl/pull/208))

v0.10.13
------
- Remove mol co2 to kg C factor AutotrophicResp, add kg C to mol CO2 factor Heterotrophic Resp ([#205](https://github.com/CliMA/ClimaParams.jl/pull/205))

v0.10.12
------
- Add diagnostic covariance coeff, change turbulent entrainment parameter vec default  ([#204](https://github.com/CliMA/ClimaParams.jl/pull/204))

v0.10.11
------
- Add data-driven entrainment parameter vector ([#202](https://github.com/CliMA/ClimaParams.jl/pull/202))
- Add data-driven turbulent entrainment parameter vector ([#203](https://github.com/CliMA/ClimaParams.jl/pull/203))

v0.10.10
------
- Add parameters for surface wind gustiness ([#201](https://github.com/CliMA/ClimaParams.jl/pull/201))
- Update default values for edmf parameters ([#200](https://github.com/CliMA/ClimaParams.jl/pull/200))

v0.10.9
------
- Add parameters for RCEMIP surface temperature distribution ([#199](https://github.com/CliMA/ClimaParams.jl/pull/199))

v0.10.8
------
- Add parameters for minimum and maximum temperature for the radiation lookup table ([#198](https://github.com/CliMA/ClimaParams.jl/pull/198))
- Add example of Oceananigans single column model using ClimaParams ([#151](https://github.com/CliMA/ClimaParams.jl/pull/151))

v0.10.7
------
- Add CloudMicrophysics P3 parameters for sink terms ([#192](https://github.com/CliMA/ClimaParams.jl/pull/192))

v0.10.6
------
- Add 2-moment parameters for CloudMicrophysics ([#191](https://github.com/CliMA/ClimaParams.jl/pull/191))

v0.10.5
------
- Add linear fit parameters for homogeneous ice nucleation ([#366](https://github.com/CliMA/CloudMicrophysics.jl/pull/366))

v0.10.4
------
- Add albedo parameters ([#188](https://github.com/CliMA/ClimaParams.jl/pull/188))

v0.10.3
------
- Add Chen Terminal Velocity Table B5 coefficients ([#186](https://github.com/CliMA/ClimaParams.jl/pull/186))
- Add a detrainment parameter ([#187](https://github.com/CliMA/ClimaParams.jl/pull/187))

v0.10.2
-------
- Add parameters for Snow, MedlynConductance, and BeerLambert ([#164](https://github.com/CliMA/ClimaParams.jl/pull/164))
- Add SoilCO2Model Land parameters ([#179](https://github.com/CliMA/ClimaParams.jl/pull/179))

v0.10.1
-------
- Added Bucket model parameters ([#183](https://github.com/CliMA/ClimaParams.jl/pull/183))
- Added Energy Hydrology parameters ([#180](https://github.com/CliMA/ClimaParams.jl/pull/180))

v0.10.0
-------
- Renamed to ClimaParams ([#184](https://github.com/CliMA/ClimaParams.jl/pull/184))

v0.9.0
-------
- Started changelog
- Allow NamedTuples to be used as name maps ([#158](https://github.com/CliMA/ClimaParams.jl/pull/158))
- Update default value for `alpha_rayleigh_uh` ([#160](https://github.com/CliMA/ClimaParams.jl/pull/160))
- Add parameters for water based deposition nucleation for kaolinite, feldspar, and ferrihydrate ([#161](https://github.com/CliMA/ClimaParams.jl/pull/161))
- Fix typos in deposition nucleation parameters ([#162](https://github.com/CliMA/ClimaParams.jl/pull/162))
- Add parameters for the P3 scheme ([#163](https://github.com/CliMA/ClimaParams.jl/pull/163))
- Add autotrophic respiration parameters ([#165](https://github.com/CliMA/ClimaParams.jl/pull/165))
- Remove default type for TOML parsing ([#166](https://github.com/CliMA/ClimaParams.jl/pull/166))
- Replace and add additional ARG2000 parameters ([#130](https://github.com/CliMA/ClimaParams.jl/pull/130))
- Add `T_init_min` for thermodynamics saturation adjustment, changes T_min to 1 Kelvin 🧊 ([#171](https://github.com/CliMA/ClimaParams.jl/pull/171))
- Fix typos and group some parameters together ([#168](https://github.com/CliMA/ClimaParams.jl/pull/168))
- Add Frostenberg et al (2023) parameters ([#174](https://github.com/CliMA/ClimaParams.jl/pull/174))
