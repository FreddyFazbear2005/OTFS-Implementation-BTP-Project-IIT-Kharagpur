clc, clear, close all;
seed = 42;
rng(seed);
initial_path_delays = [1,1.1,1.04,1.6]*1e-6;
%%ADC_sampling_rates = [1e6,200e3,2e6];
ADC_sampling_rates = [1e6,200e3,2e6];
number_of_paths = numel(initial_path_delays);
frequency_of_carrier = 2e9;
%gains = randn(1,number_of_paths,like=1i);
gains = [1,1,1,1]; %assume these are constant with respect to time;
number_of_taps_per_sampling_frequency = 10;
number_of_time_instance = 200000;
time_indices = 0:(number_of_time_instance-1);
velocity_of_carrier_kmh = 500;
velocity_of_carrier = velocity_of_carrier_kmh*(5/18);
angle_of_incidence = rand(1,number_of_paths)*2*pi;
speed_of_light = 3e8;


%%
delay_matrix = zeros(number_of_paths,number_of_time_instance,numel(ADC_sampling_rates));
for i = 1:number_of_paths
    for t = 1:number_of_time_instance
        for k = 1:numel(ADC_sampling_rates)
            delay_matrix(i,t,k) = initial_path_delays(i) + ((velocity_of_carrier*cos(angle_of_incidence(i)))/speed_of_light)*((t-1)/ADC_sampling_rates(k));
        end
    end
end

%%
function tap = compute_channel_tap(sampling_rate_index,delay,time_index,delay_matrix,gains,frequency_of_carrier,ADC_sampling_rates)
    tap = 0;
    for i = 1:size(delay_matrix,1)
        path_delay = delay_matrix(i,time_index,sampling_rate_index);
        gain = gains(i)*exp(-2j*pi*path_delay*frequency_of_carrier);
        tap = tap + gain*sinc(delay-path_delay*ADC_sampling_rates(sampling_rate_index));
    end
end
%%
channel_coefficients = complex(zeros(numel(ADC_sampling_rates),number_of_taps_per_sampling_frequency,number_of_time_instance));
for i = 1:numel(ADC_sampling_rates)
    for delay = 1:number_of_taps_per_sampling_frequency
        for t = 1:number_of_time_instance
            tap = compute_channel_tap(i,delay-1,t,delay_matrix,gains,frequency_of_carrier,ADC_sampling_rates);
            channel_coefficients(i,delay,t) = tap;   
        end

    end
end

%%
%plotting autocorrelation, and finding the time interval between 2 peaks
figure_index = 1;
for sample_rate_index = 1:numel(ADC_sampling_rates)
    for l = 1:5
        coefficients = squeeze(channel_coefficients(sample_rate_index,l,:));
        auto_corr = xcorr(coefficients,"normalized");
        figure(figure_index);
        stem(abs(auto_corr));
        title(sprintf("Auto correlation for sampling frequency = %.2f MHz, l = %d",ADC_sampling_rates(sample_rate_index)/(1e6),l-1));
        xlim([1.9e5,2.1e5]);
        figure_index = figure_index + 1;
    end
end
%% Find how the taps vary with time.  
figure_index = 1;
window = 5e4;
for sample_rate_index = 1:numel(ADC_sampling_rates)
    for l = 1:5
        coefficients = squeeze(channel_coefficients(sample_rate_index,l,:));
        figure(figure_index);
        subplot(2,1,1);
        stem(abs(coefficients(1:window)));
        title(sprintf("Magnitude of coefficient, where the sampling frequency = %.2f MHz, l = %d",ADC_sampling_rates(sample_rate_index)/(1e6),l-1));
        subplot(2,1,2);
        stem(angle(coefficients(1:window)));
        title(sprintf("Phase of coefficient, where the sampling frequency = %.2f MHz, l = %d",ADC_sampling_rates(sample_rate_index)/(1e6),l-1));
        figure_index = figure_index + 1;
    end
end

%%
%doppler spread calculation
[num_paths, num_samples, num_fs] = size(delay_matrix);

Ds = zeros(1,num_fs);

for k = 1:num_fs

    r = delay_matrix(:,:,k);

    % derivative wrt sample index
    dr = diff(r,1,2)* (ADC_sampling_rates(k));

    Ds(k) = frequency_of_carrier * (max(dr, [], 'all') - min(dr, [], 'all'));

end

disp(Ds);
