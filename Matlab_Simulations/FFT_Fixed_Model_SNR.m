clear;
clc;
close all;

%% ============================================================
% PARAMETERS
% ============================================================

N = 1024;

INPUT_WIDTH  = 8;
FRAC_BITS    = 7;

TWIDDLE_WIDTH = 8;
TWIDDLE_FRAC  = 7;

NUM_STAGES = log2(N);

%% ============================================================
% GENERATE INPUT
% ============================================================

rng(1);

% Generate values in Q1.7 range
x_real = -1 + 2*rand(N,1);
x_imag = -1 + 2*rand(N,1);

% Convert to signed integer representation
x_real_int = round(x_real * 2^FRAC_BITS);
x_imag_int = round(x_imag * 2^FRAC_BITS);

% Saturate to signed 8-bit range
x_real_int = saturate_signed(x_real_int, INPUT_WIDTH);
x_imag_int = saturate_signed(x_imag_int, INPUT_WIDTH);

% Floating-point representation of the quantized input
x_q = x_real_int / 2^FRAC_BITS + ...
      1j * x_imag_int / 2^FRAC_BITS;

%% ============================================================
% FLOATING-POINT REFERENCE
% ============================================================

X_ref = fft(x_q);

%% ============================================================
% QUANTIZED TWIDDLE TABLE
% ============================================================

k = (0:N/2-1).';

W = exp(-1j * 2*pi*k/N);

% Convert twiddles to signed integer representation
W_real_int = round(real(W) * 2^TWIDDLE_FRAC);
W_imag_int = round(imag(W) * 2^TWIDDLE_FRAC);

% Saturate to signed 8-bit range
W_real_int = saturate_signed(W_real_int, TWIDDLE_WIDTH);
W_imag_int = saturate_signed(W_imag_int, TWIDDLE_WIDTH);

%% ============================================================
% FIXED-POINT DIF FFT
%
% DATA WIDTH:
%
% Stage 1: 8  -> 9
% Stage 2: 9  -> 10
% Stage 3: 10 -> 11
% ...
%
% TWIDDLE WIDTH = 8 throughout
%
% Multiplication:
%
% DATA_WIDTH + 8 bits
%
% Then:
%
%   round
%      ↓
% discard 7 LSBs
%      ↓
% DATA_WIDTH + 1 bits
%
% =============================================================

% X contains INTEGER fixed-point values
X_real = x_real_int;
X_imag = x_imag_int;

DATA_WIDTH = INPUT_WIDTH;

for stage = 1:NUM_STAGES

    fprintf("Processing stage %d / %d\n", ...
        stage, NUM_STAGES);

    group_size = N / 2^(stage-1);
    half_group = group_size / 2;

    % Output width of this stage
    OUTPUT_WIDTH = DATA_WIDTH + 1;

    for start = 1:group_size:N

        for j = 0:half_group-1

            index_a = start + j;
            index_b = start + j + half_group;

            %% ------------------------------------------------
            % Read inputs
            % -------------------------------------------------

            Ar = X_real(index_a);
            Ai = X_imag(index_a);

            Br = X_real(index_b);
            Bi = X_imag(index_b);

            %% ------------------------------------------------
            % Butterfly
            % -------------------------------------------------

            SUM_R  = Ar + Br;
            SUM_I  = Ai + Bi;

            DIFF_R = Ar - Br;
            DIFF_I = Ai - Bi;

            %% ------------------------------------------------
            % Twiddle index
            % -------------------------------------------------

            twiddle_step = N / group_size;
            twiddle_index = j * twiddle_step;

            Wr = W_real_int(twiddle_index + 1);
            Wi = W_imag_int(twiddle_index + 1);

            %% ------------------------------------------------
            % Complex multiplication
            %
            % (DIFF_R + j DIFF_I)
            % *
            % (Wr + j Wi)
            %
            % Raw products:
            %
            % DATA_WIDTH + 8 bits
            % -------------------------------------------------

            P1 = DIFF_R * Wr;
            P2 = DIFF_I * Wi;

            P3 = DIFF_R * Wi;
            P4 = DIFF_I * Wr;

            PRODUCT_R = P1 - P2;
            PRODUCT_I = P3 + P4;

            %% ------------------------------------------------
            % Round and discard 7 LSBs
            %
            % Both operands have 7 fractional bits.
            %
            % Product therefore has 14 fractional bits.
            %
            % Shift right by 7 to return to 7 fractional bits.
            % -------------------------------------------------

            DIFF_R_NEW = round(PRODUCT_R / 2^TWIDDLE_FRAC);
            DIFF_I_NEW = round(PRODUCT_I / 2^TWIDDLE_FRAC);

            %% ------------------------------------------------
            % Constrain to stage output width
            % -------------------------------------------------

            SUM_R = saturate_signed(SUM_R, OUTPUT_WIDTH);
            SUM_I = saturate_signed(SUM_I, OUTPUT_WIDTH);

            DIFF_R_NEW = saturate_signed(DIFF_R_NEW, OUTPUT_WIDTH);
            DIFF_I_NEW = saturate_signed(DIFF_I_NEW, OUTPUT_WIDTH);

            %% ------------------------------------------------
            % Store
            % -------------------------------------------------

            X_real(index_a) = SUM_R;
            X_imag(index_a) = SUM_I;

            X_real(index_b) = DIFF_R_NEW;
            X_imag(index_b) = DIFF_I_NEW;

        end

    end

    %% Next stage has one additional bit

    DATA_WIDTH = OUTPUT_WIDTH;

end

%% ============================================================
% CONVERT BACK TO FLOATING POINT
% =============================================================

X_real = X_real / 2^FRAC_BITS;
X_imag = X_imag / 2^FRAC_BITS;

X = X_real + 1j*X_imag;

%% ============================================================
% DIF OUTPUT BIT REVERSAL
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

%% Signal power

SIGNAL_POWER = mean(abs(X_ref).^2);

%% Error power

ERROR_POWER = mean(abs(error).^2);

%% SNR

SNR_dB = 10 * log10( ...
    SIGNAL_POWER / ERROR_POWER);

%% Normalized RMSE

NRMSE = RMSE / sqrt(SIGNAL_POWER);

%% ============================================================
% RESULTS
% =============================================================

fprintf('\n');
fprintf('================================================\n');
fprintf('     FIXED-WIDTH FFT ACCURACY TEST\n');
fprintf('================================================\n');

fprintf('FFT size             : %d\n', N);
fprintf('Input width          : %d bits\n', INPUT_WIDTH);
fprintf('Fractional bits      : %d\n', FRAC_BITS);
fprintf('Twiddle width        : %d bits\n', TWIDDLE_WIDTH);
fprintf('Twiddle fractional   : %d bits\n', TWIDDLE_FRAC);
fprintf('Number of stages     : %d\n', NUM_STAGES);

fprintf('\n');

fprintf('Width growth:\n');

for s = 0:NUM_STAGES
    fprintf('  Stage %2d : %2d bits\n', ...
        s, INPUT_WIDTH+s);
end

fprintf('\n');

fprintf('Multiplication       : CSD-equivalent\n');
fprintf('Rounding             : Yes\n');
fprintf('LSBs discarded       : %d\n', TWIDDLE_FRAC);

fprintf('\n');

fprintf('RMSE                 : %.6e\n', RMSE);
fprintf('Maximum error        : %.6e\n', MAX_ERROR);
fprintf('Normalized RMSE      : %.6e\n', NRMSE);
fprintf('FFT SNR              : %.2f dB\n', SNR_dB);

fprintf('================================================\n');


%% ============================================================
% SIGNED SATURATION FUNCTION
% =============================================================

function y = saturate_signed(x, width)

    max_val = 2^(width-1) - 1;
    min_val = -2^(width-1);

    y = min(max(x, min_val), max_val);

end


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