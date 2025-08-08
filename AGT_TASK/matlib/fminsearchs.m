function [varargout] = fminsearchs(fun, x0, N, varargin)
% fminsearchs( fun, x0, N, .... )
%
%   identical to FMINSEARCH,
%   except: x0 is a matrix [ x1_min x2_min x3_min ...
%                            x1_max x2_max x3_max ... ]
%   and fminsearch is repeated N times, each time using a random set of 
%   initial parameters, in the range x_min to x_max. N=10 default.
%
%   args can include: 'method', which can be one of
%     'fminsearch' (default), 'pattern', 'ga', 'cmaes'
%     which will run the corresponding minimisation algorithm instead of
%     fminsearch.
%
%   Hint: if you change line 26 to parfor 
%   the searches will run MUCH faster on multicores!
%
%   return [bestx, besty, all_best_x]
%   s g manohar
%
if isempty(x0) % no parameters!
  varargout{1}=x0(1,:); % special case: make sure it is a 1 x 0 matrix!
  varargout{2}=fun(x0(1,:));
  return
end
i=find(strcmpi(varargin, 'method'))
if i>0
  METHOD = varargin{i+1};
  varargin([i i+1])=[];
else METHOD = 'fminsearch'
end
switch METHOD
  case 'fminsearch'
    optimfunc = @fminsearch;
    args = varargin;
  case 'pattern'
    optimfunc = @pattern;
    args{5}=x0(1,:); % min
    args{6}=x0(2,:); % max
    args(8:8+length(varargin)-1) = varargin;
  case 'ga'
    optimfunc = @ga;
    args{1}=size(x0,2);
    args{6}=x0(1,:);
    args{7}=x0(2,:);
    args(9:9+length(varargin)-1) = varargin;
  case 'cmaes'
    optimfunc = @cmaes;
    args{1}=x0(1,:);
    args{2}=x0(2,:);
    args(3:3+length(varargin)-1) = varargin;
  case 'anneal'
    optimfunc = @anneal;
    args = varargin;
end


if ~exist('N','var'), N=10; end

bestx = repmat(mean(x0), N,1);  % keep track of best value for each iteration
besty = inf(N,1);
% CHANGE TO PARFOR if you have parallel toolbox
for i=1:N                    % run in parallel
  p0 = rand(1,size(x0,2)).*diff(x0)+x0(1,:); % hazard a starting guess
  bestx(i,:) = p0;
  besty(i)   = fun(p0);  % check the function once at this starting value
  if besty(i)<inf  % only continue with fminsearch if the cost is finite
    %[bestx(i,:) besty(i)] = fminsearch(fun, ... % now try minimisation
    %  p0, varargin{:});
    [ bestx(i,:) besty(i) ] = optimfunc( fun, p0, args{:} );
  end
end

[~,m] = min(besty); % index of best function

varargout{1}=bestx(m,:); % return values just like fminsearch would.
varargout{2}=besty(m);

varargout{3} = bestx;


