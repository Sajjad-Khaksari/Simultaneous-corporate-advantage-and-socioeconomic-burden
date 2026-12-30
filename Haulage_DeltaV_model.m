%% Road haulage | Corporate advantage and socioeconomic burden
% MATLAB Online / base MATLAB. Run the entire script after editing inputs.
% Scenario analysis for the (Khaksari S. K., 2026) case study: 
% "Freedom of Establishment within the European Union and Italian Family-Owned Road Haulage Companie"
% All example inputs are hypothetical. 
% No company or country is represented.
% End-of-year cash flows in constant base-year EUR, using real discount rates.
% Becker (1968) motivates expected sanctions. Equations (1)-(4) are from
% the case-study draft, not equations attributed to Becker. See sources below.

%% 1. Inputs
T = 5;                  % years
r = 0.05;               % corporate discount rate (5%)
rho = 0.03;             % social discount rate (3%)
% Each annual input below accepts one number or T values, e.g. [20 22 24 26 28].
N = 20;                 % drivers
CL = 50000;             % reference cost per driver, including employer costs
CA = 44000;             % alternative cost per driver, same work and output
K = 15000;              % extra annual operating costs, entire firm
p = 0.10;               % annual probability of a payment due to enforcement
F = 200000;             % total expected payment conditional on that event
% p*F is an annual expectation. Do not repeatedly count a one-off liability.
% If enforcement ends the arrangement, supply exposure-adjusted inputs.
% The following are annual TOTALS across all affected people, not per driver.
% Relative to reference, positive = burden, negative = improvement.
% Use expected losses net of recovery. Avoid overlapping components.
LW = 50000;             % loss of earnings
LP = 10000;             % loss of pension rights accrued in this year,
                        % valued at year end; do not repeat lifetime losses
H = 12000;              % extra health and accident resource costs
E = 8000;               % other real costs, e.g. additional unpaid care
showPlots = true;
exportCSV = false;      % true writes a new CSV in the current folder

%% 2. Validate and align all series as columns
validateattributes(T,{'double'},{'scalar','finite','real','integer','positive'});
validateattributes(r,{'double'},{'scalar','finite','real','>',-1});
validateattributes(rho,{'double'},{'scalar','finite','real','>',-1});
names = {'N','CL','CA','K','p','F','LW','LP','H','E'};
values = {N,CL,CA,K,p,F,LW,LP,H,E};
X = zeros(T,numel(names));
for j = 1:numel(names)
    a = values{j};
    validateattributes(a,{'double'},{'vector','nonempty','real','finite'},mfilename,names{j});
    assert(isscalar(a) || numel(a)==T,'%s needs one value or T values.',names{j});
    X(:,j) = a(:);
end
assert(all(all(X(:,1:6)>=0)),'N, CL, CA, K, p and F must be nonnegative.');
assert(all(X(:,1)==floor(X(:,1))),'Use whole numbers for driver counts.');
assert(all(X(:,5)<=1),'Use probabilities between 0 and 1.');
A = array2table(X,'VariableNames',names);
Year = (1:T)';

%% 3. Equations (1) and (3)
Saving = A.N .* (A.CL - A.CA);
ExpectedPayment = A.p .* A.F;
FirmFlow = Saving - A.K - ExpectedPayment;
WorkerLoss = A.LW + A.LP;
ResourceCost = A.H + A.E;
BurdenFlow = WorkerLoss + ResourceCost;
FirmPV = FirmFlow ./ (1+r).^Year;
WorkerPV = WorkerLoss ./ (1+rho).^Year;
ResourcePV = ResourceCost ./ (1+rho).^Year;
BurdenPV = WorkerPV + ResourcePV;
DeltaV = sum(FirmPV);
LS = sum(BurdenPV);
assert(all(isfinite([DeltaV LS])),'Numerical overflow. Check rates, amounts and horizon.');
BothPositive = (DeltaV>0) && (LS>0); % Eq. (4), a scenario condition only
% LS measures affected parties' burden. Transfers can have offsetting gains
% elsewhere. LS is not net welfare loss. Do not subtract DeltaV from LS.
% Verify against direct year-by-year addition, including zero discount rates.
checkV = 0; checkS = 0;
for k = 1:T
    checkV = checkV + (A.N(k)*(A.CL(k)-A.CA(k))-A.K(k)-A.p(k)*A.F(k))/(1+r)^k;
    checkS = checkS + (A.LW(k)+A.LP(k)+A.H(k)+A.E(k))/(1+rho)^k;
end
assert(abs(checkV-DeltaV)<=1e-10*max(1,sum(abs(FirmPV))));
assert(abs(checkS-LS)<=1e-10*max(1,sum(abs(WorkerPV)+abs(ResourcePV))));

%% 4. Results in EUR
CumFirmPV = cumsum(FirmPV);
CumBurdenPV = cumsum(BurdenPV);
Results = [table(Year), A, table(Saving,ExpectedPayment,FirmFlow,WorkerLoss, ...
    ResourceCost,BurdenFlow,FirmPV,WorkerPV,ResourcePV,BurdenPV,CumFirmPV,CumBurdenPV)];
disp(Results(:,{'Year','FirmFlow','BurdenFlow','FirmPV','BurdenPV'}))
fprintf('\nPresent values over %d years (EUR)\n',T);
fprintf('Corporate advantage, Delta V     %15.2f\n',DeltaV);
fprintf('Affected parties burden, L_S     %15.2f\n',LS);
fprintf('  Earnings and pension losses    %15.2f\n',sum(WorkerPV));
fprintf('  Additional real costs          %15.2f\n',sum(ResourcePV));
fprintf('Both totals positive (1=yes)     %15d\n',BothPositive);
if exportCSV
    Results.r = repmat(r,T,1);
    Results.rho = repmat(rho,T,1);
    outFile = ['haulage_' datestr(now,'yyyymmdd_HHMMSS_FFF') '.csv'];
    assert(~isfile(outFile),'Output file already exists.');
    writetable(Results,outFile);
    fprintf('Saved %s\n',outFile);
end
if showPlots
    figure('Color','w','Name','Road haulage scenario');
    subplot(2,1,1)
    plot([0;Year],[0;CumFirmPV],'-o',[0;Year],[0;CumBurdenPV],'-s','LineWidth',1.6);
    grid on
    title('Cumulative discounted amounts')
    ylabel('Base-year EUR')
    legend('Corporate advantage','Affected parties'' burden','Location','best')
    subplot(2,1,2)
    bar(Year-0.18,WorkerPV,0.34,'FaceColor',[0.1 0.4 0.65]); hold on
    bar(Year+0.18,ResourcePV,0.34,'FaceColor',[0.85 0.45 0.1]); hold off
    xlim([0.5 T+0.5]); xticks(Year)
    grid on
    title('Annual discounted burden by component')
    xlabel('Year'); ylabel('Base-year EUR')
    legend('Earnings and pensions','Real resource costs','Location','best')
end

%% Sources and scope
% Becker, G. S. (1968). Crime and punishment: An economic approach.
% Journal of Political Economy, 76(2), 169-217. https://doi.org/10.1086/259394
% HM Treasury. (2026). The Green Book (2026).
% https://www.gov.uk/government/publications/the-green-book--2/the-green-book-2026
% Khaksari, S. K. (2026). Freedom of Establishment within the European
% Union and Italian Family-Owned Road Haulage Companie. PoliTO.
% The latter informs discounting and transfer treatment, not the example rates.
% No parameter estimates, legal conclusions or causal findings are implied.
