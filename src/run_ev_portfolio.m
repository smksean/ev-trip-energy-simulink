% Physics-based EV trip energy, reproducible from the archived CSV.
% Run in MATLAB Online. Parameters are provisional, not fitted to
% telemetry.
evroot = fileparts(fileparts(mfilename('fullpath')));
resultDir = fullfile(evroot, 'results');
if ~isfolder(resultDir), mkdir(resultDir); end
raw = readtable(fullfile(evroot,'data','raw','jac_iev40_telemetry.csv'));
src = fullfile(evroot,'models','EV_Battery_Energy_Section03.slx');
modelPath = fullfile(evroot,'models','EV_Physics_Based_Trip_Energy.slx');
load_system(src);
if ~isfile(modelPath), save_system('EV_Battery_Energy_Section03',modelPath); end
model = 'EV_Physics_Based_Trip_Energy';
load_system(modelPath);
set_param(model,'Description',['Recorded speed and acceleration -> longitudinal force -> wheel power -> ' ...
    'traction/regen conversion + auxiliaries -> battery power -> integrated trip energy. ' ...
    'Flat road, m=1500 kg, Crr=0.01, CdA=0.7 m^2, rho=1.225 kg/m^3, ' ...
    'eta_drive=0.9, eta_regen=0.6, P_aux=500 W are provisional.']);
save_system(model);
rows = []; details = struct([]);
for driver = 1:9
    z = raw(raw.COND==driver,:);
    valid = z.Y>0 & z.M>=1 & z.M<=12 & z.D>=1 & z.D<=31 & ...
        isfinite(z.SPD) & z.SPD>=0 & isfinite(z.VOL) & isfinite(z.CUR);
    z = z(valid,:);
    if height(z)<100, continue; end
    stamp = datetime(2000+z.Y,z.M,z.D,z.H,z.MIN,z.SEC);
    [stamp,order] = sort(stamp); z = z(order,:);
    [stamp,keep] = unique(stamp,'stable'); z = z(keep,:);
    gaps = seconds(diff(stamp));
    breaks = [1; find(gaps>10)+1; numel(stamp)+1];
    [n,k] = max(diff(breaks));
    if n<100, continue; end
    idx = breaks(k):breaks(k+1)-1;
    z = z(idx,:); stamp = stamp(idx);
    t = seconds(stamp-stamp(1));
    v = movmedian(z.SPD/3.6,5);
    a = gradient(v,t);
    si = Simulink.SimulationInput(model);
    si = si.setVariable('speed_input',timeseries(v,t));
    si = si.setVariable('accel_input',timeseries(a,t));
    si = si.setModelParameter('StopTime',num2str(t(end)));
    out = sim(si);
    pt = out.battery_power.time; pv = out.battery_power.signals.values;
    pm = interp1(pt,pv,t,'linear');
    e = out.energy_kWh.signals.values(end);
    eCheck = trapz(pt,pv)/3.6e6;
    if abs(e-eCheck)>max(0.005,0.02*abs(e)), warning('Energy integration discrepancy for driver %d',driver); end
    vi = z.VOL.*z.CUR; eVI = trapz(t,vi)/3.6e6;
    vMedian = median(z.VOL);
    comparisonEligible = vMedian>=200 & vMedian<=500;
    if comparisonEligible, rmse = sqrt(mean((pm-vi).^2))/1000; else, rmse = NaN; end
    dist = trapz(t,v)/1000;
    rows = [rows; driver,n,t(end),dist,e,e/max(dist,eps)*100,eVI,vMedian,rmse,comparisonEligible];
    details(driver).time_s = t; details(driver).speed_mps = v;
    details(driver).model_power_W = pm; details(driver).VI_power_W = vi;
    details(driver).alt_m = z.ALT; details(driver).accel_mps2 = a;
end
summary = array2table(rows,'VariableNames',{'driver','samples','duration_s','distance_km', ...
    'model_kWh','model_kWh_per_100km','VI_kWh_diagnostic','median_voltage', ...
    'VI_RMSE_kW_diagnostic','VI_comparison_eligible'});
writetable(summary,fullfile(resultDir,'trip_results.csv'));
save(fullfile(resultDir,'trip_results.mat'),'summary','details');
disp(summary);
figure('Color','w'); bar(summary.driver,summary.model_kWh_per_100km);
xlabel('Driver'); ylabel('Estimated energy (kWh/100 km)');
exportgraphics(gcf,fullfile(resultDir,'energy_by_driver.png'),'Resolution',300);