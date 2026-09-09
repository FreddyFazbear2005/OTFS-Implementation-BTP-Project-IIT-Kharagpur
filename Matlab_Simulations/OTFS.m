clc;
clear;
close all;

number_of_delay_bins = 4;
number_of_doppler_bins = 3;

filter_length = 4;
cyclic_prefix_length = filter_length-1;

data_delay_doppler_domain = randn(number_of_delay_bins,number_of_doppler_bins) + 1j*randn(number_of_delay_bins,number_of_doppler_bins);

data_frequency_time_domain = fft(ifft(data_delay_doppler_domain,[],1),[],2);


OFDM_symbols_without_cp = ifft(data_frequency_time_domain,[],1);

OFDM_symbols_with_cp = zeros(number_of_delay_bins + cyclic_prefix_length,number_of_doppler_bins);

for n = 1:number_of_doppler_bins
    OFDM_symbols_with_cp(:,n) = [OFDM_symbols_without_cp(end-cyclic_prefix_length+1:end,n); OFDM_symbols_without_cp(:,n)];
end

OFDM_symbols_serialized = OFDM_symbols_with_cp(:);

filter_coefficients = randn(1,filter_length) + 1j*randn(1,filter_length);

recieved_OFDM_symbols_serialized = conv(OFDM_symbols_serialized,filter_coefficients);

recieved_OFDM_symbols_with_cp = reshape( ...
    recieved_OFDM_symbols_serialized( ...
        1:(number_of_delay_bins + cyclic_prefix_length) * number_of_doppler_bins), ...
    number_of_delay_bins + cyclic_prefix_length, ...
    number_of_doppler_bins);
recieved_OFDM_symbols_without_cp = zeros(number_of_delay_bins,number_of_doppler_bins);


for n = 1:number_of_doppler_bins
    recieved_OFDM_symbols_without_cp(:,n) = recieved_OFDM_symbols_with_cp(cyclic_prefix_length+1:end,n);
end

recieved_data_frequency_time_domain = fft(recieved_OFDM_symbols_without_cp,[],1);

filter_coefficients_fft = fft(filter_coefficients,number_of_delay_bins);

for n = 1:number_of_doppler_bins
    recieved_data_frequency_time_domain(:,n) = ...
        recieved_data_frequency_time_domain(:,n)./filter_coefficients_fft.';
end

recieved_data_delay_doppler_domain = fft(ifft(recieved_data_frequency_time_domain,[],2),[],1);

disp("Transmitted Data");
disp(data_delay_doppler_domain);

disp("%%%%%%%%%%%%%%%%%%%%%%");

disp("Recieved Data");
disp(recieved_data_delay_doppler_domain);