%% Monte Carlo analysis of road haulage | Run this entire file
% Base MATLAB, including MATLAB Online. No input files or toolboxes.
% HYPOTHETICAL scenarios only. Constant EUR, year-end payments.
% Scenario analysis for the (Khaksari S. K., 2026) case study: 
% "Freedom of Establishment within the European Union and Italian Family-Owned Road Haulage Companie".
% All example inputs are hypothetical. 
% No company or country is represented.
% End-of-year cash flows in constant base-year EUR, using real discount rates.
% Becker (1968) motivates expected sanctions. Equations (1)-(4) are from
% the case-study draft, not equations attributed to Becker. 
% See sources below. See notes below.
M = 20000; T = 5; seed = 1968;
N = 20; CL = 50000; CA = 44000; K = 15000; p = 0.10; F = 200000;
r = 0.05; rho = 0.03;
LW = 50000; LP = 10000; H = 12000; E = 8000;
spread = 0.30;   % relative half-width of uniform scenario multipliers
writeFiles = true;
assert(M>=100 && M==floor(M) && T>=2 && T==floor(T));
assert(p>=0 && p<=1 && min(r,rho)>-1 && spread>=0 && spread<=1);
assert(all(isfinite([N CL CA K F LW LP H E])) && N>0 && F>=0);
rng(seed,'twister');
% One draw per path persists across years. Common labour factor is an
% assumption linking the cost gap to worker losses, not a causal estimate.
% Independent resource-cost factor. All burden inputs are firm-wide totals.
% LW and LP are net losses after any recoveries. LP values one year's accrual.
% Annual events are independent, repeatable and do not end operations.
lab = 1 + spread*(2*rand(M,1)-1);
res = 1 + spread*(2*rand(M,1)-1);
U = rand(M,T);
years = 1:T;
d = (1+r).^(-years); s = (1+rho).^(-years);
gap = CL-CA;
% Sample payments instead of also deducting p*F. Each event pays F.
V = cumsum((N*gap*lab - K - F*(U<p)).*d,2);
worker = (LW+LP)*lab*cumsum(s);
resource = (H+E)*res*cumsum(s);
B = worker+resource;  % gross burden on affected parties, not net welfare loss
DeltaV = mean(V(:,end)); LS = mean(B(:,end));
benchmark = [(N*gap-K-p*F)*sum(d), (LW+LP+H+E)*sum(s)];
mcSE = std([V(:,end) B(:,end)],0,1)/sqrt(M);
disp(table({'Delta V';'L_S'},[DeltaV;LS],benchmark',mcSE', ...
    'VariableNames',{'Measure','SimulationMeanEUR','AnalyticMeanEUR','MCStandardErrorEUR'}))
if any(abs([DeltaV LS]-benchmark)>5*mcSE+1e-6)
    warning('Check simulation against analytic expectations.');
end
% Figures 1 and 2 use empirical inverse-CDF percentiles at each year.
pct = 5:1:95;
idx = ceil(M*pct/100);
vs = sort(V,1); bs = sort(B,1);
Z1 = vs(idx,:)/1000; Z2 = bs(idx,:)/1000;
% Figure 3 varies central cost gap and annual event probability.
% Reuse the same draws across grid cells to reduce comparison noise.
gaps = 1000:250:9000; probs = (0:2:60)/100;
Z3 = zeros(numel(probs),numel(gaps));
for i = 1:numel(probs)
    payments = sum((U<probs(i)).*d,2)*F;
    Z3(i,:) = 100*mean((N*lab*gaps-K)*sum(d) > payments,1);
end
assert(all(all(diff(Z3,1,1)<=1e-9)) && all(all(diff(Z3,1,2)>=-1e-9)));
if writeFiles
    folder = tempname(pwd); mkdir(folder);
    fprintf('Outputs saved in %s\n',folder);
    Paths = table((1:M)',sum(U<p,2),V(:,end),worker(:,end),resource(:,end),B(:,end), ...
        'VariableNames',{'Path','Events','DeltaV_EUR','Worker_EUR','Resource_EUR','Burden_EUR'});
    writetable(Paths,fullfile(folder,'terminal_paths.csv'));
end
Xdata = {years,years,gaps/1000}; Ydata = {pct,pct,100*probs}; Zdata = {Z1,Z2,Z3};
heads = {'Cumulative corporate advantage','Cumulative socioeconomic burden',...
         'Probability of a positive corporate advantage'};
xs = {'Year','Year','Mean annual gap per driver (EUR thousands)'};
ys = {'Percentile','Percentile','Annual payment probability (%)'};
zs = {'Present value (EUR thousands)','Present value (EUR thousands)','Positive paths (%)'};
files = {'corporate','burden','probability'};
for j = 1:3
    fig = figure('Color','w','Position',[60 60 940 680],'Name',heads{j});
    [xx,yy] = meshgrid(Xdata{j},Ydata{j}); zz = Zdata{j};
    surf(xx,yy,zz,'FaceColor','interp','EdgeAlpha',0.15);
    colormap(parula(256)); grid on; axis tight; view(-138,27);
    xlabel(xs{j}); ylabel(ys{j}); zlabel(zs{j});
    if j<3
        hold on; plot3(years,50*ones(1,T),zz(pct==50,:),'k-','LineWidth',2);
        xticks(years); yticks([5 25 50 75 95]);
    else
        view(42,27); zlim([0 100]); clim([0 100]);
    end
    title({heads{j},sprintf('Hypothetical scenarios | %d paths | %d years',M,T)});
    if writeFiles
        exportgraphics(fig,fullfile(folder,[files{j} '.png']),'Resolution',300);
        writematrix([xx(:) yy(:) zz(:)],fullfile(folder,[files{j} '_xyz.csv']));
    end
end
% XYZ files use figure axis units and order. The black line is the median.
% Neither the distributions nor the simulated results are observed data.
% Becker motivates expected sanctions, not these equations or parameters.
% Becker, G. S. (1968). Crime and punishment: An economic approach.
% Journal of Political Economy, 76(2), 169-217. https://doi.org/10.1086/259394
% HM Treasury. (2026). The Green Book (2026). On transfers and discounting.
% https://www.gov.uk/government/publications/the-green-book--2/the-green-book-2026
% Prof. Paolo Brandimarte (PoliTO). Handbook in Monte Carlo Simulation: 
% Applications in Financial Engineering, Risk Management, and Economics. 
% 2014. John Wiley & Sons, Inc.
% Khaksari, S. K. (2026). Freedom of Establishment within the European
% Union and Italian Family-Owned Road Haulage Companie. PoliTO.
% No parameter estimates, legal conclusions or causal findings are implied.
