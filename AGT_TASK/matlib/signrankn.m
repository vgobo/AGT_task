function [p,h, stats]=signrank(x,y,varargin)
% same as RANKSUM but handles matrices as inputs
for i=1:size(x,2)
  xi=x(:,i); yi=y(:,i);
  bad = isnan(xi) | isnan(yi);
  xi(bad)=[]; yi(bad)=[];
  if all(isnan(xi) | isnan(yi))
    p(:,i)=nan; 
  else
    [p(:,i) h(:,i), stats{i}] = signrank(xi,yi,varargin{:});
  end
end
