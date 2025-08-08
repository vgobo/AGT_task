
function [betas graphhandles] =reciprobit(latencies,flags,proportions,varargin)
% reciprobit(latencies, [flags, proportions, [ 'ParameterName', ParameterValue, [...] ]])
% plot a probit function of the reciprocals of the latencies.
% 
% 'flags' if supplied, categorises trials into several 
%    different trial types.  'flags' must be same size as latencies. 
%    Classify the latencies according to this criterion.
% 
% 'proportions' if supplied, it may determines the maximum value of the 
%         cumulative distribution. Default = 1.
%    0 :  all conditions scale to 100% (default)
%    1 :  each condition is scaled down if there is censorship 
%         (i.e. if data is outside the permitted range)
%    2 :  calculate maximum probability based upon the proportion of all 
%         trials that are used for each criterion of 'flags', and including
%         censorship.
%    a vector of size unique(flags) :
%         i.e., there should be one proportion for each level of
%         criterion, in a sorted order. This scales the proportion (y axis)
%         accordingly to the items in this vector. 
%
% ADDITIONAL PARAMS - 
%  'range' : [min max], indicates to discard saccades outside this latency 
%     range. default = [0, inf]
%  'probscale'
%  'probshift'
%     if these fine-adjustment parameters are provided, the fit
%     deviates from a true reciprocal-gaussian distribution: 
%     probscale is a fraction to decrease the width of the  gaussian by,
%     probshift is a shift in latency. 
%     default = 0
%  'plotfit' : if 0 then don't plot the best fit line. Default = 1
%  'verbose' : display information on what is being discarded / fit etc. 
%     default = 0.
%
% RETURNS: 
%  betas = [constant;  slope] of the best-fit line.
%        constant = the mean inverse latency (rate) in Hz, divided by sigma,
%          mu*sigma
%        slope is proportional to 1/standard deviation of the rate of rise, 
%          1/sigma, in time units. 
%  graphhandles = [crosses, lines], the object handles for the plotted
%        graphs, one for each criterion.
% 
% sanjay manohar

% treat d1 and d2 as the deviation from a normal distribution
[d1 d2 range plotfit verbose] = parsepvpairs( ...
    {'probscale','probshift','range', 'plotfit', 'verbose'}, ...
    {0, 0, [0,inf], 1, 0}, varargin{:});
if ~exist('proportions') proportions=1; end


MIN=range(1);  % ms below which to discard saccade
MAX=range(2);  % ms above which to discard saccade


%filter if second parameter is a matrix
if(exist('flags','var') && length(flags)==length(latencies) )
    filter = flags;
else
    filter = ones(size(latencies));
end


if(size(latencies,1)==1) 
    latencies=latencies'; 
end
if(size(filter,1)==1)
    filter=filter';
end % get them as a column


% filter groups of saccades
filtervals=unique(filter);
NF=prod(size(filtervals));
isheld=ishold();
leg={};
betas=[];
for fi=1:NF
    fval=filtervals(fi);
    withinrange = latencies>MIN & latencies<MAX;
    selection = filter==fval & withinrange;
    lat=sort( latencies(selection) );
    if(verbose)
        disp(['val=' num2str(fval) ...
          '; N=' num2str(prod(size(lat))) ...
          '; removed [' num2str(sum(filter==fval)-prod(size(lat))) '] latencies out of range']);
    end
    N=prod(size(lat)); 
    if(N<2)
        if(verbose)
            fprintf('condition %d has no trials', fval);
        end
        continue;
    end;
    maxlat=max(lat);
    dt=maxlat/N; dp=1/N;

    mu   = mean(lat);
    sig  = std(lat);

    % divide into percentiles (already done, really, but allows
    % re-arranging the buckets)
    % can then use this for alternate 1/latency calculation
    p=[dp/2:dp:1-dp/2];
    %cump = prctile(lat', p*100);
    % apply proportions
    if(length(proportions)==1)
        if proportions==2
            p=p*mean(selection); % mul by proportion of all trials
        elseif proportions==1
            p=p*mean(withinrange(filter==fval)); % mul by proportion in range, for current criteria
        end
    elseif length(proportions)>1
        if(length(proportions)==length(filtervals))
            p=p*proportions(fi); % mul by individual supplied values
        else
            error('proportions must correspond to flag criteria');
        end
    end
        
    
    % inverse latency
    z=-ones(size(lat))./lat;
    
    % probit = sqrt(2)*erfinv(2*p-1)
    % cumdist = mu-sig*sqrt(2)*erfinv(2*p-1);
    probit    = sqrt(2)*erfinv((2-d1)*(p+d2)-(1-d1/2));

    h_crosses(fi)=plot(z,probit, 'Color', colourMap(fi,NF), 'Marker','+', 'LineStyle','none');
    % calculate fit
    beta = regress(probit', [ones(size(probit')) z]);
    betas= [betas beta];
    hold on;
    if(plotfit)  % best fit line
        h_lines(fi)=plot(z, beta(1)+beta(2)*z, 'Color', colourMap(fi,NF), ...
            'LineStyle', '-', 'Marker', 'none');
    else
        h_lines=plot(z,probit,'Color',colourMap(fi,NF),'Marker','none','LineStyle','-');
    end
    leg{end+1}=num2str(fval);
    leg{end+1}=[num2str(fval) ' fit'];
    leg_crosses{fi}=num2str(fval);
end
%xlims=-1./xlim(); n=length(get(gca,'XTick'));
%vals=linspace(xlims(1),xlims(2),n);
%set(gca,'XTick',-1./vals);set(gca,'XTickLabel',vals);
if(isempty(leg))
    fprintf('no valid trials given');
    return;
end
xlims=xlim(); xlim([xlims(1),0]);
xvals=get(gca,'XTick'); xvals(xvals==0)=-0; % replace 0 by -0
set(gca,'XTickLabel', cellfun( @(x)sprintf('%.3g',-1./x), num2cell(xvals) , 'UniformOutput', 0));
xlabel('RT'); myerf=@(x)(erf(x)+1).*50; myerfinv=@(x)erfinv(x./50-1);
%ylim([-3 3]); 
yvals=linspace(myerf(-3),myerf(3),length(get(gca,'YTick')));
set(gca,'YTick', myerfinv(yvals) ); 
set(gca,'YTickLabel',cellfun( @(x)sprintf('%.3g',x), num2cell(yvals), 'UniformOutput',0));
ylabel('cumulative probability (%)');
h=line([xlims(1),0],[0,0]); set(h,'LineStyle',':', 'Color',get(gca,'XColor'));
leg_crosses(h_crosses==0)=[]; h_crosses(h_crosses==0)=[];
legend(h_crosses,leg_crosses);
graphhandles = [h_crosses h_lines];

if(~isheld) hold off; end