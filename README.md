# EV trip energy estimation with MATLAB and Simulink

This project estimates battery energy for recorded speed segments from nine JAC iEV40 drives in Brazil. A flat-road longitudinal force model accounts for inertia, rolling resistance and aerodynamic drag. Wheel power passes through fixed traction and regeneration efficiencies, and a 500 W auxiliary load is added before integration.

The saved outputs span 11.16–15.72 kWh/100 km for eight segments of 67.9–75.7 km. Driver 9 has a short 19.2 km segment and gives 17.00 kWh/100 km. Vehicle mass, drag area and efficiencies are provisional. The voltage/current channels have unresolved scaling and sign conventions, so these numbers are model estimates, not validated consumption predictions.

## Run in MATLAB with Simulink

1. Download [`dataset.csv`](https://github.com/mreis76/electric-vehicle-telemetry-dataset/blob/main/dataset.csv) from the source repository, following its GPL-3.0 terms. Rename it to `data/raw/jac_iev40_telemetry.csv`. The archived input used for the saved results is byte-for-byte identical to the upstream file with Git blob SHA `b10fee18b1a156fae70799e83a7f307ee400b641`. This repository does not redistribute the telemetry.
2. Open this repository folder in MATLAB Online or desktop MATLAB. Run `src/run_ev_portfolio.m` with Simulink available. The script derives its paths from its own location, uses the model in `models/`, and saves `trip_results.csv`, `trip_results.mat` and a bar chart to `results/`.

The script selects each driver's longest time-contiguous run by sample count, with no timestamp gap over 10 seconds and at least 100 samples. Speed is smoothed by a five-sample moving median and differentiated for acceleration. It uses the recorded speed after the trip, so it does not forecast an unseen journey before departure. The saved results were not regenerated while arranging this repository.

## Files

| Path | Purpose |
| --- | --- |
| `src/run_ev_portfolio.m` | Input screening, Simulink runs and summary output |
| `models/EV_Physics_Based_Trip_Energy.slx` | Main model |
| `models/EV_*_Section*.slx` | Earlier construction stages and exploratory grade test |
| `results/trip_results.csv` | Saved segment and energy estimates |
| `results/trip_profile_insights.csv` | Saved profile diagnostics; its generation code is not in this archive |
| `figures/simulink_model.jpg` | Screenshot of the main model |

The grade test is exploratory; the published table uses the flat-road model. Simulink-generated `slprj/` and `.slxc` cache files are excluded. The code path and chart label were corrected for repository use; the force model and parameter values were left as in the saved project.

## Source and limitations

The recorded telemetry comes from dos-Reis et al., [dataset repository](https://github.com/mreis76/electric-vehicle-telemetry-dataset), and the accompanying [article](https://doi.org/10.5753/jisa.2024.3805). Drivers 6 and 9 have interrupted recordings according to the source. This work has not calibrated the vehicle parameters or validated battery energy against electrical telemetry. The companion technical report is being prepared for Zenodo; add its DOI here once deposited.

No reuse licence has yet been granted for this project's MATLAB and Simulink files. The upstream telemetry has its own GPL-3.0 terms and is not included here.
