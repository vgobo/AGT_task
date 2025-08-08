function reward = adaptiveRewardLoss( t, parameters )
% reward = adaptiveReward( t )
%   calculate an adaptive reward given a reaction time
%   reward increases with shorter reaction times
%   but adapts to subjects' mean speed over last 20 trials
%
% use adaptiveReward('Reset') to reset the RT staircase
%
% use 'GetParameters' and 'SetParameters' to get the parameters:
%      [historyLength, increment, maxPercentile, minPercentile, tMin, tMax]
%
% history length: how many previous trials to average
% increment:      proportion to change the limits by when subject
%                 improves/worsens
% minPercentile:  the desired proportion of RTs giving maximum reward = 1
% maxPercentile:  the desired proportion of RTs where reward falls 
%                 below = 1/e = 0.368
% tMin:           the RT currently at the minimum percentile
% tMax:           the RT currently at the maximum percentile
%
% e.g. if minPercentile = 0.1, about 10% of rewards will be at ceiling
%  and if maxPercentile = 0.6, about 60% of rewards will be below 37% maximal
%  so for reaction times, the following is an example
%  adaptiveReward('SetParameters', [20, 0.05, 0.80, 0.10, 0.350, 0.420]);

persistent tRecent tMin tMax
persistent historyLength increment maxPercentile minPercentile
if(strcmpi(t,'Reset'))
  tRecent=[]; tMin=0.300; tMax=0.350;
  clear historyLength
  return;
end;
if(isempty(tMin)) tMin=0.300; tMax=0.350; end;

%% parameters
if(exist('parameters','var'))
  [historyLength, increment, maxPercentile, minPercentile tMin tMax]=items(parameters);
  return;
elseif(~exist('historyLength','var') || length(historyLength)~=1 || historyLength<1)
  historyLength=20;
end;
if(strcmpi(t,'GetParameters'))
  reward=[historyLength];
  return;
end;

%% calculate reward
n=min(historyLength,length(tRecent));
if(n>0)
  % calculate new reward parameters
  y = quantile(tRecent,10);
  
  
  if 1 
    % kinan version
    if t < y(1) ;
      reward=10;
    elseif t < y(2) && y(1) < t;
      reward=9;
    elseif t < y(3) && y(2) < t;
      reward=8;
    elseif t < y(4) && y(3) < t;
      reward=7;
    elseif t < y(5) && y(4) < t;
      reward=6;
    elseif t < y(6) && y(5) < t;
      reward=5;
    elseif t < y(7) && y(6) < t;
      reward=4;
    elseif t < y(8) && y(7) < t;
      reward=3;
    elseif t < y(9) && y(8) < t;
      reward=2;
    elseif t < y(10) && y(9) < t;
      reward=1;
    else
      reward=0;
    end
  else
    % sanjay version
    reward=mean(t<tRecent);
  end
else
  reward=5;
  
end;
tRecent=[t tRecent(1:n)]; %history of RTs

function varargout=items(X)
for(i=1:length(X)) varargout{i}=X(i); end;
