function B=sq(varargin)
% shortcyt to squeeze
% but also squeeze second dimension into first if only two dimensions
if isrow(varargin{1})
  varargin{1}=varargin{1}';
end
B=squeeze(varargin{:});