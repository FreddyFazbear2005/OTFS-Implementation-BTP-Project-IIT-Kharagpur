clear;
clc;
close all;

%% ============================================================
%  PARAMETERS
% =============================================================

N = 1024;

INPUT_WIDTH = 8;
INPUT_FRAC  = 7;

TWIDDLE_WIDTH = 8;
TWIDDLE_FRAC  = 7;

NUM_STAGES = log2(N);

%% ============================================================
%  GENERATE INPUT
% =============================================================

rng(1);     % Reproducible result

% Q1.7 range: approximately [-1, 1)
x_real = -1 + 2*rand(N,1);
x_imag = -1 + 2*rand(N,1);

x = x_real + 1j*x_imag;

% Quantize input to Q1.7
INPUT_SCALE = 2^INPUT_FRAC;

x_real_q = round(x_real * INPUT_SCALE) / INPUT_SCALE;
x_imag_q = round(x_imag * INPUT_SCALE) / INPUT_SCALE;

x_q = x_real_q + 1j*x_imag_q;

%% ============================================================
% FLOATING-POINT REFERENCE
% =============================================================

X_ref = fft(x_q);

%% ============================================================
% QUANTIZED TWIDDLE TABLE
% =============================================================

% We use N/2 unique twiddle factors
k = (0:N/2-1).';

W = exp(-1j * 2*pi*k/N);

TWIDDLE_SCALE = 2^TWIDDLE_FRAC;

W_real_q = round(real(W) * TWIDDLE_SCALE) / TWIDDLE_SCALE;
W_imag_q = round(imag(W) * TWIDDLE_SCALE) / TWIDDLE_SCALE;

W_q = W_real_q + 1j*W_imag_q;

%% ============================================================
% DIF RADIX-2 FFT
%
% Butterfly:
%
%       A -----------+
%                    |
%                    +---- A + B
%                    |
%       B -----------+
%
%       A -----------+
%                    |
%                    +---- (A - B) * W
%                    |
%       B -----------+
%
% No truncation is performed.
% Data width therefore grows by 1 bit per stage.
% =============================================================

X = x_q;

for stage = 1:NUM_STAGES

    % Size of butterfly group
    group_size = N / 2^(stage-1);

    half_group = group_size / 2;

    fprintf("Processing stage %d / %d\n", stage, NUM_STAGES);

    for start = 1:group_size:N

        for j = 0:half_group-1

            index_a = start + j;
            index_b = start + j + half_group;

            A = X(index_a);
            B = X(index_b);

            %% Butterfly addition/subtraction

            SUM  = A + B;
            DIFF = A - B;

            %% Twiddle index

            twiddle_step = N / group_size;

            twiddle_index = j * twiddle_step;

            W = W_q(twiddle_index + 1);

            %% DIF:
            % Difference goes through the twiddle multiplier

            DIFF = DIFF * W;

            %% Store

            X(index_a) = SUM;
            X(index_b) = DIFF;

        end

    end

end

%% ============================================================
% DIF OUTPUT REORDERING
%
% DIF produces bit-reversed output.
% =============================================================

X_fixed = zeros(N,1);

for k = 0:N-1

    reversed_index = bit_reverse(k, NUM_STAGES);

    X_fixed(reversed_index + 1) = X(k + 1);

end

%% ============================================================
% ERROR
% =============================================================

error = X_fixed - X_ref;

%% RMSE

RMSE = sqrt(mean(abs(error).^2));

%% Maximum absolute error

MAX_ERROR = max(abs(error));

%% Reference signal power

SIGNAL_POWER = mean(abs(X_ref).^2);

%% Error power

ERROR_POWER = mean(abs(error).^2);

%% SNR

SNR_dB = 10 * log10(SIGNAL_POWER / ERROR_POWER);

%% Normalized RMSE

NRMSE = RMSE / sqrt(SIGNAL_POWER);

%% ============================================================
% RESULTS
% =============================================================

fprintf('\n');
fprintf('================================================\n');
fprintf('        FIXED-POINT FFT ACCURACY TEST\n');
fprintf('================================================\n');

fprintf('FFT size             : %d\n', N);
fprintf('Input width          : %d bits\n', INPUT_WIDTH);
fprintf('Input fractional     : %d bits\n', INPUT_FRAC);
fprintf('Twiddle width        : %d bits\n', TWIDDLE_WIDTH);
fprintf('Twiddle fractional   : %d bits\n', TWIDDLE_FRAC);
fprintf('Number of stages     : %d\n', NUM_STAGES);

fprintf('\n');

fprintf('RMSE                 : %.6e\n', RMSE);
fprintf('Maximum error        : %.6e\n', MAX_ERROR);
fprintf('Normalized RMSE      : %.6e\n', NRMSE);
fprintf('FFT SNR              : %.2f dB\n', SNR_dB);

fprintf('================================================\n');


%% ============================================================
% BIT REVERSE FUNCTION
% =============================================================

function r = bit_reverse(x, num_bits)

    r = 0;

    for i = 1:num_bits

        bit = bitget(x, i);

        r = bitset(r, num_bits-i+1, bit);

    end

end