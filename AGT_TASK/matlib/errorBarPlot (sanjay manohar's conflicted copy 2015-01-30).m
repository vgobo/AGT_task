function h=errorBarPlot(X, varargin)
% h = errorBarPlot(X, varargin)
% plot with within-subject standard error bars - means are taken over dimension 1.
% options:  'maineffect' dim 
%                dim should be 2 or 3 to indicate a main effect of
%                dimension 2 or 3 of the data.
%                subtract the mean for that dimension from all values
%                before averaging and taking std error. then add on the
%                mean before plotting.
%           'area': use dotted lines for min and max of std error. If
%                stdshade is available, use that (available from Mathworks
%                website)
%           'alpha': after area - use an alpha for call to 'stdshade' when
%                plotting .
%           'xaxisvalues': specify the x-values of the graph. Otherwise
%                just uses 1,2,3...
% 
% PS due to the clunky way i've written it, the params MUST come in this
% order!
% SGM 2014
addon=0;
try
 
  [medim, AREA, alpha, xaxisvalues, SMOOTH, plotargs, WITHINSUBJECTERROR] = parsepvpairs( ...
  {'MainEffect', 'Area', 'Alpha', 'xaxisvalues', 'smooth', 'plotargs', 'withinSubjectError'}, ...
    {[], false, 0.5, [], 1, {} , 0}, ... 
    varargin{:});
  varargin={};
catch me
  medim=[]; AREA=false; alpha=0.5; xaxisvalues=[]; SMOOTH=1; WITHINSUBJECTERROR=0;
  warning('all varargins to errorbarplot will now be passed to Plot');
  plotargs=varargin;
end
if ~isempty(medim) % main effect analysis - remove means across all dimensions except the specified one before doing standard deviation
    if(medim==3)
        addon=sq(repmat(nanmean(nanmean(X,1),2),[1,size(X,2),1]));
        X=X-repmat(nanmean(X,3),[1,1,size(X,3)]);
    elseif medim==2
        addon=sq(repmat(nanmean(nanmean(X,1),3),[1,1,size(X,3)]));
        X=X-repmat(nanmean(X,2),[1,size(X,2),1]);
    else error('please use MainEffect on dimension 2 or 3');
    end
end

if(WITHINSUBJECTERROR)
  sx=size(X); M=nanmean(nanmean(nanmean(nanmean(X))));
  m2 = nanmean(X,2); if(size(m2,3)>1) m2=nanmean(nanmean(m2,3),4); end
  Xm=X-repmat(m2, [1, sx(2:end)] ); % subtract subject mean
  Xm=Xm+M;
else 
  Xm=X;
end
NS = sum(~isnan(X),1);
yerror = sq(bsxfun(@rdivide, sqrt(nanvar(Xm,[],1)), sqrt(NS)));

if ~AREA
  Y=sq(nanmean(X,1))+addon;
  if isempty(xaxisvalues)
    h=errorbar(Y,yerror, plotargs{:});
  else
    if (isrow(xaxisvalues) && iscolumn(Y)) || (iscolumn(Y)) && isrow(xaxisvalues)
      xaxisvalues=xaxisvalues'; 
    end;
    xaxisvalues=bsxfun(@(a,b)a,xaxisvalues, Y);
    h=errorbar(xaxisvalues, Y,yerror, plotargs{:});
  end
else % AREA
  ho=ishold();
  if ~exist('stdshade','file')
    h1=plot(sq(nanmean(X,1))+addon, plotargs{:});
    hold on
    h2=plot(sq(nanmean(X,1))+addon+yerror, plotargs{:},'linestyle',':');
    h3=plot(sq(nanmean(X,1))+addon-yerror, plotargs{:},'linestyle',':');
    h=[h1 h2 h3];
  else
    col=get(gca,'ColorOrder');
    for i=1:size(X,3) % for each line
      if ~isempty(xaxisvalues)
        % need to subselect columns of xaxisvalues?
        if isvector(xaxisvalues) && size(xaxisvalues,1)==1, xaxisvalues=xaxisvalues'; end % make column
        if size(xaxisvalues,2)>1, xav = xaxisvalues(:,i); else xav=xaxisvalues; end
        h=stdshade(X(:,:,i), alpha, col(i,:),  xav, SMOOTH);
      else
        h=stdshade(X(:,:,i), alpha, col(i,:), [], SMOOTH);
      end
      hold on
    end
  end
  if(~ho) hold off; end
end


function h=stdshade(amatrix,alpha,acolor,F,smth)
% usage: stdshading(amatrix,alpha,acolor,F,smth)
% plot mean and sem/std coming from a matrix of data, at which each row is an
% observation. sem/std is shown as shading.
% - acolor defines the used color (default is red) 
% - F assignes the used x axis (default is steps of 1).
% - alpha defines transparency of the shading (default is no shading and black mean line)
% - smth defines the smoothing factor (default is no smooth) for the ERROR
% smusall 2010/4/23
if exist('acolor','var')==0 || isempty(acolor)
    acolor='r'; 
end

if exist('F','var')==0 || isempty(F); 
    F=1:size(amatrix,2);
end

if exist('smth','var'); if isempty(smth); smth=1; end
else smth=1;
end  

if ne(size(F,1),1)
    F=F';
end

% astd=nanstd(amatrix); % to get std shading
astd=nanstd(amatrix)/sqrt(size(amatrix,1)); % to get sem shading
amean=nanmean(amatrix);
if smth>1
  astd  = smooth(astd, smth, 'boxcar');
  ameansm = smooth(amean, smth, 'boxcar');
else ameansm=amean;
end
%%% remove nans before plotting
bad=(isnan(ameansm) | isnan(amean));
ameansm(bad)=[]; astd(bad)=[]; F(bad)=[]; % this creates block-lines interpolating between nans

col1=get(gca,'colororder');
if exist('alpha','var')==0 || isempty(alpha) 
    h=fill([F fliplr(F)],[ameansm+astd fliplr(ameansm-astd)],acolor,'linestyle','none');
    acolor=col1(1);
else h=fill([F fliplr(F)],[ameansm+astd fliplr(ameansm-astd)],acolor, 'FaceAlpha', alpha,'linestyle','none');    
end

if ishold==0
    check=true; else check=false;
end

hold on;h1=plot(F,ameansm,'color',acolor,'linewidth',1.5); %% change color or linewidth to adjust mean line
h=[h h1];
if check
    hold off;
end


