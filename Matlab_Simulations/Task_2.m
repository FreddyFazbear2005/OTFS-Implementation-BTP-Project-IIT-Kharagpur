clc;
clear;
close all;

number_of_data_points = 12;
filter_length = 4;
cp_length = filter_length;

%Generating random input data
x = randn(1,number_of_data_points) + 1*j*randn(1,number_of_data_points);
%Taking IFFT
x_ifft = ifft(x);

%Taking Cyclic Prefix
x_cp = [x_ifft(end-cp_length+1:end),x_ifft];

%Generating random filter coefficients
h = randn(1,filter_length);

%passing it through a filter
y_cp = conv(x_cp,h);

%removing cyclic prefix
y = y_cp(cp_length+1:cp_length+number_of_data_points);

%recovering original data
y = fft(y);

h_fft = fft(h,number_of_data_points);

final_answer = y./h_fft;

disp(x);
disp(final_answer);