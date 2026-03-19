%% Rainfall Forecasting Project using Random Walk Model
clear; close all; clc;

%% STEP 1: Load daily rainfall data
data = readtable('rainfalldata.csv'); % your file
dailyDates = datetime(data.Date,'InputFormat','yyyy-MM-dd');
daily = data.Rainfall;

fprintf('Loaded daily series: rows=%d, start=%s, end=%s\n', ...
    numel(daily), datestr(min(dailyDates)), datestr(max(dailyDates)));
fprintf('NaN count = %d\n', sum(isnan(daily)));

%% STEP 2: Compute climatology (mean by day-of-year, ignoring leap days)
isLeap = (month(dailyDates)==2 & day(dailyDates)==29);
doy = day(dailyDates(~isLeap),'dayofyear');
vals = daily(~isLeap);
doy(doy > 365) = 365; % avoid indexing errors

climMean = accumarray(doy, vals, [365 1], @mean, NaN);

%% STEP 3: Generate synthetic daily rainfall for 2025
syntheticDates2025 = (datetime(2025,1,1):datetime(2025,12,31))';
doy2025 = day(syntheticDates2025,'dayofyear');
syntheticRain2025 = climMean(doy2025);

% Add random variability & zeros
for m = 1:12
    mask = (month(syntheticDates2025)==m);
    base = syntheticRain2025(mask);
    randFactor = 0.5 + 1.5*rand(size(base));
    base = base .* randFactor;
    noise = randn(size(base)) .* (0.3*base);
    base = max(base+noise,0);
    if ismember(m,[1 2 12])       % dry
        zprob=0.9;
    elseif ismember(m,[6 7 8 9])  % monsoon
        zprob=0.1;
    else                          % transition
        zprob=0.5;
    end
    base(rand(size(base))<zprob)=0;
    syntheticRain2025(mask)=base;
end

%% STEP 4: Clean synthetic 2025 (7-day MA + exponential smoothing)
smooth7 = movmean(syntheticRain2025,7);
alpha=0.3; 
expSmooth = filter(alpha, [1 -(1-alpha)], syntheticRain2025, syntheticRain2025(1)*(1-alpha));

%% STEP 5: Seasonal Random Walk Forecasting for 2026
syntheticDates2026 = (datetime(2026,1,1):datetime(2026,12,31))';
doy2026 = day(syntheticDates2026,'dayofyear');

% Base seasonal pattern (same as 2025)
baseSeasonal2026 = climMean(doy2026);

% Add variability with random walk around seasonal mean
syntheticRain2026 = zeros(size(baseSeasonal2026));
syntheticRain2026(1) = baseSeasonal2026(1);

for t = 2:numel(baseSeasonal2026)
    epsilon = randn * 0.5; % random fluctuation
    syntheticRain2026(t) = max(baseSeasonal2026(t) + epsilon, 0);
    
    % introduce zeros with probability depending on season
    m = month(syntheticDates2026(t));
    if ismember(m,[1 2 12])       % dry months
        zprob=0.9;
    elseif ismember(m,[6 7 8 9])  % monsoon
        zprob=0.1;
    else                          % transition
        zprob=0.5;
    end
    if rand < zprob
        syntheticRain2026(t)=0;
    end
end

%% STEP 6: Plot results
figure('Position',[100 100 1000 700]);

subplot(3,1,1);
plot(syntheticDates2025,syntheticRain2025,'b');
title('Synthetic Rainfall Data for Hyderabad in 2025');
ylabel('Rainfall (mm)'); ylim([0 12]); grid on;

subplot(3,1,2);
plot(syntheticDates2025,syntheticRain2025,'g'); hold on;
plot(syntheticDates2025,smooth7,'k','LineWidth',1.2);
plot(syntheticDates2025,expSmooth,'m','LineWidth',1.2);
title('Cleaned Rainfall Data for Hyderabad in 2025');
legend('Synthetic Daily','7-day MA','Exponential Smooth'); ylim([0 12]); grid on;

subplot(3,1,3);
plot(syntheticDates2026,syntheticRain2026,'r');
title('Forecasted Daily Rainfall for Hyderabad in 2026 (Random Walk)');
ylabel('Rainfall (mm)'); xlabel('Date'); ylim([0 12]); grid on;

%% STEP 7: Statistics
stats2025=[max(syntheticRain2025) min(syntheticRain2025) sum(syntheticRain2025) mean(syntheticRain2025) std(syntheticRain2025)];
stats2026=[max(syntheticRain2026) min(syntheticRain2026) sum(syntheticRain2026) mean(syntheticRain2026) std(syntheticRain2026)];

T=table(["Maximum Rainfall";"Minimum Rainfall";"Total Rainfall";"Average Rainfall";"Standard Deviation"],...
    stats2025',stats2026','VariableNames',{'Statistic','Year2025_mm','Year2026_mm'});
disp('--- Rainfall Statistics ---'); disp(T);