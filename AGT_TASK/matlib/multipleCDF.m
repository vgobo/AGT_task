function multipleCDF(valueCells, legnd, varargin)
% multipleCDF(valueCells, legnd)
% takes a series of cells containing vectors of values,
% and plots a CDF for each cell.
c=colormap;
nc=size(colormap,1);
SMOOTHING= 5;
for i=1:length(valueCells)
    if(length(find(~isnan(valueCells{i})))<2) 
        warning(['criterion ' num2str(i) ' contains no data']);
        continue;
    end;
    [f0,x0]=ecdf(valueCells{i});
    if any(strcmpi(varargin,'smooth')), 
      f0=smooth(f0,SMOOTHING,'moving'); x0=smooth(x0,SMOOTHING,'moving'); 
    end
    plot(x0,f0,'Color', c(floor((i-1)*nc/length(valueCells))+1,:));
    hold on;
    leg{i}=num2str(i);
end;
if(exist('legnd') && ~isempty(legend))
    legend(legnd);
elseif exist('leg')
    legend(leg);
end;
hold off;
