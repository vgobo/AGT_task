EC.TrialStart = 1; %right before first fixation presented

EC.fixation = 2; %centered instructional text at beginning of blocks 
% (not present for dots before each apple gathering)
EC.startStim = 3; %tree presentation before choice
% not being used
EC.startchoice = 4; %when yes/no presented
EC.endchoice = 5; %when yes/no decided
%EC.DecisionAccept = 5; 
    %accept indicated having a startresponse + endresponse afterward
EC.endNotrial = 6; %just before 'No Response Required' appears
EC.GetReady = 7;

EC.startresponse = 8; %sandwiched between start/end choice for real trials
EC.endresponse = 9; %when squeeze for choice actually occurs

EC.startreward = 10;
EC.endreward = 11;
EC.TrialEnd = 12;
