%% bit_exact_model.m
% Bit-exact model of the SDF radix-2 DIF FFT as built in RTL (unitary: 1/sqrt(2) on BOTH butterfly
% outputs). The RTL must match this model with 0 LSB error.
%
% Arithmetic per stage (mirrors stage.sv / better_twiddle_multiply.sv / round_off.sv):
%   coefficients : integers  round(v*128) clamped to [-128,127]   (same as the testbench quant())
%   sum path     : round7( KS * (a + b) )                           KS = quant(1/sqrt(2)) = 91
%   diff path    : round7( (a - b) * (c + jd) )                     ONE rounding after the complex
%                                                                   add/sub, c + jd = twiddle/sqrt(2)
%   round7(v)    : add 64 (63 if v < 0), then drop 7 LSBs           = round half away from zero
%   width        : stage s output is INPUT_WIDTH + s bits (wraps like the RTL; a warning is raised)
%
% The in-place array after each stage IS the RTL stream order: per block [sums ; twiddled diffs].
% After the last stage the stream is the unitary FFT in bit-reversed order.

clear; clc; close all;

%% ---------------- parameters ----------------
N            = 1024;            % power of 2
INPUT_WIDTH  = 8;               % Q1.7 input
FRAC         = 7;               % fractional bits of data and of coefficients
S            = log2(N);
SCALE        = sqrt(0.5);
KS           = quant7(SCALE);   % sum-path constant (91)
EXPORT       = true;            % write .hex files for the SystemVerilog testbench

%% ---------------- self-test of the rounding function ----------------
v = (-20000:20000).';
assert(all(rnd7(v) == round(v / 128)), 'rnd7 must equal MATLAB round (half away from zero)');

%% ---------------- input ----------------
rng(1);
x_real_int = saturate_signed(round((-1 + 2*rand(N,1)) * 2^FRAC), INPUT_WIDTH);
x_imag_int = saturate_signed(round((-1 + 2*rand(N,1)) * 2^FRAC), INPUT_WIDTH);

%% ---------------- fixed-point DIF FFT ----------------
Xr = x_real_int;
Xi = x_imag_int;
W  = INPUT_WIDTH;                       % current data width
stage_out_r = cell(S, 1);
stage_out_i = cell(S, 1);
peak        = zeros(S, 1);
coef_re     = cell(S, 1);
coef_im     = cell(S, 1);

for s = 1:S
    G    = N / 2^(s-1);                 % block size of this stage (2*DELAY)
    H    = G / 2;                       % DELAY
    OUTW = W + 1;
    j    = (0:H-1).';

    % twiddle coefficients, scaled by 1/sqrt(2), exactly as the testbench loads them
    c = quant7( SCALE * cos(2*pi*j/G));
    d = quant7(-SCALE * sin(2*pi*j/G));
    coef_re{s} = c;
    coef_im{s} = d;

    for start = 1:G:N
        ia = start + j;
        ib = ia + H;
        Ar = Xr(ia);  Ai = Xi(ia);
        Br = Xr(ib);  Bi = Xi(ib);

        % sum path
        sr = rnd7(KS * (Ar + Br));
        si = rnd7(KS * (Ai + Bi));

        % difference path: (a-b)(c+jd), single rounding
        dr = Ar - Br;
        di = Ai - Bi;
        tr = rnd7(dr .* c - di .* d);
        ti = rnd7(dr .* d + di .* c);

        Xr(ia) = sr;  Xi(ia) = si;
        Xr(ib) = tr;  Xi(ib) = ti;
    end

    peak(s) = max(abs([Xr; Xi]));
    Xr = wrap_signed(Xr, OUTW, s);
    Xi = wrap_signed(Xi, OUTW, s);
    stage_out_r{s} = Xr;
    stage_out_i{s} = Xi;
    W = OUTW;
end

%% ---------------- accuracy vs floating-point unitary FFT ----------------
idx   = bin2dec(fliplr(dec2bin(0:N-1, S))) + 1;       % bit-reversal permutation
X_ref = fft(x_real_int + 1j*x_imag_int) / sqrt(N);    % in LSB units (no extra scaling)
X_str = Xr + 1j*Xi;                                   % RTL stream order
err   = X_str - X_ref(idx);

RMSE   = sqrt(mean(abs(err).^2));
MAXERR = max(abs(err));
SNR_dB = 10*log10(sum(abs(X_ref).^2) / sum(abs(err).^2));

X_natural = zeros(N, 1);                              % natural-order result, if you need it
X_natural(idx) = X_str;

fprintf('FFT size %d, input %d bits (Q1.%d), %d stages\n', N, INPUT_WIDTH, FRAC, S);
fprintf('sum constant KS = %d/128, twiddle coefficients scaled by 1/sqrt(2)\n', KS);
fprintf('RMSE = %.3f LSB, max error = %.3f LSB, SNR = %.2f dB\n', RMSE, MAXERR, SNR_dB);
fprintf('peak |value| after each stage (LSB): %s\n', mat2str(peak.'));
fprintf('bits needed for that peak (signed): %s\n', mat2str(ceil(log2(peak.' + 1)) + 1));

%% ---------------- export for the testbench ----------------
if EXPORT
    write_hex('in_re.hex', x_real_int, INPUT_WIDTH);
    write_hex('in_im.hex', x_imag_int, INPUT_WIDTH);
    for s = 1:S                                       % per-stage dumps help localise a chain mismatch
        w = INPUT_WIDTH + s;
        write_hex(sprintf('stage%02d_re.hex', s), stage_out_r{s}, w);
        write_hex(sprintf('stage%02d_im.hex', s), stage_out_i{s}, w);
        write_hex(sprintf('coef_s%02d_re.hex', s), coef_re{s}, 8);   % ring contents, slot 0 first
        write_hex(sprintf('coef_s%02d_im.hex', s), coef_im{s}, 8);
    end
    write_hex('exp_re.hex', Xr, INPUT_WIDTH + S);
    write_hex('exp_im.hex', Xi, INPUT_WIDTH + S);
end

%% =============================== local functions ===============================
function q = quant7(v)                    % Q1.7 coefficient integer, same as the testbench quant()
    q = min(max(floor(v*128 + 0.5), -128), 127);
end

function r = rnd7(v)                      % integer v; add 64 (63 if negative), drop 7 LSBs
    r = floor((v + (v < 0)*63 + (v >= 0)*64) / 128);
end

function y = saturate_signed(x, width)
    y = min(max(x, -2^(width-1)), 2^(width-1) - 1);
end

function y = wrap_signed(x, width, stage)  % the RTL wraps; flag it instead of hiding it
    m = 2^width;
    y = mod(x + m/2, m) - m/2;
    if any(y ~= x)
        warning('stage %d: %d value(s) overflow %d bits and wrap', stage, nnz(y ~= x), width);
    end
end

function write_hex(fname, v, w)
    fid = fopen(fname, 'w');
    for k = 1:numel(v)
        fprintf(fid, '%s\n', dec2hex(mod(v(k), 2^w), ceil(w/4)));
    end
    fclose(fid);
end