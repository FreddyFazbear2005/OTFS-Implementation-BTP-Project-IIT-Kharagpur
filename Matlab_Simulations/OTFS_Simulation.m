%% OTFS Tx -> channel -> Rx with cyclic prefix (rectangular pulses)
clear; clc;
M = 32;  N = 16;            % delay bins, Doppler bins
MN = M*N;
modOrder = 4;               % QPSK
SNRdB = 0:5:25;
nFrames = 200;

% DD-domain channel: [gain, delay tap l, Doppler tap k]
paths = [ 0.8   0  0;
          0.5   1  2;
          0.3   3 -1];
paths(:,1) = paths(:,1) / norm(paths(:,1));   % unit power
Lcp = max(paths(:,2));                        % CP length >= max delay

% ---- Transform matrices ----
Fn  = dftmtx(N)/sqrt(N);
Atx = kron(Fn', eye(M));      % DD -> time
Arx = kron(Fn,  eye(M));      % time -> DD

% ---- Equivalent circular channel (used only to build Heff) ----
q = (0:MN-1).';
H = zeros(MN);
for p = 1:size(paths,1)
    g = paths(p,1); l = paths(p,2); k = paths(p,3);
    Pi    = circshift(eye(MN), l);                % delay by l (cyclic)
    Delta = diag(exp(1j*2*pi*k*q/MN));            % Doppler phase at rx time
    H = H + g * Delta * Pi;                       % delay first, then Doppler
end
Heff = Arx * H * Atx;                             % effective DD channel

%% ---- Sanity check: CP channel == circular channel (no noise) ----
X0   = pskmod(randi([0 modOrder-1], M, N), modOrder, pi/4);
s0   = reshape(ifft(X0, [], 2) * sqrt(N), [], 1);
r0   = apply_channel_cp(s0, paths, Lcp, MN, 0);
fprintf('CP vs circular channel mismatch: %.2e (should be ~0)\n', ...
        norm(r0 - H*s0));
fprintf('Unitarity check ||Arx*Atx - I||: %.2e\n', norm(Arx*Atx - eye(MN),'fro'));

%% ---- Monte Carlo ----
ser = zeros(size(SNRdB));
for s = 1:numel(SNRdB)
    N0 = 10^(-SNRdB(s)/10);  nErr = 0;
    for f = 1:nFrames
        sym = randi([0 modOrder-1], M, N);
        X   = pskmod(sym, modOrder, pi/4);

        % ---- Transmitter ----
        S   = ifft(X, [], 2) * sqrt(N);           % ISFFT + Heisenberg (rect)
        sTx = S(:);
        sCP = [sTx(end-Lcp+1:end); sTx];          % add CP

        % ---- Channel (linear conv + Doppler + AWGN) ----
        r = apply_channel_cp(sCP, paths, Lcp, MN, N0);

        % ---- Receiver ----
        r = r(Lcp+1:end);                         % strip CP
        R = reshape(r, M, N);
        Y = fft(R, [], 2) / sqrt(N);              % Wigner + SFFT

        % ---- MMSE equalization in DD domain ----
        xhat = (Heff'*Heff + N0*eye(MN)) \ (Heff' * Y(:));
        symHat = pskdemod(reshape(xhat, M, N), modOrder, pi/4);
        nErr = nErr + sum(symHat(:) ~= sym(:));
    end
    ser(s) = nErr / (nFrames*MN);
end

semilogy(SNRdB, ser, '-o'); grid on;
xlabel('SNR (dB)'); ylabel('Symbol error rate');
title('OTFS with CP, MMSE detection');

%% ---- Local function (must be at the end of the script file) ----
function r = apply_channel_cp(sCP, paths, Lcp, MN, N0)
    L = numel(sCP);
    n = (0:L-1).';
    r = zeros(L,1);
    for p = 1:size(paths,1)
        g = paths(p,1); l = paths(p,2); k = paths(p,3);
        sd = [zeros(l,1); sCP(1:end-l)];                    % linear delay
        r  = r + g * sd .* exp(1j*2*pi*k*(n-Lcp)/MN);       % Doppler, ref. to frame start
    end
    r = r + sqrt(N0/2) * (randn(L,1) + 1j*randn(L,1));
end