function colormap_slider(handle_obj,varargin)
% COLORMAP_SLIDER as the name suggests is an colormap slider that is more
% dynamic, time-efficient way to change the colormap values dynamically
% and directly from MATLAB. Define your own colormaps or alternatively
% very useful for real-time colormap changes to your graphs with load and
% save functionality. (RGB values only)
%
% inspiration from : http://colormap.org/
% This program can be used in mainly two ways
%   (1) standalone - create your own colormaps
%   (2) with figure - modify in real-time colormaps
% 
% HOW TO USE:
%   note: run the demo files for examples
%         demo_ex1.m, demo_ex2.m, globegui.m
%
% COLORMAP_SLIDER standalone change of colormap
%
% COLORMAP_SLIDER (handle_obj):
% handle_obj - the axis or figure handle to get colormap from
%   EXAMPLES : colormap_slider(gcf); colormap_slider(gca)
% 
% COLORMAP_SLIDER (handle_obj, OPTIONS)
% current available options
%   '-force-partition'
%       forces the line paritition to automatically guess the point
%       of colormap changes if possible
%   '-max-rgb-lines', #{number}
%       The max number of RGB moveable lines to begin with. 
%       Need to follow parameter with a #{number}
%       If this option is not included, will automatically place upto 10 
%       RGB movable lines (+ 2 edges)
%   '-set-colormap', #{colormap}
%       Change colormap from the original default one
%           COLORMAP_SLIDER('-set-colormap',winter(64))
%           COLORMAP_SLIDER(gcf,'-set-colormap',summer)
%
%
% History
% 2015/04/13: v1.00, 1st version. note empty space is for further future functionality.
%
% Author: Haroon Arshad 15/03/2015
% any questions please email haroon.arshad@live.co.uk
% Website(s) + blog: haroonarshad.co.uk, haroonarshad.co

% Copyright: Free top copy, distribute and modify but leave my name and 
% designated website as author (see license)

handle_fig = 0;
if nargin<1
   handle_obj = 0; 
end
if ischar(handle_obj)
    varargin = {handle_obj,varargin{:}};
    handle_obj = 0;
end

tempLP = find(strncmp('-set-colormap',varargin,14)==1,1,'last'); 
if handle_obj == 0
    bitcolor = 128; % can be made higher?
    ver = version('-release');
    if ~isempty(tempLP)
        cmap = varargin{tempLP+1};
    elseif str2double(ver(1:end-1))<2014
        cmap = jet(bitcolor);
    elseif str2double(ver(1:end-1))>=2014
        cmap = parula(bitcolor);
        %cmap = jet(bitcolor);
    end
else
    %cmap=colormap(handle_obj);
    if isempty(tempLP)
        cmap = get(handle_obj,'colormap');
    else
        cmap = varargin{tempLP+1};
    end

    handle_fig = 1;
end

bitcolor = max(size(cmap));
cmap_range = [];
minorgrid_on_figure_x = [];
point_on_cmap = [];

%-- helper function. discretise the domain
    function  colorbar_discretizer (cbar)
        out = [];
        forceLP = strncmp('-force-partition',varargin,16);
        maxLP = find(strncmp('-max-rgb-lines',varargin,14)==1,1,'last'); 
        if isempty(maxLP); 
            maxLP = 9 ; 
        else
            maxLP = varargin{maxLP+1};
            if maxLP > max(size(cmap))
                warning('You chose a value for ''-max-rgb-lines'' larger than the colormap size, set to default size')
                maxLP = 9;
            end
        end
        cbar = cbar(2:end,:)-cbar(1:end-1,:); % modified cbar for analysis (size-1)
        for i=2:length(cbar)
            %if ~isequal(cbar(i-1,:),cbar(i,:))
            if sum(abs(cbar(i-1,:)-cbar(i,:))>0.001)>0
                out(end+1) = i; %#ok<AGROW>
            end
            if (length(out)>maxLP+1) && (sum(forceLP)==0) % maximum of 12 line-RGB changers
                no_RGB_levels = maxLP+2;
                out = cumsum(1+([1:no_RGB_levels]>1).*((bitcolor-mod(bitcolor,no_RGB_levels-1))./(no_RGB_levels-1)-([1:no_RGB_levels]>mod(bitcolor,no_RGB_levels-1))));
                fprintf(['\nNOTE: no distinct pattern exists to discretise the currentcolormap\n',...
                    '(i.e. colormap is continuouly non-linear in at least one color type).\n',...
                    'The colormap is approximated with linear partitions in 12 line markers.\n',...
                    'NOTE: for MATLAB versions >=2014, the default colormap (parula) has\n',...
                    'non-linear RGB values across the colormap range whereas for previous\n',...
                    'MATLAB versions the Jet colormap has linear partitions.\n'])
                break; 
            end
        end
        if length(out) < 3; out = [1 bitcolor];end
        %-- define minor grid points based on colormap size (actual
        %-  descritizations)
        cmap_range = 0:1/(bitcolor-1):1;
        minorgrid_on_figure_x = h_axes_xstart + cmap_range*(h_axes_xrange + h_axes_xstart);
        
        point_on_cmap = [out];
        if point_on_cmap(1)~=1; point_on_cmap = [1,point_on_cmap];end
        if point_on_cmap(end)~=bitcolor; point_on_cmap = [point_on_cmap bitcolor];end
        no_RGB_levels = length(point_on_cmap);%8;   %- [M] number of user-defined changes to map (default - 8)  
    end

%-- figure GUI properties
gui_fig_color = [0.85 0.915 0.886];
gui_slider_axis_color = [0.71 0.76 0.94];
gui_slider_line_color = gui_slider_axis_color;%*(3/4);
gui_slider_newline_color = [0.21 0.24 0.48];
gui_slider_newline_error = [0.8 0.4 0.4];
gui_slider_removeline_color = [0.8 0.8 0.8];
gui_slider_removeline_delthis = [0.9 0.55 0.4];

mcolor = {[1 0 0],[0 0.8 0],[0 0 0.9]};


%-- slider dimensional properties
%- note: axes does not represent actual axes in MATLAB
%- previous unreleased version was based on objects on axes
%- (i.e. markers and vertices). now it is done by use of objects
%- the names of the dimensional properties remains unchanged
%- and the bounded area remains the same.
h_axes_xstart = 0.04;
h_axes_xend = 0.92;
h_axes_xrange = h_axes_xend - h_axes_xstart;
h_axes_ystart = 0.04;
h_axes_yend = 0.61;
h_axes_yrange = h_axes_yend - h_axes_ystart;

h_colaxes_xstart = h_axes_xstart;
h_colaxes_ystart = h_axes_yend+0.0650;
h_colaxes_xwidth = h_axes_xend;
h_colaxes_ywidth = 0.1;
h_colaxes_xend = h_colaxes_xstart + h_colaxes_xwidth;
h_colaxes_yend = h_colaxes_ystart + h_colaxes_ywidth;
%-- handle values for associated cmap adjusting objects
% note: if there are N markers, there are N-1 vertices edges
% note: h_color_nodes are the handles to the vertices edges which 
%       join to a particular marker (up to two) 



%if bitcolor <65
%	no_RGB_levels = 5;
%end
colorbar_discretizer (cmap);
hline = zeros(1,no_RGB_levels);                 %- [M] handle of plotted line slider
h_color_marker = zeros(no_RGB_levels,3);        %- [M] handle to marker (color specific to r-g-b)
h_color_nodes = cell(no_RGB_levels,3);          %- [M] handle to node (color specific to r-g-b);
h_color_vertices = zeros(no_RGB_levels-1,3);    %- [M] handle to line connected vertices



%-- define hidden points ; cmap conversion variables
%point_on_cmap = [];         %- 
point_on_fig = [];          %- 
diff_point_on_cmap = [];    %- 
posy = [];                  %- 

%- saved user
% Saved_state = struct;
% Saved_colormap = struct;
%     function save_markerdetail_state
%         Saved_state.no_RGB_levels = no_RGB_levels;
%         Saved_state.hline = hline;
%         Saved_state.h_color_marker = h_color_marker;
%         Saved_state.h_color_nodes = h_color_nodes;
%         Saved_state.h_color_vertices = h_color_vertices;
% 
%         Saved_state.point_on_cmap = point_on_cmap;
%         Saved_state.point_on_fig = point_on_fig;
%         Saved_state.diff_point_on_cmap = diff_point_on_cmap;
%     end
%     function load_markerdetail_state
%         no_RGB_levels = Saved_state.no_RGB_levels;
%         hline = Saved_state.hline;
%         h_color_marker = Saved_state.h_color_marker;
%         h_color_nodes = Saved_state.h_color_nodes;
%         h_color_vertices = Saved_state.h_color_vertices;
% 
%         point_on_cmap = Saved_state.point_on_cmap;
%         point_on_fig = Saved_state.point_on_fig;
%         diff_point_on_cmap = Saved_state.diff_point_on_cmap;
%     end
%     function save_colormap_state
% 
%     end
%     function load_colormap_state
% 
%     end


    function add_line (citer)
        %-
        no_RGB_levels=no_RGB_levels+1;
        organise_colormap_modifier (point_on_cmap)        

        hline = [hline(1:citer-1) 0 hline(citer:end)];
        initialise_RGB_lines (citer);
        
        h_color_marker = [h_color_marker(1:citer-1,:); 0 0 0; h_color_marker(citer:end,:)];
        %delete(h_color_marker(citer-1,:))
        %delete(h_color_marker(citer+1,:))
        %initialise_RGB_markers (citer-1:citer+1);
        initialise_RGB_markers (citer);
        
        delete(h_color_vertices(citer-1,:))
        h_color_vertices = [h_color_vertices(1:citer-1,:); 0 0 0; h_color_vertices(citer:end,:)];
        %delete(h_color_vertices(citer-1:citer,:))
        initialise_RGB_connected_markerlines (citer-1:citer);

        h_color_nodes = [h_color_nodes(1:citer-1,:);{[],[],[]};h_color_nodes(citer:end,:)];
        initialise_RGB_node_vertices_positons (citer-1:citer+1);
              
        for iter = citer-1:citer
            uistack(h_color_marker(iter,:),'top')
        end  
        
        update_colorbar(1:no_RGB_levels,1:3)
    end

    function remove_line (citer)
        no_RGB_levels=no_RGB_levels-1;
        organise_colormap_modifier (point_on_cmap)
        
        delete(hline(citer))
        hline = [hline(1:citer-1) hline(citer+1:end)];

        delete(h_color_marker(citer,:))
        h_color_marker = [h_color_marker(1:citer-1,:); h_color_marker(citer+1:end,:)];

        %delete(h_color_vertices); h_color_vertices=[];
        %initialise_RGB_connected_markerlines (1:no_RGB_levels-1);
        delete(h_color_vertices(citer-1:citer,:));
        h_color_vertices = [h_color_vertices(1:citer-1,:); h_color_vertices(citer+1:end,:)];
        initialise_RGB_connected_markerlines (citer-1);
        
        h_color_nodes = [h_color_nodes(1:citer-1,:);h_color_nodes(citer+1:end,:)];
        %DODO=citer-(citer==(no_RGB_levels-1));%-(citer==(no_RGB_levels-1))
        %initialise_RGB_node_vertices_positons (citer-1:citer);
        initialise_RGB_node_vertices_positons (citer-1:citer+1-(citer==(no_RGB_levels)));

        %for iter = citer-1:(citer-(citer==(no_RGB_levels-1)));
        for iter = citer-1:(citer+1-(citer==(no_RGB_levels)));
            uistack(h_color_marker(iter,:),'top')
        end
        update_colorbar(1:no_RGB_levels,1:3)
        
        %fcn_radio_selection
        change_marker_moveable
   end



%- temporary helper variables for use during app use
%- NOTE: these variables do not need to change if cmap
%- ever changes
it1 = 0;
it2 = 0;
highlighted_marker = [];
IsMoveMarker = 0;
highlighted_line = [];
IsMoveLine = 0;
highlighted_linerange = 0;
highlighted_addline = [];
IsAddLine = 0;
highlighted_removeline = [];
IsRemoveLine = 0;
XPOSstore = -1;
curr_x=0;


    %--
    function initialise (varargin)
        
        if nargin<1
            set(h_color_adjuster,...
                'Color',gui_slider_axis_color)
            
            h_surface=surf(h_colorbar,repmat(cmap_range,length(cmap_range),1),...
                repmat(cmap_range',1,length(cmap_range)),...
                repmat(cmap_range,length(cmap_range),1));
            set(h_surface,'LineStyle','none')
            set(h_colorbar,'view',[0 90],'XColor',gui_fig_color,'YColor',gui_fig_color)
            colormap(h_colorbar,cmap)
            axis(h_colorbar,'off')
            set(hMain,'Units','Normalized')
        end
        
        organise_colormap_modifier(point_on_cmap);
        
        initialise_RGB_lines (1:no_RGB_levels,varargin{:});
        
        initialise_RGB_markers (1:no_RGB_levels,varargin{:});

        initialise_RGB_connected_markerlines (1:no_RGB_levels-1,varargin{:});
        
        initialise_RGB_node_vertices_positons (1:no_RGB_levels); % h_color_nodes
        
        for i=1:3
            uistack(h_color_marker(:,i),'top')
        end
        
        update_colorbar(1:no_RGB_levels,1:3)    
    end

    %--
    select_line_evt = @static_line;
    function initialise_RGB_lines (crange,varargin)
        if nargin < 2
            for iter=crange
                hline(iter) = annotation(hMain,'line',...
                    [point_on_fig(iter)  point_on_fig(iter)],[h_axes_ystart h_axes_ystart+h_axes_yend],...
                    'linewidth',3,'LineStyle','-','color',gui_slider_line_color);
                set(hline(iter),'ButtonDownFcn',@(hObject,eventdata)select_line_evt(hObject,eventdata,hline(iter)))
            end
        else
            for iter=crange
                set(hline(iter),'X',[point_on_fig(iter) point_on_fig(iter)],'Y', [h_axes_ystart h_axes_ystart+h_axes_yend])
            end
        end
    end



    %--
    select_marker_evt = @move_marker;
    function initialise_RGB_markers (crange,varargin)
        %posy = h_axes_ystart + cmap(point_on_cmap,:).*(h_axes_yrange);
        posy = h_axes_ystart + cmap(point_on_cmap,:).*(h_axes_yend);
        if nargin<2
            for i=crange
                for col=1:3
                    %[point_on_fig(i)-0.0125  posy(i,col)+0.025 0.025 0.025],...
                    h_color_marker(i,col) = annotation(hMain,'ellipse',...
                        [point_on_fig(i)-0.0125  posy(i,col)-0.0125 0.025 0.025],...
                        'FaceColor',mcolor{col},...
                        'Color',[0.4 0.4 0.4],...
                        'LineWidth',1.0);
                    set(h_color_marker(i,col),'ButtonDownFcn',@(hObject,eventdata)select_marker_evt(hObject,eventdata,h_color_marker(i,col)))
                end
            end
        else
            for i=crange
                for col=1:3
                    set(h_color_marker(i,col),'Position',[point_on_fig(i)-0.0125  posy(i,col)-0.0125 0.025 0.025])
                end
            end            
        end
    end


    %--
    function organise_colormap_modifier (set_point_on_cmap)
        if nargin>0
            point_on_cmap = set_point_on_cmap;
        else
            disp('what')
            temp = mod(bitcolor,no_RGB_levels-1);
            %point_on_cmap = arrayfun(@(x) min(1+(x-1).*floor(bitcolor/(no_RGB_levels-1)),bitcolor),1:no_RGB_levels);
            %point_on_cmap = cumsum(arrayfun(@(x) 1+(x>1)*((bitcolor-temp)/(no_RGB_levels-1)-(x>temp)),1:no_RGB_levels));
            point_on_cmap = cumsum(1+([1:no_RGB_levels]>1).*((bitcolor-temp)./(no_RGB_levels-1)-([1:no_RGB_levels]>temp)));
        end
        point_on_fig = arrayfun(@(x) h_axes_xstart+cmap_range(point_on_cmap(x))*(h_axes_xrange + h_axes_xstart),1:no_RGB_levels);
        diff_point_on_cmap = diff(point_on_cmap)+1; % includes start-end point
    end

    %--
    function initialise_RGB_connected_markerlines (crange, varargin)
        %point_on_cmap posy(i,col)+0.025
        %posy = h_axes_ystart + cmap(point_on_cmap,:).*(h_axes_yrange); 
        %posy = h_axes_ystart+cmap(point_on_cmap,:).*(h_axes_yrange+h_axes_ystart);
        if nargin < 2
            for col = 1:3
                for i=crange
                    p1 = get(h_color_marker(i,col),'Position');
                    p2 = get(h_color_marker(i+1,col),'Position');
                    h_color_vertices(i,col) = annotation (...
                        hMain,'line',...
                        'color',mcolor{col},...
                        'X',[point_on_fig(i) point_on_fig(i+1)],...
                        'Y',[p1(2) p2(2)]+0.0125,...
                        'linewidth',2);
                end
            end
        else
            for col = 1:3
                for i=crange
                    p1 = get(h_color_marker(i,col),'Position');
                    p2 = get(h_color_marker(i+1,col),'Position');
                    set(h_color_vertices(i,col),'X',[point_on_fig(i) point_on_fig(i+1)],'Y',[p1(2) p2(2)]+0.0125)
                end
            end            
        end
    end
   

    %--
    function initialise_RGB_node_vertices_positons (crange)
        for col = 1:3 % loop colors
            for i=crange
                switch i
                    case 1
                        h_color_nodes{1,col} = h_color_vertices(1,col);
                    case no_RGB_levels
                        h_color_nodes{end,col} = h_color_vertices(end,col);
                    otherwise
                        h_color_nodes{i,col} = [h_color_vertices(i-1,col),h_color_vertices(i,col)];
                end
            end
        end
    end


    %--
    function move_marker (~,~,hptr)
        if handle_fig==1 
            if (ishandle(handle_obj) && strcmp(get(handle_obj, 'type'), 'figure')) == 0
                warning(['original figure handle is missing. Either the figure was closed or the handle has been deleted somehow. ',...
                    'colormap_slider is not associated to a figure handle anymore. Not to worry, the program has been set to no handle mode']) 
                handle_fig = 0;
            end
        end
        [it1,it2] = find(h_color_marker==hptr);
        highlighted_marker=h_color_marker(it1,it2);%{a,b};
        curr_marker_pos = get(hptr,'Position');
        curr_x = curr_marker_pos(1);
    end
    function static_marker (~,~,~)
        IsMoveMarker = 0;
    end

    %--
    function move_line (~,~,hptr)
        %- get line handle, zero if lines are at edges 
        %- (i.e. cannot move these lines)
        [~,it1] = find(hline==hptr);
        if it1 < no_RGB_levels && it1 > 1
            highlighted_line = hline(it1);
            %- define min-max values slider can move to
            xmin = get(hline(it1-1),'X');
            xmax = get(hline(it1+1),'X');
            %- get the range the line can move upto (both + and -)
            highlighted_linerange = [xmin(1) xmax(1)];
            %- define marker details
            highlighted_marker=h_color_marker(it1,:);%{a,b};
        else
            highlighted_line = [];
        end
    end
    function static_line(~,~,~)
       IsMoveLine = 0; 
    end

    %-- motion for colorbar
    function mouse_motion_on_colorbar (mPos)
        Xpos = mPos(1);
        Ypos = mPos(2);
        ONCOLORMAP_AXES = (Xpos > h_colaxes_xstart && Xpos < h_colaxes_xend ...
            && Ypos > h_colaxes_ystart && Ypos < h_colaxes_yend);
        ONCOLORMAP_SLIDERS = (Xpos > h_axes_xstart && Xpos < h_axes_xend+h_axes_xstart ...
                && Ypos > h_axes_ystart && Ypos < h_axes_ystart+h_axes_yend);
        if ONCOLORMAP_AXES || ONCOLORMAP_SLIDERS
            set(hMain,'Pointer','crosshair')
        else
            set(hMain,'Pointer','arrow')
        end
        if ONCOLORMAP_AXES
           [~,cmap_iter] = user_to_colormap_value (Xpos,[2,no_RGB_levels-1]);
            mcol = strtrim(cellstr(num2str((floor(cmap(cmap_iter,:).*255+0.5))')));
            for i=1:3
                mcol{i} = [repmat(' ',1,3-length(mcol{i})) mcol{i}];
            end
            %repmat(' ',1,3-   strtrim(cellstr(num2str(s'))')
            set(h_color_value,'String',strcat('(',mcol{1},',',mcol{2},',',mcol{3},')'))
        else
            set(h_color_value,'String','');
        end
    end

    %-- mouse motion upon update maker
    function mouse_motion_update_marker (varargin)
        mouse_current_point = get(varargin{1},'CurrentPoint');
        mouse_motion_on_colorbar (mouse_current_point)
        if IsMoveMarker == 1 && ~isempty(highlighted_marker)
            set(highlighted_marker,'Position',...
                [curr_x,max(min(mouse_current_point(2),h_axes_yend+0.025),h_axes_ystart-0.0125),0.025,0.025])
            h=h_color_nodes{it1,it2};
            pos=get(h(1),'Y');
            pos_m = get(highlighted_marker,'position')+0.0125;
            if it1==1
                set(h(1),'Y',[pos_m(2),pos(2)])                              
            elseif it1==no_RGB_levels % inner nodes
                set(h(1),'Y',[pos(1),pos_m(2)])             
            else
                pos2 = get(h(2),'Y');
                set(h(1),'Y',[pos(1),pos_m(2)])
                set(h(2),'Y',[pos_m(2),pos2(2)])
            end
            update_colorbar(it1,it2);
        end
    end
    
    %- get discrete colormap value from continuous uider_defined range
    %- xpos - current xpos value based on normalised figure range
    function [new_xpos, iter_pos] = user_to_colormap_value (xpos, set_it)
        if nargin>1
            it_left = set_it(1);
            it_right = set_it(2);
        else
            it_left = it1;
            it_right = it1;
        end
        tempIter=find((minorgrid_on_figure_x - xpos)>0,1,'first');
        tempAdder = abs(minorgrid_on_figure_x(tempIter-1))<minorgrid_on_figure_x(tempIter);
        iter_pos = tempIter-tempAdder;
        iter_pos = iter_pos + (point_on_cmap(it_left-1)==iter_pos) - (point_on_cmap(it_right+1)==iter_pos);
        new_xpos = minorgrid_on_figure_x(iter_pos);
    end

    % mouse motion upon update line
    function mouse_motion_update_line (varargin)
        mouse_current_point = get(varargin{1},'CurrentPoint');
        mouse_motion_on_colorbar (mouse_current_point)
        %- modify line color for visual aid
%         if Xpos > h_axes_xstart && Xpos < h_axes_xend+h_axes_xstart ...
%             && Ypos > h_axes_ystart && Ypos < h_axes_ystart+h_axes_yend    
%                 
%                 %- set line visibility on and adjust
%                 [xpos_discrete,cmap_iter] = user_to_colormap_value (Xpos,[2,no_RGB_levels-1]);
%                 
%                 %- check if line already exists
%                 if isempty(find(ismember(point_on_cmap,cmap_iter),1))==1
%                     IsAddLine = 1;
%                     set(highlighted_addline,'Visible','on',...
%                         'X',[xpos_discrete xpos_discrete],...
%                         'color',gui_slider_newline_color)
%                 else
%                     set(highlighted_addline,'Visible','on',...
%                         'X',[xpos_discrete xpos_discrete],...
%                         'color',gui_slider_newline_error)
%                     IsAddLine = -1;
%                 end
%         else
        %- update line move
        if IsMoveLine == 1 && ~isempty(highlighted_line)
            %- get the range line can move, this is set so it cannot move
            % past other nearest lines (left and right) by default
            XPOS = min(max(mouse_current_point(1,1),highlighted_linerange(1)),highlighted_linerange(2));
            %- ...normalise pos to descretised colormap from this
            % continuous value in XPOS
            [XPOS,cmap_iter] = user_to_colormap_value (XPOS);
            point_on_cmap(it1) = cmap_iter;
            diff_point_on_cmap = diff(point_on_cmap)+1;
            if XPOSstore ~= XPOS
                XPOSstore = XPOS;
                set(highlighted_line,'X',XPOS*[1 1]); 
                marker_current_points = get(highlighted_marker,'Position');
                h=h_color_nodes(it1,:);
                for el=1:3 %- RGB colors...
                    %- change marker position
                    pos_m = marker_current_points{el}.*[0 1 1 1] + [XPOS-0.0125 0 0 0];
                    set(highlighted_marker(el),'Position',pos_m)
                    %- change adjoining line connector vertices (lhs and
                    %- rhs)
                    pos = get(h{el}(1),'X');
                    pos2 = get(h{el}(2),'X');
                    set(h{el}(1),'X',[pos(1) pos_m(1)+0.0125])
                    set(h{el}(2),'X',[pos_m(1)+0.0125 pos2(2)])
                end
                update_colorbar (it1,1:3)
            else
                
            end
        else
            %disp('not moving')
        end
    end

    %-- mouse motion add line feature
    function mouse_motion_update_addline (varargin)
        mouse_current_point = get(varargin{1},'CurrentPoint');
        mouse_motion_on_colorbar (mouse_current_point)
        Xpos=mouse_current_point(1);
        Ypos=mouse_current_point(2);
        if Xpos > h_axes_xstart && Xpos < h_axes_xend+h_axes_xstart ...
            && Ypos > h_axes_ystart && Ypos < h_axes_ystart+h_axes_yend    
                
                %- set line visibility on and adjust
                [xpos_discrete,cmap_iter] = user_to_colormap_value (Xpos,[2,no_RGB_levels-1]);
                
                %- check if line already exists
                if isempty(find(ismember(point_on_cmap,cmap_iter),1))==1
                    IsAddLine = 1;
                    set(highlighted_addline,'Visible','on',...
                        'X',[xpos_discrete xpos_discrete],...
                        'color',gui_slider_newline_color)
                else
                    set(highlighted_addline,'Visible','on',...
                        'X',[xpos_discrete xpos_discrete],...
                        'color',gui_slider_newline_error)
                    IsAddLine = -1;
                end
        else
            %- set line visibility off
            set(highlighted_addline,'Visible','off')
            IsAddLine = 0;
        end
    end

    %-- mouse motion add line feature
    function mouse_motion_update_removeline (varargin)
        mouse_current_point = get(varargin{1},'CurrentPoint');
        mouse_motion_on_colorbar (mouse_current_point)
        Xpos=mouse_current_point(1);
        Ypos=mouse_current_point(2);
        if Xpos > h_axes_xstart && Xpos < h_axes_xend+h_axes_xstart ...
            && Ypos > h_axes_ystart && Ypos < h_axes_ystart+h_axes_yend

                %- set line visibility on and adjust
                [xpos_discrete,cmap_iter] = user_to_colormap_value (Xpos,[2,no_RGB_levels-1]);
                
                %- check if line already exists to delete...
                if isempty(find(ismember(point_on_cmap,cmap_iter),1))==1
                    IsRemoveLine = 0;
                    set(highlighted_removeline,'Visible','on',...
                        'X',[xpos_discrete xpos_discrete],...
                        'color',gui_slider_removeline_color)
                else %- ... otherwise do nothing
                    IsRemoveLine = 1;
                    set(highlighted_removeline,'Visible','on',...
                        'X',[xpos_discrete xpos_discrete],...
                        'color',gui_slider_removeline_delthis)
                end
        else
            %- set line visibility off
            set(highlighted_removeline,'Visible','off')
            IsRemoveLine = 0;
        end        
    end


    %-- update colorbar from a single color to new values
    function update_colorbar (riter,rcol)%update_colorbar_single
        %posy = h_axes_ystart + cmap(point_on_cmap,:).*(h_axes_yend);
        %[point_on_fig(i)-0.0125  posy(i,col)-0.0125 0.025 0.025],...

        for xiter=riter
            for yiter=rcol
                pos_m = get(h_color_marker(xiter,yiter),'position');
                m = (pos_m(2)+0.0125-h_axes_ystart) /(h_axes_yend); %/(h_axes_yrange)
                if xiter >  1
                    cmap(point_on_cmap(xiter-1):point_on_cmap(xiter),yiter) =...
                        linspace(cmap(point_on_cmap(xiter-1),yiter),m,diff_point_on_cmap(xiter-1));
                end
                if xiter < no_RGB_levels
                    cmap(point_on_cmap(xiter):point_on_cmap(xiter+1),yiter) =...
                        linspace(m,cmap(point_on_cmap(xiter+1),yiter),diff_point_on_cmap(xiter));         
                end
            end
        end
        
        colormap(h_colorbar,cmap)
        % update figure/axes handle colorbar
        if handle_fig == 1
            colormap(handle_obj,cmap)    
        end
        
    end


    %-- mouse event on marker move
    function mouse_hold_down_marker (varargin)
        mouse_selectionType = get(varargin{1}, 'selectionType');
        if strcmp(mouse_selectionType, 'normal')
            IsMoveMarker = 1;
        end
    end
    function mouse_let_go_marker (varargin)
        mouse_selectionType = get(varargin{1}, 'selectionType');
        if (strcmp(mouse_selectionType, 'normal'))
            IsMoveMarker = 0;
            highlighted_marker = [];
        end        
    end

    %-- mouse event on line move
    function mouse_hold_down_line (varargin)
        mouse_selectionType = get(varargin{1}, 'selectionType');
        if strcmp(mouse_selectionType, 'normal')
            IsMoveLine = 1;
        end
    end
    function mouse_let_go_line (varargin)
        mouse_selectionType = get(varargin{1}, 'selectionType');
        if (strcmp(mouse_selectionType, 'normal'))
            IsMoveLine = 0;
            highlighted_line = [];
        end        
    end

    %-- mouse event on user line add
    function mouse_hold_down_addline (varargin)
        mouse_selectionType = get(varargin{1}, 'selectionType');
        if strcmp(mouse_selectionType, 'normal')
            %IsAddLine = 2; %- temp add
        end
    end
    function mouse_let_go_addline (varargin)
        mouse_selectionType = get(varargin{1}, 'selectionType');
        if (strcmp(mouse_selectionType, 'normal'))
            if IsAddLine == 1
                xpos_fig = get(highlighted_addline,'x'); xpos_fig = xpos_fig(1);
                [~,cmap_iter] = user_to_colormap_value (xpos_fig,[2,no_RGB_levels-1]);
                iter=find((point_on_cmap - cmap_iter)>0,1,'first');
                point_on_cmap = [point_on_cmap(1:iter-1) cmap_iter point_on_cmap(iter:end)];
                add_line (iter);
            elseif IsAddLine == -1
                warning('Can''t put new RGB line set here, seat already taken!')
            end
        end        
    end

    %-- mouse event on user line add
    function mouse_hold_down_removeline (varargin)
        mouse_selectionType = get(varargin{1}, 'selectionType');
        if strcmp(mouse_selectionType, 'normal')

        end
    end
    function mouse_let_go_removeline (varargin)
        mouse_selectionType = get(varargin{1}, 'selectionType');
        if (strcmp(mouse_selectionType, 'normal'))
            if IsRemoveLine == 1
                xpos_fig = get(highlighted_removeline,'x'); xpos_fig = xpos_fig(1);
                [~,cmap_iter] = user_to_colormap_value (xpos_fig,[2,no_RGB_levels-1]);
                %- find match
                iter=find(point_on_cmap == cmap_iter,1);
                % remove value from 
                point_on_cmap = [point_on_cmap(1:iter-1) point_on_cmap(iter+1:end)];
                remove_line (iter);
            end
        end        
    end




%% --- define figure window properties
hMain = figure(...
    'Units','Pixels',...
    'PaperUnits',get(0,'defaultfigurePaperUnits'),...
    'IntegerHandle','off',...
    'InvertHardcopy',get(0,'defaultfigureInvertHardcopy'),...
    'Name','WoW colormap',...
    'NumberTitle','off',...
    'PaperPosition',get(0,'defaultfigurePaperPosition'),...
    'PaperSize',get(0,'defaultfigurePaperSize'),...
    'PaperType',get(0,'defaultfigurePaperType'),...
    'Position',[38 28 640 630],...
    'HandleVisibility','callback',...
    'Tag','sysslider_fig',...
    'WindowButtonMotionFcn',@mouse_motion_update_marker,...
    'WindowButtonDownFcn',@mouse_hold_down_marker,...
    'WindowButtonUpFcn',@mouse_let_go_marker,...
    'DeleteFcn',@ClearData,...
    'UserData',[],...
    'Visible','on',...
    'resize','off',...
    'color',gui_fig_color);

%% ----
h_colorbar = axes(...
    'Parent',hMain,...
    'Position',[h_colaxes_xstart h_colaxes_ystart h_colaxes_xwidth h_colaxes_ywidth],...
    'CameraPosition',[0.5 0.5 9.16025403784439],...
    'CameraPositionMode',get(0,'defaultaxesCameraPositionMode'),...
    'Color',get(0,'defaultaxesColor'),...
    'ColorOrder',get(0,'defaultaxesColorOrder'),...
    'FontName',get(0,'defaultaxesFontName'),...
    'FontSize',get(0,'defaultaxesFontSize'),...
    'LooseInset',[0.0567146509183546 0.0398395126424734 0.0414453218249514 0.0271633040744137],...
    'ZColor',get(0,'defaultaxesZColor'),...
    'Xtick',[],...
    'Ytick',[],...
    'box','off',...
    'view',[0 90]);

h_color_value = annotation(hMain, 'TextBox',...
    [h_axes_xstart+h_axes_xend-0.23 0.78 0.23 0.04],...
    'String','',...
    'EdgeColor','none',...
    'HorizontalAlignment','right',...
    'FontSize',16);

h_color_adjuster = annotation(hMain,'rectangle',...
    [h_axes_xstart h_axes_ystart h_axes_xend h_axes_yend],...
    'color',[0.5 0.5 0.5],...
    'FaceColor',[1 1 1]);

%- PANEL: slider options
h_slider_options_panel = uipanel(hMain, 'Title','colormap editor tools', ...
    'Units','normalized',...
    'Position',[h_axes_xstart h_axes_yend+0.1850 0.3 0.2],...
    'BorderType','Line',...
    'HighlightColor',gui_fig_color,...
    'backgroundcolor',gui_fig_color);

%- Moveable slider objects (radio-buttons)
%- radio button 1: move markers [default]
%- radio button 2: move lines (along with markers)
%- radio button 3: add lines (with new set of markers)
%- radio button 4: remove lines (and removing parallel markers)
h_radioselection = uibuttongroup('Parent',h_slider_options_panel,...
                  'Visible','on',...
                  'Position',[0 0 0.85 0.9]);
tempF = fieldnames(get(h_radioselection));
set(h_radioselection,...
    tempF{strncmp('SelectionChange',tempF,15)},...
    @fcn_radio_selection)

radio_options = {h_radioselection,...
    'Units','normalized',...
	'Style', 'radiobutton',...
    'Value',    0};
h_radiomain(1) = uicontrol(radio_options{:},...
    'Position', [0.1, 0.8, 0.8, 0.15],...
    'String',   'Move RGB marker',...
    'Value',    1,...
    'Tag',  'moveMarker');
h_radiomain(2) = uicontrol(radio_options{:},...
    'Position', [0.1, 0.6, 0.8, 0.15],...
    'String',   'Shift RGB line',...
    'Tag',  'moveLine');
h_radiomain(3) = uicontrol(radio_options{:},...
    'Position', [0.1, 0.4, 0.8, 0.15],...
    'String',   'Add line',...
    'Tag',  'addLine');
h_radiomain(4) = uicontrol(radio_options{:},...
    'Position', [0.1, 0.2, 0.8, 0.15],...
    'String',   'Remove line',...
    'Tag',  'removeLine');

    function fcn_radio_selection(varargin)
        rPos = find(cell2mat(get(h_radiomain,'Value')),1);
        select_line_evt = @static_line;
        select_marker_evt = @static_marker;
        switch rPos
            case 1 %- NORMAL_MODE marker move (default)
                %MODE_normal;
                set(hMain,...
                    'WindowButtonMotionFcn',@mouse_motion_update_marker,...
                    'WindowButtonDownFcn',@mouse_hold_down_marker,...
                    'WindowButtonUpFcn',@mouse_let_go_marker)
                select_marker_evt = @move_marker;
            case 2 %- ADJUST LINE ON COLORMAP 
                %MODE_line_move;
                set(hMain,...
                    'WindowButtonMotionFcn',@mouse_motion_update_line,...
                    'WindowButtonDownFcn',@mouse_hold_down_line,...
                    'WindowButtonUpFcn',@mouse_let_go_line)
                select_line_evt = @move_line;
            case 3 %- ADD LINE ON COLORMAP
                set(hMain,...
                    'WindowButtonMotionFcn',@mouse_motion_update_addline,...
                    'WindowButtonDownFcn',@mouse_hold_down_addline,...
                    'WindowButtonUpFcn',@mouse_let_go_addline)
                %- create temporary line
                highlighted_addline = annotation(hMain,'line',...
                    [0.1  0.1],[h_axes_ystart h_axes_ystart+h_axes_yend],...
                    'linewidth',3,'LineStyle','-','color',gui_slider_newline_color,...
                    'Visible','off');
            case 4 %- REMOVE LINE ON COLORMAP
                set(hMain,...
                    'WindowButtonMotionFcn',@mouse_motion_update_removeline,...
                    'WindowButtonDownFcn',@mouse_hold_down_removeline,...
                    'WindowButtonUpFcn',@mouse_let_go_removeline)
                highlighted_removeline = annotation(hMain,'line',...
                    [0.1  0.1],[h_axes_ystart h_axes_ystart+h_axes_yend],...
                    'linewidth',3,'LineStyle','-','color',gui_slider_removeline_color,...
                    'Visible','off');
            otherwise
                % this should not meet by design.
                % the following error is there for completion and if you
                % decide to edit anything and something goes wrong with the
                % radio buttons
                error('Error in buttongroup with handle h_radioselection')
        end
        change_line_moveable;
        change_marker_moveable;
    end

    %- some Marker functions...
    function change_marker_moveable
        for i=1:no_RGB_levels
            for col=1:3
                set(h_color_marker(i,col),'ButtonDownFcn',@(hObject,eventdata)select_marker_evt(hObject,eventdata,h_color_marker(i,col)))
            end
        end 
    end

    %- some line functions...
    function change_line_moveable
        for iter=1:no_RGB_levels
            set(hline(iter),'ButtonDownFcn',@(hObject,eventdata)select_line_evt(hObject,eventdata,hline(iter)))
        end 
    end


% -- default proeprties for buttons
properties_button_config = {...
    'Parent',hMain,...
    'Units','normalized',...
    'FontName',get(0,'defaultuicontrolFontName'),...
    'FontSize',get(0,'defaultuicontrolFontSize'),...
    };

%-- save and load parameters
h_save_colormap = uicontrol(...
    properties_button_config{:},...
    'Callback',@save_colormap,...
    'Position',[0.3 0.91 0.2 0.05],...
    'String','Save color map');

h_load_colormap = uicontrol(...
    properties_button_config{:},...
    'Callback',@load_colormap,...
    'Position',[0.3 0.85 0.2 0.05],...
    'String','Load color map');

    function save_colormap (varargin)
        [file_icolmap, pathname_icolmap] = uiputfile(...
            {'*.m', 'program files (*.m)';...
            '*.mat','MAT-files (*.mat)'},...
            'Save colormap as the following name...',...
            pwd);
        
        if file_icolmap ~= 0
%             slidermove (0)
            file_icolmap_split = strsplit(file_icolmap,'.');
            
%             file_islider_name = file_islider(1:pos_fs-1);
%             file_islider_ext = file_islider(pos_fs+1:end);
            if strcmp(file_icolmap_split{2},'m')
                fid_syssli = fopen(strcat(pathname_icolmap,file_icolmap),'w');
                fprintf(fid_syssli, 'function map = %s (n)\n', file_icolmap_split{1});
                fprintf(fid_syssli, '\nif nargin < 1\n'); 
                fprintf(fid_syssli, '\tn = size(get(gcf,''Colormap''),1);\n'); 
                fprintf(fid_syssli, 'end\n\n'); 
                fprintf(fid_syssli, 'values = [\n'); 
                for c = 1:bitcolor
                    fprintf(fid_syssli,'\t%.6d,%.6d,%.6d\n',cmap(c,1),cmap(c,2),cmap(c,3));
                end
                fprintf(fid_syssli, '\t];\n\n'); 
                fprintf(fid_syssli, 'P = size(values,1);\n'); 
                fprintf(fid_syssli, 'map = interp1(1:size(values,1), values, linspace(1,P,n), ''linear'');'); 
                check=fclose(fid_syssli);
                disp('Saved colormap...')
            elseif strcmp(file_icolmap_split{2},'mat')
                 save(strcat(pathname_icolmap,file_icolmap),'cmap')
%                 save(strcat(pathname_islider,file_islider),'params')
%             else
%                 set(handles.disperr,'String','SAVE PARAMETERS: File is either ''*.m'' or ''*.mat'' file. ')
                disp('Saved colormap...')
            end
        end
        
    end

    function load_colormap (varargin)
        [file_icolmap, pathname_icolmap] = uigetfile(...
            {'*.m;*.mat','MATLAB Files (*.m,*.mat)'},'Upload parameters',pwd);
        if file_icolmap ~= 0
            file_icolmap_split = strsplit(file_icolmap,'.');
            if strcmp(file_icolmap_split{2},'m')
                strcat(pathname_icolmap,file_icolmap)
                pathCell = regexp(path, pathsep, 'split');
                fileLocation = strcat(pathname_icolmap,file_icolmap);
                if ispc  
                    onPath = any(strcmpi(pathname_icolmap, pathCell));
                else
                    onPath = any(strcmp(pathname_icolmap, pathCell));
                end
                if onPath
                    disp('hdbf')
                    feval()
                else
                    try               
                        addpath(pathname_icolmap)
                        cmap = feval(file_icolmap_split{1});
                        bitcolor = max(size(cmap));
                        rmpath(pathname_icolmap)
                        colorbar_discretizer(cmap)
                        initialise('reset');
                    catch
                        rmpath(pathname_icolmap)
                    end
                end

                %cmap = feval(strcat(pathname_icolmap,file_icolmap));                
                %initialise('reset');
            elseif strcmp(file_icolmap_split{2},'mat')
                temp=load(strcat(pathname_icolmap,file_icolmap),'cmap');
                cmap = temp.cmap;
                clear temp
                colorbar_discretizer(cmap)
                initialise('reset');
            end
        end
        disp('Sucessfully loaded colormap...')
    end


    function ClearData (varargin)
        clear highlighted_marker it1 it2 highlighted_line 
        disp('close...')
    end

initialise;


end