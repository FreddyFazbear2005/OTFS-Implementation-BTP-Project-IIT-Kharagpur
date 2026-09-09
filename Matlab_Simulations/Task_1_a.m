clc, clear, close all;
seed = 42;
rng(seed);
path_delays = [1,1.1,1.04,1.6]*1e-6;
ADC_sampling_rates = [1e6,200e3,2e6];
number_of_paths = numel(path_delays);
%gains = randn(1,number_of_paths,like=1i);
gains = [1,1,1,1];
number_of_taps_per_sampling_frequency = 10; %Change it dynamically, from the peak 5 to 10 percent
frequency_of_carrier = 2e9;

%There is no doppler shift as the delays are constant
%%
function tap = compute_channel_tap(sampling_rate,delay,path_delays,gains,frequency_of_carrier)
    tap = 0;
    for i = 1:numel(path_delays) 
        gain = gains(i)*exp(-2j*pi*path_delays(i)*frequency_of_carrier);
        tap = tap + gain*sinc(delay-path_delays(i)*sampling_rate);
    end
end

%%
%disp(coherence_bandwidth);

channel_coefficients = complex(numel(ADC_sampling_rates),number_of_taps_per_sampling_frequency);
for i = 1:numel(ADC_sampling_rates)
    fprintf("For sampling rate %d\n",ADC_sampling_rates(i));
    for delay = 0:9
        tap = compute_channel_tap(ADC_sampling_rates(i),delay,path_delays,gains,frequency_of_carrier);
        channel_coefficients(i,delay+1) = tap;     
        fprintf("For l = %d the coefficient is %s and has a magnitude of %.4f\n",delay,num2str(tap,'%.4f'),abs(tap));
    end
    
end

%%
for i = 1:numel(ADC_sampling_rates)
    figure(i);
    stem(0:9,abs(channel_coefficients(i,:)));
    title(sprintf("Magnitude of channel Coefficients with sampling frequency %.2f MHz",ADC_sampling_rates(i)/1e6));
end
%%
