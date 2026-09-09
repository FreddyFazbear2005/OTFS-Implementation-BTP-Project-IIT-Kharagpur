%% ============================================================
%  WIRELESS CHANNEL MODEL  -  Tse & Viswanath, Chapter 2
%  ============================================================
%  TASK 1 : 4-path static channel realised at 3 ADC sampling rates
%           (1 MHz, 200 kHz, 2 MHz)
%  TASK 2 : Same channel repeated with Doppler at 500 km/h and
%           1000 km/h
%
%  Theory recap (T&V §2.2 - §2.3)
%  --------------------------------
%  Continuous-time baseband channel:
%     h(tau) = sum_l  a_l * delta(tau - tau_l)
%
%  Discrete-time equivalent (bandwidth W = fs, tap spacing 1/W):
%     h[k] = sum_l  a_l * sinc(k - tau_l * W)
%
%  With Doppler (path velocity v_l, carrier fc):
%     fD_l  = (v/c) * fc * cos(theta_l)        [Hz]
%     h[k,m] = sum_l  a_l * exp(j2pi*fD_l*m/W) * sinc(k - tau_l*W)
%
%  (m = discrete time index,  W = sampling rate)
% ============================================================

clc; clear; close all;

%% ─────────────────────────────────────────────────────────────
%  COMMON CHANNEL PARAMETERS
% ─────────────────────────────────────────────────────────────
% Path delays [seconds]
tau_us = [1.00, 1.10, 1.04, 1.60];       % microseconds
tau    = tau_us * 1e-6;                   % seconds
L      = numel(tau);                      % number of paths

% Complex path amplitudes  — i.i.d. CN(0,1) then power-normalised
rng(42);                                  % reproducible
amp_raw = (randn(1,L) + 1j*randn(1,L)) / sqrt(2);
amp     = amp_raw / sqrt(sum(abs(amp_raw).^2));   % unit total power

fprintf('╔══════════════════════════════════════════════════╗\n');
fprintf('║         CHANNEL PATH PARAMETERS                  ║\n');
fprintf('╚══════════════════════════════════════════════════╝\n');
fprintf('%-8s  %-14s  %-10s  %-12s\n','Path','Delay (µs)','|a_l|','∠a_l (°)');
fprintf('%s\n', repmat('─',1,50));
for l = 1:L
    fprintf('  %d       %-14.2f  %-10.4f  %-12.2f\n', ...
            l, tau_us(l), abs(amp(l)), angle(amp(l))*180/pi);
end
fprintf('\n');

%% ─────────────────────────────────────────────────────────────
%  TASK 1  –  STATIC CHANNEL AT 3 SAMPLING RATES
% ─────────────────────────────────────────────────────────────
fs_list   = [1e6, 200e3, 2e6];           % Hz
fs_labels = {'1 MHz','200 kHz','2 MHz'};
colors    = lines(L);

N_sinc = 12;    % keep ±N_sinc taps around each fractional delay

fprintf('╔══════════════════════════════════════════════════════════════╗\n');
fprintf('║  TASK 1 : Discrete-Time Channel Taps  (static channel)       ║\n');
fprintf('╚══════════════════════════════════════════════════════════════╝\n');

fig1 = figure('Name','Task 1 – Static Channel Taps', ...
              'NumberTitle','off','Position',[50 50 1500 520]);

for fi = 1:numel(fs_list)
    fs = fs_list(fi);
    Ts = 1/fs;

    % Normalised (fractional) delays in samples
    tau_n = tau * fs;                     % possibly non-integer

    % Tap index range: 0 ... ceil(max)+N_sinc
    k_max  = ceil(max(tau_n)) + N_sinc;
    k_vec  = (0:k_max);                   % row of tap indices

    % ---- Sinc interpolation to get discrete-time taps ----
    %   h[k] = sum_l  a_l * sinc(k - tau_l * fs)
    h = zeros(1, numel(k_vec));
    for l = 1:L
        h = h + amp(l) .* sinc(k_vec - tau_n(l));
    end

    % ---- Diagnostics ----
    dominant = find(abs(h) > 0.05*max(abs(h)));  % taps above 5% of peak
    resolvable = numel(unique(round(tau_n)));

    fprintf('\n  Sampling rate : %s    Ts = %.2f µs\n', fs_labels{fi}, Ts*1e6);
    fprintf('  Normalised delays (samples): ');
    fprintf('%.3f  ', tau_n); fprintf('\n');
    fprintf('  Nearest integer taps       : ');
    fprintf('%d  ', round(tau_n)); fprintf('\n');
    fprintf('  Delay spread               : %.3f samples  (%.2f µs)\n', ...
            max(tau_n)-min(tau_n), (max(tau)-min(tau))*1e6);
    fprintf('  Resolvable paths           : %d / %d\n', resolvable, L);
    fprintf('  Significant taps (>5%% pk)  : ');
    fprintf('%d  ', k_vec(dominant)); fprintf('\n');

    % ---- Plot ----
    ax = subplot(1,3,fi);
    stem(k_vec, abs(h), 'filled','LineWidth',1.6,'MarkerSize',5,...
         'Color',[0.1 0.4 0.8]);
    hold on;

    % Overlay vertical markers at exact (fractional) path positions
    for l = 1:L
        xline(tau_n(l),'--','Color',colors(l,:),'LineWidth',1.3,...
              'Label',sprintf('P%d\n%.2fµs',l,tau_us(l)),...
              'LabelHorizontalAlignment','right','FontSize',7);
    end

    xlabel('Tap index  k  [samples]','FontSize',10);
    ylabel('|h[k]|','FontSize',10);
    title(sprintf('fs = %s   (Ts = %.1f µs)', fs_labels{fi}, Ts*1e6),...
          'FontSize',11,'FontWeight','bold');
    grid on; box on;
    xlim([-0.5, k_max+0.5]);

    % Annotation box
    txt = sprintf('Delay res = %.2f µs\nSpread = %.3f samp\nResolvable = %d/%d', ...
                  Ts*1e6, max(tau_n)-min(tau_n), resolvable, L);
    text(0.97, 0.97, txt, 'Units','normalized','VerticalAlignment','top',...
         'HorizontalAlignment','right','FontSize',8,...
         'BackgroundColor',[1 1 0.85],'EdgeColor',[0.6 0.6 0.6]);
end

sgtitle('Task 1  –  Baseband Digital Channel Taps at Different ADC Sampling Rates',...
        'FontSize',13,'FontWeight','bold');

%% ─────────────────────────────────────────────────────────────
%  KEY INSIGHT TABLE  (printed)
% ─────────────────────────────────────────────────────────────
fprintf('\n');
fprintf('╔════════════════════════════════════════════════════════════════════╗\n');
fprintf('║  TASK 1 SUMMARY  –  Resolvability vs Sampling Rate               ║\n');
fprintf('╠══════════════╦══════════╦══════════════════╦══════════════════════╣\n');
fprintf('║  Sampling fs ║  Ts (µs) ║  Resolvable paths║  Delay spread (samp) ║\n');
fprintf('╠══════════════╬══════════╬══════════════════╬══════════════════════╣\n');
for fi = 1:numel(fs_list)
    fs = fs_list(fi);
    tau_n = tau * fs;
    res   = numel(unique(round(tau_n)));
    spr   = max(tau_n) - min(tau_n);
    fprintf('║  %-12s║  %-8.2f║  %-16d║  %-20.3f║\n', ...
            fs_labels{fi}, 1/fs*1e6, res, spr);
end
fprintf('╚══════════════╩══════════╩══════════════════╩══════════════════════╝\n\n');

%% ─────────────────────────────────────────────────────────────
%  TASK 2  –  TIME-VARYING CHANNEL WITH DOPPLER
% ─────────────────────────────────────────────────────────────
fc = 1e9;            % Carrier frequency  1 GHz  (assumed; problem unspecified)
c  = 3e8;            % Speed of light  [m/s]
fs = 2e6;            % Use 2 MHz (best resolution) for Task 2
Ts = 1/fs;

velocities  = [500, 1000] * (1000/3600);   % km/h → m/s
vel_labels  = {'500 km/h','1000 km/h'};
vel_kmh     = [500, 1000];

% Angles of arrival for each path (random, fixed)
rng(42);
theta = 2*pi * rand(1,L);    % uniform in [0, 2π)

% Observation window
T_obs = 5e-3;                % 5 ms
t_vec = (0:Ts:T_obs);        % time samples
Nt    = numel(t_vec);

% Tap index vector (same as fs=2 MHz in Task 1)
tau_n  = tau * fs;
k_max  = ceil(max(tau_n)) + N_sinc;
k_vec  = (0:k_max).';        % column vector for later matrix ops
N_taps = numel(k_vec);

fprintf('╔═════════════════════════════════════════════════════════╗\n');
fprintf('║  TASK 2 : Time-Varying Channel with Doppler             ║\n');
fprintf('║  Carrier fc = %.1f GHz,  Sampling fs = 2 MHz             ║\n', fc/1e9);
fprintf('╚═════════════════════════════════════════════════════════╝\n');

fig2 = figure('Name','Task 2 – Doppler Channel','NumberTitle','off',...
              'Position',[50 100 1500 820]);

for vi = 1:numel(velocities)
    v = velocities(vi);

    % Per-path Doppler shifts  [Hz]
    fD = (v/c) * fc * cos(theta);        % can be positive or negative

    % Maximum (one-sided) Doppler
    fD_max = (v/c) * fc;
    Tc     = 0.423 / fD_max;             % coherence time (Clarke's model, 50% BW)

    fprintf('\n  ── Velocity: %s ──────────────────────────\n', vel_labels{vi});
    fprintf('  v        = %.4f m/s\n', v);
    fprintf('  fD_max   = %.2f Hz\n', fD_max);
    fprintf('  Per-path Doppler [Hz]: ');  fprintf('%.2f  ', fD);  fprintf('\n');
    fprintf('  Coherence time Tc ≈ %.4f ms  (Clarke 50%% BW)\n', Tc*1e3);
    fprintf('  Coherence time Tc ≈ %.4f ms  (approx 1/fD_max)\n', 1/fD_max*1e3);

    % ── Build time-varying channel matrix  h[k, m]  ──
    %   h[k,m] = sum_l  a_l * exp(j2π fD_l (m*Ts)) * sinc(k - tau_l*fs)
    %   Size: (N_taps) × (Nt)

    % Sinc weights  [N_taps × L]
    sinc_mat = zeros(N_taps, L);
    for l = 1:L
        sinc_mat(:,l) = sinc(k_vec - tau_n(l));
    end

    % Doppler phasors  [L × Nt]
    phase_mat = zeros(L, Nt);
    for l = 1:L
        phase_mat(l,:) = amp(l) * exp(1j * 2*pi * fD(l) * t_vec);
    end

    % Full channel matrix
    h_tv = sinc_mat * phase_mat;    % [N_taps × Nt]

    % ── Identify taps with significant energy ──
    tap_power = mean(abs(h_tv).^2, 2);
    sig_taps  = find(tap_power > 0.01 * max(tap_power));

    % ── Plot A: Tap magnitude vs time (significant taps only) ──
    subplot(2,3, (vi-1)*3 + 1);
    cmap = lines(numel(sig_taps));
    for ki = 1:numel(sig_taps)
        k_i = sig_taps(ki);
        plot(t_vec*1e3, 20*log10(abs(h_tv(k_i,:)) + 1e-12), ...
             'Color', cmap(ki,:), 'LineWidth', 1.2,...
             'DisplayName', sprintf('Tap %d (%.2fµs)', k_vec(k_i), k_vec(k_i)*Ts*1e6));
        hold on;
    end
    xlabel('Time (ms)','FontSize',9);
    ylabel('Tap power (dB)','FontSize',9);
    title(sprintf('%s\nTap Fading vs Time', vel_labels{vi}),...
          'FontSize',10,'FontWeight','bold');
    grid on; box on;
    legend('Location','best','FontSize',7);
    ylim([-40, 5]);

    % ── Plot B: Snapshot of CIR at t = 0 ──
    subplot(2,3, (vi-1)*3 + 2);
    stem(k_vec, abs(h_tv(:,1)), 'filled','LineWidth',1.5,'MarkerSize',5,...
         'Color',[0.2 0.6 0.2]);
    hold on;
    for l = 1:L
        xline(tau_n(l),'--','Color',colors(l,:),'LineWidth',1.1,...
              'Label',sprintf('P%d',l),'LabelHorizontalAlignment','right','FontSize',7);
    end
    xlabel('Tap index k','FontSize',9);
    ylabel('|h[k, t=0]|','FontSize',9);
    title(sprintf('%s\nCIR Snapshot at t = 0', vel_labels{vi}),...
          'FontSize',10,'FontWeight','bold');
    grid on; box on;

    % ── Plot C: Delay–Time heat map  |h(τ, t)| ──
    subplot(2,3, (vi-1)*3 + 3);
    imagesc(t_vec*1e3, k_vec*Ts*1e6, abs(h_tv));
    set(gca,'YDir','normal');
    colormap(gca, jet);
    cb = colorbar;
    cb.Label.String = '|h(\tau,t)|';
    xlabel('Time (ms)','FontSize',9);
    ylabel('Delay \tau (µs)','FontSize',9);
    title(sprintf('%s\nDelay–Time Spread Function', vel_labels{vi}),...
          'FontSize',10,'FontWeight','bold');

    % Mark path delays as horizontal dashed lines
    for l = 1:L
        yline(tau_us(l),'w--','LineWidth',1.2,'Label',sprintf('P%d',l),...
              'LabelHorizontalAlignment','left','FontSize',7);
    end
end

sgtitle('Task 2  –  Time-Varying Multipath Channel with Doppler Effect',...
        'FontSize',13,'FontWeight','bold');

%% ─────────────────────────────────────────────────────────────
%  TASK 2  –  DOPPLER SPECTRUM (scattering function) for each velocity
% ─────────────────────────────────────────────────────────────
fig3 = figure('Name','Task 2 – Scattering Function','NumberTitle','off',...
              'Position',[100 600 1300 400]);

for vi = 1:numel(velocities)
    v     = velocities(vi);
    fD    = (v/c) * fc * cos(theta);
    fD_max= (v/c) * fc;

    % Recompute sinc_mat & phase_mat
    sinc_mat = zeros(N_taps, L);
    for l = 1:L
        sinc_mat(:,l) = sinc(k_vec - tau_n(l));
    end
    phase_mat = zeros(L, Nt);
    for l = 1:L
        phase_mat(l,:) = amp(l) * exp(1j * 2*pi * fD(l) * t_vec);
    end
    h_tv = sinc_mat * phase_mat;

    % Scattering function: 2-D FFT over (time, delay)
    %   S(fD, tau) = |DTFT of h[k,m] along m|^2
    Nfft_t = 2^nextpow2(Nt);
    H_f    = fft(h_tv, Nfft_t, 2) / Nt;   % FFT along time axis
    freq_axis = (-Nfft_t/2 : Nfft_t/2-1) * (fs/Nfft_t);  % Doppler freq axis [Hz]

    % Plot: total power vs Doppler frequency
    scatter_power = sum(abs(fftshift(H_f,2)).^2, 1);

    subplot(1,2,vi);
    plot(freq_axis, 10*log10(scatter_power + 1e-30), 'b','LineWidth',1.4);
    hold on;
    xline( fD_max,'r--','LineWidth',1.2,'Label',sprintf('+f_{D,max}=%.0fHz',fD_max),...
           'LabelVerticalAlignment','bottom','FontSize',8);
    xline(-fD_max,'r--','LineWidth',1.2,'Label',sprintf('-f_{D,max}=%.0fHz',-fD_max),...
           'LabelVerticalAlignment','bottom','FontSize',8);
    % Mark individual path Dopplers
    for l = 1:L
        xline(fD(l),'g:','LineWidth',1,'Label',sprintf('P%d',l),...
              'LabelVerticalAlignment','top','FontSize',7);
    end
    xlabel('Doppler Frequency (Hz)','FontSize',10);
    ylabel('Power (dB)','FontSize',10);
    title(sprintf('%s  –  Doppler Power Spectrum\n(f_c=%.1fGHz, f_{D,max}=%.1fHz)',...
          vel_labels{vi}, fc/1e9, fD_max),'FontSize',10,'FontWeight','bold');
    grid on; box on;
    xlim([-1.5*fD_max, 1.5*fD_max]);
end
sgtitle('Task 2  –  Doppler Spectrum of the Channel','FontSize',12,'FontWeight','bold');

%% ─────────────────────────────────────────────────────────────
%  FINAL SUMMARY TABLE
% ─────────────────────────────────────────────────────────────
fprintf('\n');
fprintf('╔══════════════════════════════════════════════════════════════════════╗\n');
fprintf('║  TASK 2 SUMMARY  –  Doppler Parameters (fc = %.1f GHz)             ║\n', fc/1e9);
fprintf('╠══════════════╦══════════════╦═══════════════╦════════════════════════╣\n');
fprintf('║  Velocity    ║  v (m/s)     ║  fD_max (Hz)  ║  Coherence Time (ms)   ║\n');
fprintf('╠══════════════╬══════════════╬═══════════════╬════════════════════════╣\n');
for vi = 1:numel(velocities)
    v      = velocities(vi);
    fD_max = (v/c) * fc;
    Tc     = 0.423 / fD_max;
    fprintf('║  %-12s║  %-12.3f║  %-13.2f║  %-22.4f║\n', ...
            vel_labels{vi}, v, fD_max, Tc*1e3);
end
fprintf('╚══════════════╩══════════════╩═══════════════╩════════════════════════╝\n');

fprintf('\nAll figures generated.  Run this script in MATLAB R2019b or later.\n');