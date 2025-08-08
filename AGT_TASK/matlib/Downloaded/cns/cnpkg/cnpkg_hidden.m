classdef cnpkg_hidden < cnpkg_computed
methods (Static)

% Hidden layer type.  Used to define an 'X' layer that is neither input nor output.

%-----------------------------------------------------------------------------------------------------------------------

function f = CNSFields

f.znw = {'lz', 'type', 'weight'};   % Pointer to the weights used to generate the next level from this level.
f.zn  = {'lz', 'type', 'computed'}; % Pointer to the next level.

end

%-----------------------------------------------------------------------------------------------------------------------

end
end