%% Set up
clear; clc; close all;
addpath('FUNCTIONS');

% Global style
set(groot, 'defaultAxesFontName',  'Times New Roman');
set(groot, 'defaultTextFontName',  'Times New Roman');
set(groot, 'defaultAxesFontSize',  11);
set(groot, 'defaultAxesBox',       'off');
set(groot, 'defaultAxesGridAlpha', 0.25);
set(groot, 'defaultAxesGridLineStyle', '--');
set(groot, 'defaultLineLineWidth', 1.8);
set(groot, 'defaultLineMarkerSize', 7);

% Color palette
cFX    = [100 140 200]/255;    % muted blue  — bank fees
cTime  = [200 120 120]/255;    % muted red   — FX cost
cBank  = [175 175 175]/255;    % silver gray — time cost
cTrad  = [210 210 210]/255;    % light gray  — traditional
cBlock = [ 70 115 180]/255;    % dark blue   — blockchain
cTotal = [150 190 220]/255;    % light blue  — total

%% Data preparation

rng(42);
N = 1e5;

% Payment value samples
n_each = N / 5;
V_labels = {'<10K','10K-100K','100K-1M','1M-10M','>10M'};
lo = [1e3  1e4  1e5  1e6  1e7];
hi = [1e4  1e5  1e6  1e7  2e7];

V = [];
for k = 1:5
    V = [V; lo(k)+(hi(k)-lo(k))*rand(n_each,1)];
end

V_cat = repelem(V_labels, n_each)';
perm = randperm(N);
V = V(perm);
V_cat = categorical(V_cat(perm), V_labels, 'Ordinal',true);

%% Traditional Scenario

% Bank fees
comm  = min(max(0.0034*V, 20), 70);     % commission: 0.34%, capped $20-$70
trans = 20;                             % transmission fee (fixed)
n_interm = randsample([0 1 2 3], N, true, [0.01 0.84 0.14 0.01])'; % Number of intermediaries
corr  = 25 * n_interm;                  % correspondent bank fee

C_bank_trad = comm + trans + corr;

% FX cost
edges   = [0, 33750, 67500, 135000, 202500, 337500, 675000, 1350000, 2000000, 20000000]; % value range
margins = [0.026, 0.026, 0.021, 0.016, 0.015, 0.0135, 0.0125, 0.009, 0.0065, 0.0035]; % margin range

% Margin assignment
s_trad = zeros(N,1);
for i = 1:N
    for j = 1:length(edges)-1
        if V(i) < edges(j+1)
            t = (V(i) - edges(j)) / (edges(j+1) - edges(j));
            s_trad(i) = margins(j)*(1-t) + margins(j+1)*t;
            break;
        end
    end
end

C_fx_trad = s_trad .* V;

% Time cost
% Originating & beneficiary banks
t_b_trad = 2 + 3*rand(N,1); 

% Compliance investigation
t_c_trad = zeros(N,1);
for i = 1:N
    if V(i) >= 10e6
        t_c_trad(i) = 72 + 8*randn;
    elseif V(i) >= 1e6
        t_c_trad(i) = 48 + 6*randn;
    elseif V(i) >= 500e3
        t_c_trad(i) = 36 + 5*randn;
    elseif V(i) >= 100e3
        t_c_trad(i) = 24 + 5*randn;
    elseif V(i) >= 10e3
        t_c_trad(i) = 16 + 4*randn;
    else
        t_c_trad(i) = 12 + 3*randn;
    end
end
t_c_trad = max(t_c_trad, 1);

% Intermediary banks
t_m_unit = 8 + 20*rand(N,1); % considering time difference
t_m_trad = n_interm .* t_m_unit;

% Total time
t_trad = t_b_trad + t_c_trad + t_m_trad;

% Total time cost
r = log(1.04) / 8760;  % risk-free rate converted to hour
C_time_trad = V .* (exp(r * t_trad) - 1);

% Data table
df = table(V, V_cat, n_interm, ...
    C_bank_trad, C_fx_trad, C_time_trad, ...
    s_trad, ...
    t_trad, t_b_trad, t_c_trad, t_m_trad, t_m_unit);

% Result check
avg_bank = mean(C_bank_trad);
avg_fx   = mean(C_fx_trad);
avg_time = mean(C_time_trad);
avg_total = avg_bank + avg_fx + avg_time;

fprintf('Samples: %d\n', height(df));
fprintf('Average cost: $%.2f\n', mean(C_bank_trad + C_fx_trad + C_time_trad));
fprintf('Average time: %.1f hours\n', mean(t_trad));
fprintf('Avearage Bank Fees:  $%.2f  (%.2f%%)\n', avg_bank, avg_bank/avg_total*100);
fprintf('Avearage FX Cost:    $%.2f  (%.2f%%)\n', avg_fx,   avg_fx/avg_total*100);
fprintf('Avearage Time Cost:  $%.2f  (%.2f%%)\n', avg_time, avg_time/avg_total*100);

%% Pain points

% -----------------------------Cost structure-----------------------------
% Overall
pct_all = [mean(C_bank_trad), mean(C_fx_trad), mean(C_time_trad)];
pct_all = pct_all / sum(pct_all);

% By segment
seg_labels = {'Overall','<10K','10K-100K','100K-1M','1M-10M','>10M'};
pct = zeros(6, 3);
pct(1,:) = pct_all;
for k = 1:5
    mask = V_cat == V_labels{k};
    row = [mean(C_bank_trad(mask)), mean(C_fx_trad(mask)), mean(C_time_trad(mask))];
    pct(k+1,:) = row / sum(row);
end

% Plot
fig = figure('Position',[200 300 780 480]);
ax = axes(fig);
b = bar(ax, 1:6, pct(:,[2 3 1]), 'stacked', 'EdgeColor','none', 'BarWidth',0.6);
b(1).FaceColor = cFX;
b(2).FaceColor = cTime;
b(3).FaceColor = cBank;

% Data labels
%{
for i = 1:6
    bottom = 0;
    for j = 1:3
        if pct(i,j) > 0.03
            text(ax, i, bottom + pct(i,j)/2, sprintf('%.1f%%', pct(i,j)*100), ...
                'HorizontalAlignment','center','VerticalAlignment','middle', ...
                'Color','w','FontSize',9,'FontWeight','bold');
        end
        bottom = bottom + pct(i,j);
    end
end
%}

% Axis
set(ax, 'XTick', 1:6, 'XTickLabel', seg_labels, 'FontSize',10);
set(ax, 'YTick', 0:0.2:1, 'YTickLabel', {'0%','20%','40%','60%','80%','100%'});
ylim(ax, [0 1]);
ylabel(ax, 'Share of Total Cost', 'FontSize',11);
xlabel(ax, 'Payment Value Category ($)', 'FontSize',11);
% title(ax, 'Cost Structure by Payment Value Category', 'FontSize',13, 'FontWeight','bold');
box(ax, 'off');
grid(ax, 'off');

% Legend
lgd = legend(ax, {'FX Cost','Time Opportunity Cost','Bank Fees'}, ...
    'Orientation','horizontal', 'Location','southoutside', 'Box','off', 'FontSize',10);

exportgraphics(fig, 'fig_cost_structure.png', 'Resolution',300);


% ---------------------Average Cost by Value Category----------------------
gBank = zeros(1,5); gFX = gBank; gTime = gBank;
for k = 1:5
    mask = V_cat == V_labels{k};
    gBank(k) = mean(C_bank_trad(mask));
    gFX(k)   = mean(C_fx_trad(mask));
    gTime(k) = mean(C_time_trad(mask));
end

fig = figure('Position',[200 300 720 480]);
ax = axes(fig); hold(ax,'on');
semilogy(ax, 1:5, gBank, '-o', 'Color',cBank, 'MarkerFaceColor',cBank, 'DisplayName','Bank Fees');
semilogy(ax, 1:5, gFX,   '-s', 'Color',cFX,   'MarkerFaceColor',cFX,   'DisplayName','FX Cost');
semilogy(ax, 1:5, gTime, '-^', 'Color',cTime, 'MarkerFaceColor',cTime, 'DisplayName','Time Opportunity Cost');

set(ax, 'XTick',1:5, 'XTickLabel',V_labels);
xlabel(ax, 'Payment Value Category ($)');
ylabel(ax, 'Average Cost ($)');
% title(ax, 'Average Cost by Type and Payment Value Category');
legend(ax, 'Location','southoutside', 'Orientation','horizontal', 'Box','off');
grid(ax, 'on');

exportgraphics(fig, 'fig_avg_cost_by_value.png', 'Resolution',300);

% -------------------Average Cost by # of Intermediaries-------------------
n_levels = [0 1 2 3];
panel_labels = {'Overall','<10K','10K-100K','100K-1M','1M-10M','>10M'};

fig = figure('Position',[100 100 1100 700]);

for p = 1:6
    ax = subplot(2,3,p); hold(ax,'on');
    
    gB = zeros(1,4); gT = zeros(1,4);
    for j = 1:4
        if p == 1
            mask = n_interm == n_levels(j);
        else
            mask = (n_interm == n_levels(j)) & (V_cat == V_labels{p-1});
        end
        gB(j) = mean(C_bank_trad(mask));
        gT(j) = mean(C_time_trad(mask));
    end
    
    plot(ax, n_levels, gB, '-o', 'Color',cBank, 'MarkerFaceColor',cBank, 'DisplayName','Bank Fees');
    plot(ax, n_levels, gT, '-s', 'Color',cTime, 'MarkerFaceColor',cTime, 'DisplayName','Time Cost');
    ylim(ax, [0, inf]);

    set(ax, 'XTick', n_levels, 'FontSize',9);
    title(ax, panel_labels{p}, 'FontSize',11);
    box(ax, 'off');
    grid(ax, 'on');
    
    if mod(p,3) == 1
        ylabel(ax, 'Average Cost ($)');
    end
    xlabel(ax, 'Number of Intermediaries');
end

lgd = legend({'Bank Fees','Time Opportunity Cost'}, ...
    'Orientation','horizontal', 'Box','off', 'FontSize',10);
lgd.Position = [0.35 0.01 0.3 0.03];

exportgraphics(fig, 'fig_cost_by_n_panels.png', 'Resolution',300);


%% Sensitivity Analysis: Disintermediation (n)

n_grid = 0:3;
panel_labels = {'Overall','<10K','10K-100K','100K-1M','1M-10M','>10M'};

fig = figure('Position',[100 100 1100 700]);

for p = 1:6
    if p == 1
        mask = true(N,1);
    else
        mask = V_cat == V_labels{p-1};
    end
    
    [srB, srT, srTot] = sensitivity_interm(V(mask), C_fx_trad(mask), ...
        t_b_trad(mask), t_c_trad(mask), t_m_unit(mask), comm(mask), trans, r);
    
    ax = subplot(2,3,p); hold(ax,'on');
    plot(ax, n_grid, srB,   '-o', 'Color',cBank,  'MarkerFaceColor',cBank,  'DisplayName','Bank Fees');
    plot(ax, n_grid, srT,   '-s', 'Color',cTime,  'MarkerFaceColor',cTime,  'DisplayName','Time Opportunity Cost');
    plot(ax, n_grid, srTot, '-^', 'Color',cTotal, 'MarkerFaceColor',cTotal, 'DisplayName','Total Cost');
    
    set(ax, 'XTick', n_grid, 'FontSize',9);
    ylim(ax, [0, 0.8]);
    set(ax, 'YTick', 0:0.1:0.8);
    yticklabels(ax, {'0%','10%','20%','30%','40%','50%','60%','70%','80%'});
    title(ax, panel_labels{p}, 'FontSize',11);
    box(ax,'off'); grid(ax,'on');
    
    if mod(p,3)==1, ylabel(ax,'Cost Reduction Rate'); end
    xlabel(ax,'Number of Intermediaries'); 
end

lgd = legend({'Bank Fees','Time Opportunity Cost','Total Cost'}, ...
    'Orientation','horizontal', 'Box','off', 'FontSize',10);
lgd.Position = [0.35 0.01 0.3 0.03];

exportgraphics(fig, 'fig_sensitivity_interm.png', 'Resolution',300);

%% Sensitivity Analysis: Compliance Automation (theta)

theta_grid = [0.8, 0.6, 0.4, 0.2];
theta_labels = {'20% (\theta=0.8)', '40% (\theta=0.6)', ...
                '60% (\theta=0.4)', '80% (\theta=0.2)'};
panel_labels = {'Overall','<10K','10K-100K','100K-1M','1M-10M','>10M'};

fig = figure('Position',[100 100 1100 780]);  

for p = 1:6
    if p == 1
        mask = true(N,1);
    else
        mask = V_cat == V_labels{p-1};
    end

    [srT, srTot] = sensitivity_theta(V(mask), C_bank_trad(mask), C_fx_trad(mask), ...
        t_b_trad(mask), t_c_trad(mask), t_m_trad(mask), r);

    ax = subplot(2,3,p); hold(ax,'on');
    plot(ax, 1:4, srT,   '-s', 'Color',cTime,  'MarkerFaceColor',cTime,  'DisplayName','Time Cost Reduction');
    plot(ax, 1:4, srTot, '-^', 'Color',cTotal, 'MarkerFaceColor',cTotal, 'DisplayName','Total Cost Reduction');
    
    set(ax, 'XTick', 1:4, 'XTickLabel', theta_labels, 'FontSize',9);
    ylim(ax, [0, 0.6]);
    set(ax, 'YTick', 0:0.1:0.6);
    yticklabels(ax, {'0%','10%','20%','30%','40%','50%','60%'});
    title(ax, panel_labels{p}, 'FontSize',11);
    box(ax,'off'); grid(ax,'on');

    if mod(p,3)==1, ylabel(ax,'Cost Reduction Rate'); end
    xlabel(ax, 'Automation Level'); 
end

lgd = legend({'Time Cost Reduction','Total Cost Reduction'}, ...
    'Orientation','horizontal', 'Box','off', 'FontSize',10);
lgd.Position = [0.35 0.005 0.3 0.03]; 

exportgraphics(fig, 'fig_sensitivity_theta.png', 'Resolution',300);

%% Sensitivity analysis: FX margin (m)

% FX cost
m_grid = 10:5:50;
mu_nb = 0.77; sigma_nb = 0.15; lo_nb = 0.37; hi_nb = 1.05;
bank_share = 0.17;
pd = makedist('Normal', 'mu', mu_nb, 'sigma', sigma_nb);
pd = truncate(pd, lo_nb, hi_nb);

Cfx_block_all = zeros(N, length(m_grid));  % N x m
for mi = 1:length(m_grid)     % # of bank/non-bank quotes
    m = m_grid(mi);
    n_bank = round(bank_share * m);
    n_nb   = m - n_bank;

    s_block = zeros(N,1);
    for i = 1:N               % bank/non-bank margins
        if n_bank > 0
            bank_q = ones(n_bank,1) * s_trad(i);
        else
            bank_q = [];
        end
        nb_q = random(pd, n_nb, 1) * s_trad(i); 
        s_block(i) = median([bank_q; nb_q]);
    end
    Cfx_block_all(:, mi) = s_block .* V;
end

% plot
panel_labels = {'Overall','<10K','10K-100K','100K-1M','1M-10M','>10M'};
fig = figure('Position',[100 100 1100 700]);

for p = 1:6
    if p == 1
        pmask = true(N,1);
    else
        pmask = V_cat == V_labels{p-1};
    end

    fx_red = zeros(size(m_grid));
    total_red = zeros(size(m_grid));
    for mi = 1:length(m_grid)
        Cfx_b = Cfx_block_all(:, mi);
        Ctot_trad  = C_bank_trad + C_fx_trad + C_time_trad;
        Ctot_block = C_bank_trad + Cfx_b     + C_time_trad;
        fx_red(mi)    = (mean(C_fx_trad(pmask)) - mean(Cfx_b(pmask))) / mean(C_fx_trad(pmask));
        total_red(mi) = (mean(Ctot_trad(pmask)) - mean(Ctot_block(pmask))) / mean(Ctot_trad(pmask));
    end

    ax = subplot(2,3,p); hold(ax,'on');
    plot(ax, m_grid, fx_red,    '-o', 'Color',cFX,    'MarkerFaceColor',cFX);
    plot(ax, m_grid, total_red, '-s', 'Color',cTotal, 'MarkerFaceColor',cTotal);
    set(ax, 'XTick', 10:10:50, 'FontSize',9);
    ylim(ax, [0, 0.25]); set(ax, 'YTick', 0:0.05:0.25);
    yticklabels(ax, {'0%','5%','10%','15%','20%','25%'});
    title(ax, panel_labels{p}, 'FontSize',11);
    box(ax,'off'); grid(ax,'on');
    set(ax, 'GridLineStyle','--', 'GridAlpha',0.3);
    if mod(p,3)==1, ylabel(ax,'Cost Reduction Rate'); end
    xlabel(ax,'Number of FX Quotes (m)');
end

lgd = legend({'FX Cost Reduction','Total Cost Reduction'}, ...
    'Orientation','horizontal', 'Box','off', 'FontSize',10);
lgd.Position = [0.35 0.005 0.3 0.03];
exportgraphics(fig, 'fig_fx_6panel.png', 'Resolution',300);