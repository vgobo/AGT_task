
function result = AGT_DBS_Record_V2(params)
addpath(genpath('C:\Users\pdcmdc_user\Documents\GitHub\AGT_TASK\matlib'))
addpath(genpath('C:\Users\pdcmdc_user\Documents\GitHub\AGT_TASK\SensorDAQ'))
addpath(genpath('C:\toolbox\Psychtoolbox'))
addpath(genpath('C:\toolbox\Psychtoolbox\PsychBasic\MatlabWindowsFilesR2007a'))

% Aug 2022 - Modification to enable recording from DBS system during task performance
% Main changes are to 
...1. Add jitter before display of choice stimulus (reward/effort levels)
...2. Add jitter prior to display of squeeze hand requirement (left or right) (and have ...
... added same time to wait after rejecting offer so timings remain balanced.

...3. Add in event signals to allow synchronisation with LFP recording, including photodiode (not done yet)




% Dec 2021 (clh) - alter display of options to reduce confusion for
 % patients, in particular:
 % 1. Bigger Yes/No font
 % 2. Display word Right or left for hand squeeze when tree jumps
 % 3. Put box around tree when it jumps

% April 2021 (clh) - refresh of expt code, including deleting now reduntant
% parts etc, and changing block and trial numbers to 5x5 for 4 blocks, with
% reduced number of practice trials. 

% 1. History lesson. This script has undergone adaptations over time - in its original form
% (Bonelle 2013, Chong 2015) a staircase design was utilised, and effort levels
% included a supra-threshold level(110%). This was subsequently
% rationalised (e.g. Le Heron 2018x2) to a 6x6 rewardxeffort framework,
% evenly sampled (in pseudorandomised order) across 5 blocks (following on
% from a practice block), with reward levels 1,3,6,9,12 and 15 apples and
% effort levels 0.1,0.24,0.38,0.52, 0.66 and 0.8 of maximal squeeze. Time was equated across 
% all trials (such that accepting or rejecting an offer does not influence
% the time to reach the next offer. 
% In this current version, the 6x6 framework is reduced to 5x5, and expt
% blocks from 5 to 4 (meaning 180 trials reduces to 100 trials). As
% previously the core outcome variables remain:
% 1) Choice (accept/reject as a function of reward and effort)
% 2) Decision time
% 3) Motor squeeze dynamics including overshoot ('vigour')

% Note also some versions of this task now use a 5x5 design, but do not
% require squeezes on every choice, instead people make a selection of
% squeezes based on their choices, at the end of the expt. 

% Previously responses have only been required on 75% of accepted trials -
% given reduced block size this has been removed from the current code ie
% if you accept an offer, 100% of the time you will have to squeeze. 

% As previously, response side is random.

% This version  uses Vernier dynamometers rather than biopac ones ('squeezy'),
% and the code has been adapted accordingly - most notably with a call to
% forceDataVernier, a function provided by Deirdre Robertson (Ireland) who
% had earlier adapted it for this purpose. 

% The basis of this code, and many of the background functions called, are
% written by Sanjay Manohar.

% The basic structure and main functions employed in the experiment is:

% 1. Define key expt settings and variables
% 2. Begin expt (result = RunExperimentFR2_TC( @doTrial, ex, params,
% @blockfn))
% 3. Calibration (6 trials, 3 per hand, to determine Maximal voluntary
% contraction (MVC)
% 4. Practice squeezing to required force level (with each hand)
% 5. Main experiment - the practice block (ie practicing decision making)
% is actually coded in the same format as the main expt blocks. 

% Key functions utilised (there are others behind the scenes)
% drawTree - draws apple tree on screen; drawCalibAndFlip - presents force
% bars on screen during calibration trials; blockfn - function that
% controls each block during main experiment; runSingleTrialAndProcess;
% doTrial - runs each trial within the block; waitForForceData & forceDataVernier - used
% whenever interacting with the dynamometers

%% Force-reward task
clc
clear

%running a test python task to initialize the port because the MATLAB initialization does not work 
%system('python C:\Users\pdcmdc_user\Documents\GitHub\AGT_TASK\trigger_initialization.py')

%Automatic Detection of Trigger Box
[~,res] = system('mode');
clc 
if strfind(res, 'COM') == 20 % idx of the word 'COM' if trigger box is plugged in 
    ex.SendEvents = 1;
    disp('Trigger Box is plugged in. ')
else
    ex.SendEvents = 0;
    disp('Trigger Box is not plugged in. ')
    trigger_end = input('WOuld you like to continue without the Trigger Box? (Y/N) ', 's');
    if trigger_end == 'Y' || trigger_end == 'y'
    elseif trigger_end == 'N' || trigger_end == 'n'
        error('User chose to exit the task to plug in Trigger Box. ')
    else
        error('Invalid input. Please enter either "Y" or "N" (case-insensitive).')
    end
end

subject = input('Enter the name of the subject: ','s');

ex.type               = 'AGT for UCL';
%% SETUP
ex.skipScreenCheck    = 1;             % leave this selected otherwise won't run as psychtoolbox checks refresh rate of computer in very precise way
ex.displayNumber      = 1;             % for multiple monitors
% Enable unified mode of KbName, so KbName accepts identical key names on all operating systems:
KbName('UnifyKeyNames');
ex.ESCAPE = KbName('escape'); % key to exit experiment
%% STRUCTURE
ex.blockLen           = 25;% 5x5 matrix
ex.blocks             = 5; % 5 blocks of 25. First block is practice and will be shorter
ex.blocktype          = 1; % all blocks same

ex.trialVariables.hand      = [1 2]; %  right/left hand - randomised

ex.applesInStake      = [1 3 6 9 12];                % number of apples
ex.ForceLevel         = [0.1 0.275 0.45 0.625 0.80]; % Percentage of MVC [10 24 38 52 66 80]

ex.maxTimeToWait      = 30;  % Time that a participant has to accept/reject 
ex.ResponseThreshold  = 0.1; % Percent MVC needed to accept/reject

ex.timeBeforeChoice   = 0;   % Time after options appear, before "Yes/No" appears
ex.choiceOnScreen     = 1.5; % How long to display response (yes or no)(after choice is made) before moving onto next phase

ex.responseDuration   = 5;   % Time allowed to obtain required force on Yes trials
ex.delayAfterResponse = 0;   % Time after response period ends, and before reward appears
ex.rewardDuration     = 1.5; % Time from when reward appears, until screen blanks
ex.delayAfterEndofTrial = 0; % Time after screen blanks
ex.minimumAcceptableSqueezeTime = 1000;  % this has units of SAMPLES. How many samples need to be above the yellow line? ***This may need to be checked on any given computer to ensure equal timing

%Pseudorandomised effort and reward levels - including practice block.  
% There are 100 trials + at this stage 25 trials in the practice session.
ex.array_effort = [3,2,2,5,1,5,1,4,4,3,3,1,5,1,5,1,5,2,4,2,4,2,4,3,3,...
                   2,5,2,1,4,5,1,1,2,3,5,5,3,2,5,4,3,3,4,3,4,1,2,1,4,3,2,3,...
                   3,1,1,4,5,3,5,4,2,2,4,4,5,1,1,5,1,2,2,3,4,5,1,4,1,1,3,3,...
                   1,5,2,5,1,2,4,5,4,4,2,5,3,5,2,2,4,3,3,3,1,1,4,2,1,4,4,2,...
                   5,3,5,4,5,3,2,1,3,2,3,2,1,5,4,5];
               
               
ex.array_reward = [3,4,2,1,5,2,4,4,2,5,1,1,5,2,4,3,3,1,5,3,3,5,1,2,4,...
                   4,2,2,1,4,1,3,5,3,3,4,5,2,5,3,2,4,5,1,1,5,2,1,4,3,5,3,3,...
                   4,3,5,3,4,1,2,5,5,4,4,2,1,1,4,3,2,2,1,2,1,5,4,1,2,3,4,3,...
                   1,5,2,1,5,1,5,4,2,3,4,2,5,3,3,5,4,1,2,5,4,1,4,1,3,3,1,4,...
                   3,1,5,2,1,4,2,2,2,3,3,5,5,4,5,2];

jit= [];
for i=1:7
    jit=[jit randperm(20)./20]; %Equally sampled from 0.1 to 1.0 secs, repeated 7 times               
end
ex.jitter=jit; %Can use this vector for jitter prior to stim presentation and squeeze. 
% these need to be global. 
global   MVC  ChoiceYes ChoiceYesResp  trialIndex  totalReward 
% MVC is calculated in the first trial. So these values are used for trial 1 
MVC           = [5 5]; % bar max forces for calibration, Left and Right
trialIndex    = 0;     % this is used to select from the precalculated array. 
                       % (starts after the 6 practice trials)
ChoiceYes     = 0; % keep track of how many Yes choices have occurred in whole expt
ChoiceYesResp = 0; % keep track of how many Squeezes were made in whole expt (this variable is not impt for this version, as 100% of yes choices require a squeeze)

%% DISPLAY
ex.bgColour     = [0 0 0];         % background
ex.fgColour     = [255 255 255];   % text colour, white
ex.fgColour2    = [0 255 0];
ex.silver       = [176 196 172];
ex.brown        = [160 82 45];     % else try 139 69 19
ex.yellow       = [255 255 0];
ex.size_text    = 36;              % size of text
ex.calibISI     = 5;               % Inter Stimulus Interval
ex.useSqueezy   = 0;               % whether or not to use the squeezy devices - remains at zero as using Vernier dynamometers
ex.useEyelink   = 0;
ex.showForceBars= 1;
ex.forceBarPos  = [300 150];       % location of force bars on Screen, in pixels; Original was [300 150]
ex.forceBarWidth= 50;              % width of force bars, in px
ex.forceColour  = [255 0 0];       % bar colour for force, red
ex.forceScale   = 200;             % scale of size of force bars (pixels); Original ws 200
ex.barmaxforce  = 1.0;             % Maximum % MVC to be displayed on bar
ex.barminforce  = 0.52;            % Minimum % MVC to be displayed on bar
ex.extraWidth   = 20;              % How much wider is the force-level indicator than the bar (px).

ex.AppleImages = {'tree.jpg', '1apple.jpg', '3apple.jpg', '6apple.jpg', '9apple.jpg', '12apple.jpg'}; 

ex.RIGHT_BAR=-1; ex.LEFT_BAR=1;    % enum of displaysymbols

% Additional setup for using Vernier equipment
%FIACHRA: FakeSecondChannel is used if only one hand dynamometer is curently
% in use
ex.useVernier = 1;
ex.fakeSecondChannel = 0;
%FIACHRA: This will be used if we have no dynamometers at all. For demo and testing purposes only!!! 
ex.useAllFakeData = 0   ;
ex.MP_SAMPLE_RATE = 1000;   
HideCursor;

%%%%%%%%%%%% RUN EXPERIMENT %%%%%%%%%%%%%
if ~exist('params','var') 
    params=struct(); 
else % restore globals from previous experiment?
    if isfield(params, 'MVC')
        MVC = params.MVC;
    end
    if isfield(params, 'data') 
        trialIndex  = params.data(end).trialIndex;
        totalReward = params.data(end).totalReward;
    end
end
%result = RunExperimentFR2_TC( @doTrial, ex, params, @blockfn,subject);
result = RunExperimentFR2_TC( @doTrial, ex, params, @blockfn);
result.MVC = MVC; % record this global value in results

%% INITIALIZE EVENT MARKERS AND PD ??? 



end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% STIMULI 
function drawTree( scr, ex, location, stake,force, height, doAppleText, otherText, doFlip)   
% Generic merged function to draw tree, apples, rungs and force level
% location = -1 for left, 0 for centre, 1 for right
% stake  = 0 for no apples, or 1-5 for stake levels
% force  = level index 1-5
% height = current squeeze, relative to MVC.
% if doAppleText, then write the stake below the centre of screen
% if not, then write the string in otherText below the centre of screen.
% if doFlip, then the screen is flipped at the end of the function
BP = ex.forceBarPos;        % bar position
x0 = scr.centre(1);
y0 = scr.centre(2);         % where to place the tree?
x0 = x0 + location * BP(1); % translate whole tree
W  = ex.forceBarWidth;      % bar width
S  = ex.forceScale;         % vertical distance between rungs
height = max(0,min(1.5,height));

Screen('FillRect', scr.w, ex.brown,  [x0-W/2 y0-BP(2) x0+W/2 y0+BP(2)]); % trunk
% if stake = 0, then use apple image 1, which is just a tree.
% if stake = 1, then use apple image 2 etc.
myimgfile = ex.AppleImages{stake+1};  
ima=imread(myimgfile, 'jpg');   
Screen('PutImage', scr.w, ima,[ (x0-3*W) (y0+BP(2)-ex.ForceLevel(5)*S-6*W) (x0+3*W) (y0+BP(2)-ex.ForceLevel(5)*S) ]);
if stake>0 % draw apples according to stake level
    apples = ex.applesInStake( stake );
    if doAppleText   % text for how many apples
        formatstring = '%d apple';
        if stake>1, formatstring=[formatstring 's']; end % add plural
        drawTextCentred( scr, sprintf(formatstring ,apples), ex.fgColour, scr.centre + [0 300]);
    end
end

for i=1:length(ex.ForceLevel) % draw 5 rungs of ladder at each ForceLevel
  Screen('Drawlines',scr.w,[ -W/2  W/2 ; BP(2)-ex.ForceLevel(i)*S BP(2)-ex.ForceLevel(i)*S ], 5, ex.silver, [x0 y0], 0);
end
% draw wider line for current force level
Screen(  'Drawlines',scr.w,[ -W/2-ex.extraWidth W/2+ex.extraWidth ; BP(2)-force*S BP(2)-force*S ], 7, ex.yellow, [x0 y0], 0);

% now draw the momentary force height
if height<force
    Screen('FillRect', scr.w, ex.forceColour, [x0-W/2 y0+BP(2)-height*S x0+W/2 y0+BP(2)]);
elseif height>=force
    Screen('FillRect', scr.w, ex.yellow, [x0-W/2 y0+BP(2)-height*S x0+W/2 y0+BP(2)]);
end

if ~doAppleText && ~isempty(otherText)%
    if location <0 % left hand
        drawTextCentred( scr, 'SQUEEZE WITH LEFT HAND', ex.forceColour, scr.centre + [-300 200]);
    elseif location >0
        drawTextCentred( scr, 'SQUEEZE WITH RIGHT HAND', ex.forceColour, scr.centre + [300 200]);
    end
end
if doFlip
    Screen('Flip',scr.w);
end
end

function drawCalibAndFlip(scr,ex,symbol,colour,colourlevel, height,el,tr,TB)  %% draw calibration bars on right and left
% draw just a box, with force in it.
% called every frame of the calibration trials.
% the colourlevel is the colour of the target bar. 
% for the first 2 calibration trials, this is the background colour.
height = max(0,min(1.5,height));
x0     = scr.centre(1);
y0     = scr.centre(2);
FC     = ex.forceColour;
W      = ex.forceBarWidth;
BP     = ex.forceBarPos;
S      = ex.forceScale;
A      = -BP(1);
linelevel = ex.ForceLevel(5);
switch symbol
    case ex.RIGHT_BAR
        Screen('Drawlines',scr.w,[ A-W-W/8  A+W/8 ; BP(2)-linelevel*S BP(2)-linelevel*S ], 7, colourlevel, [x0 y0], 0);
        Screen('FrameRect', scr.w, colour, [x0-W-BP(1) y0-BP(2) x0-BP(1) y0+BP(2)], 4);
        Screen('FillRect', scr.w, FC, [x0-BP(1)-W y0+BP(2)-height*S x0-BP(1) y0+BP(2)]); % red bar
        
    case ex.LEFT_BAR
        Screen('Drawlines',scr.w,[ BP(1)-W/8 BP(1)+W+W/8 ; BP(2)-linelevel*S BP(2)-linelevel*S ], 7, colourlevel, [x0 y0], 0);
        Screen('FrameRect', scr.w, colour, [x0+BP(1) y0-BP(2) x0+BP(1)+W y0+BP(2)], 4);
        Screen('FillRect', scr.w, FC, [x0+BP(1) y0+BP(2)-height*S x0+BP(1)+W y0+BP(2)]);
end
drawTextCentred( scr, 'RESPOND NOW', ex.forceColour, scr.centre + [0 200]);

Screen('Flip',scr.w)

end
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Start of block:
% this also controls calibraton and practice at the start of the experiment
function blockfn(scr, el, ex, tr,TB)
global  totalReward  ChoiceYes ChoiceYesResp trialIndex

if (tr.block==0) % on the first block, display the calibration.
    % the calibration trials themselves are run with "block=0"
    % The experiment starts with CALIBRATION with comprises 6 calib and 12 practice
    if isfield(ex,'MVC')
        return; 
    end % don't calibrate if already done previously
    for calibration = 1:6    % 6 calibration trials
        tr.hand = 1+mod(calibration-1,2); % alternate left and right hands
        tr.calibrIndex = calibration; % pass the calibration trial number to the trial function
        res{calibration} = runSingleTrialAndProcess(scr,el,ex,tr, @doTrial,-1,1,TB); % run CALIBRATION trial (with block = -1)
        calibrationValues(calibration) = res{calibration}.maximumForce; % save the max force on each calibration trial
    end % progress to next calibration trial
    global MVC
    MVC(1) = max(calibrationValues(1:2:end));
    MVC(2) = max(calibrationValues(2:2:end));
    tr = rmfield(tr, 'calibrIndex'); % remove the calibration index so
    % that doTrial knows to move on to the practice.
    for practice = 7:16
        tr.hand = 1+mod(practice-1,2); % alternate left and right hands
        tr.practiceIndex = practice;
        % pass the calibration trial number to the trial function
        res{practice} = runSingleTrialAndProcess(scr,el,ex,tr, @doTrial,0,1,TB); % run PRACTICE trial (block = 0)
        %practiceValues(practice) = res{practice}.maximumForce; % save the max force on each calibration trial
    end % progress to next calibration trial
elseif tr.block==1 % starting first block of main experiment
    ChoiceYes = 0; % initialise proportion of accept choices
    ChoiceYesResp = 0; % and how often the subject actually had to squeeze
    trialIndex =0;
    while(~KbCheck) 
        WaitSecs(0.1); 
    end
else % starting a new block of the main experiment
    drawTextCentred(scr, 'End of block', ex.fgColour);
    % summarise winnings in the block just completed
    drawTextCentred (scr, sprintf('You have collected %d apples',totalReward), ex.fgColour, scr.centre + [0,150]);
    Screen('Flip',scr.w);
    trialIndex =0; % SGM: I still can't figure out why this is set to zero every block, yet the trial sequence appears to run correctly
    while(~KbCheck) 
        WaitSecs(0.1) 
    end % wait for a key to be pressed before starting
end
totalReward = 0; % start each block with zero total reward

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

end
%% For each trial:

function tr=doTrial(scr, el, ex, tr,TB)
% scr = screen information
% el  = eyelink information
% ex  = general experiment parameters
% tr  = trial-specific parameters
x0     = scr.centre(1);
y0     = scr.centre(2);
tr.startSqueezyAcquisition = GetSecs;
global  MVC trialIndex ChoiceYes ChoiceYesResp totalReward SkipTrial
CALIBRATING = tr.block == -1; % calibration trials have block number "-1"
PRACTICE    = tr.block == 0;  % practice trials have block number "0"
pa = combineStruct(ex, tr);   % get parameters for this trial

% tr=logevent(scr,ex,el,tr,'TrialStart',TB);  % Log events
    %this PD event holds for every fixation during practice, and flashes at
    %start of practice tree trial (but not presented during 'Lets Practice')
if CALIBRATING
    %%%%%%%%%%%%%%%%%%%%%%%%%%%%
    % CALIBRATION
    calib = tr.calibrIndex;    % this should be 1 to 6
    symbol = (pa.hand==1)*pa.LEFT_BAR + (pa.hand==2)*pa.RIGHT_BAR;
    if calib ==1 || calib ==2  % for first 2 calib, instruct press as strongly as you can
        drawTextCentred(scr, 'Squeeze as strongly as you can!', ex.fgColour);
        Screen('Flip',scr.w,[],1);
        tr=logevent(scr,ex,el,tr,'fixation',TB);
        tr=waitOrBreak(pa,tr,1);
        fbfunc = @(f) drawCalibAndFlip(scr,ex,symbol,ex.fgColour,ex.bgColour, f(pa.hand)/4,el,tr,TB );      
        [data, k, TLA]  = waitForForceData(ex,tr.startSqueezyAcquisition, 6, inf, fbfunc,scr,el,tr,TB);
        tr.maximumForce = max(data(:,pa.hand));
        tr=waitOrBreak(pa,tr,ex.delayAfterResponse); % blank Screen after response
        Screen('Flip', scr.w);
        MVC(pa.hand) = tr.maximumForce; % update MVC from these squeezes for using in next phase of calibration
    elseif calib == 3 || calib ==4   % On the next calib cycle - now display a box with a target line - may need to adjust this for individual dynamometers
        drawTextCentred(scr, 'Go above the yellow line!', ex.fgColour);
        Screen('Flip',scr.w,[],1);
        tr=logevent(scr,ex,el,tr,'fixation',TB);
        tr=waitOrBreak(pa,tr,1);
        fbfunc = @(f) drawCalibAndFlip(scr,ex,symbol,ex.fgColour,ex.yellow, f(pa.hand)/MVC(pa.hand) );
        [data, k, TLA]  = waitForForceData(ex,tr.startSqueezyAcquisition, 5, inf, fbfunc,scr,el,tr,TB);
        tr.maximumForce = max(data(:,pa.hand));
        MVC(pa.hand) = tr.maximumForce;
        Screen('Flip', scr.w);
    elseif calib == 5 || calib ==6
        drawTextCentred(scr, 'Go above the yellow line!', ex.fgColour);
        Screen('Flip',scr.w,[],1);
        tr=logevent(scr,ex,el,tr,'fixation',TB);
        tr=waitOrBreak(pa,tr,1);
        fbfunc = @(f) drawCalibAndFlip(scr,ex,symbol,ex.fgColour,ex.yellow, f(pa.hand)/MVC(pa.hand) );
        [data, k, TLA]  = waitForForceData(ex,tr.startSqueezyAcquisition, 5, inf, fbfunc,scr,el,tr,TB);
        tr.maximumForce = max(data(:,pa.hand));
        MVC(pa.hand) = tr.maximumForce;
        if calib == 6
            drawTextCentred(scr, 'Get ready to practice', ex.fgColour);
            Screen('Flip',scr.w,[],1);
            tr=logevent(scr,ex,el,tr,'fixation',TB);
            while(~KbCheck) 
                WaitSecs(0.1); 
            end
        end
        Screen('Flip', scr.w);
    end
    tr.record1=data(:,1); tr.record2=data(:,2);   % store all force data
elseif PRACTICE 
    %%%%%%%%%%%%%%%%%%%%%
    % PRACTICE - this is practicing squeezing to the required level, not
    % practicing making decisions about force and reward
    practice = tr.practiceIndex - 7; % 0 to 9 ( ignore first 6 which are calibration )
        
    % first 2 trials should have force level 1, then next 2 should have
    % force level 2 etc.
    tr.effort = ex.ForceLevel( 1 + floor(practice/2) ); % so this will be [1 1 2 2 etc]
                
    sideLR = (pa.hand==1)*pa.LEFT_BAR + (pa.hand==2)*pa.RIGHT_BAR; % chooose left arrow for hand==1
        
    % wait for squeeze
    fbfunc = @(f) drawTree(scr, ex, sideLR, 0, tr.effort, f(pa.hand)/MVC(pa.hand), false, 'RESPOND NOW', true );
    
    [data, k, TLA]  = waitForForceData(ex,tr.startSqueezyAcquisition, ex.responseDuration ,inf,fbfunc,scr,el,tr,TB);
    %(pa.responseDuration+pa.rewardDuration+pa.delayAfterEndofTrial)

    
    activeHandData = data(:,pa.hand);
    tr.maximumForce = max(activeHandData);
    tr.maximumTime  = find(activeHandData==tr.maximumForce,1); % units are samples
    
    tr.prac1=data(:,1); tr.prac2=data(:,2);   % store all force data (but where does it go??)
    
    tr.success = sum(activeHandData >= tr.effort*MVC(pa.hand)) >= 23; % *** Need to CHECK THIS BASED ON SAMPLE RATE *** - aim for 1 second above target
    
    %Can check this by looking at length of tr.prac1 (ie how many samples
    %in the 5 second period
    if tr.success %
        drawTextCentred(scr, 'Well done!', [0 255 0]);
    else
        drawTextCentred(scr, 'Hold for longer', [255 0 0]);
    end
    Screen('Flip',scr.w,[],1);
    tr=logevent(scr,ex,el,tr,'startreward',TB);
    tr=waitOrBreak(pa,tr,2);
    tr=logevent(scr,ex,el,tr,'endreward',TB);
    
    %%%% CHECK KEYPRESSES
    [keyisdown,secs,keycode] = KbCheck; % check for real key
    if keycode(27)  
        EXIT=1; 
    end         % check for ESCAPE
    
    Screen('Flip',scr.w);

    tr=waitOrBreak(pa,tr,ex.delayAfterResponse);
    tr.data1=data(:,1); tr.data2=data(:,2);   % store all force data
    tr.R=1;     % pa.R_NEEDS_REPEATING_LATER to repeat the trial
    
    if practice==9
        drawTextCentred(scr, 'Let us gather some apples!', ex.fgColour);
        Screen('Flip',scr.w,[],1);
        tr=logevent(scr,ex,el,tr,'fixation',TB);
        while(~KbCheck) 
            WaitSecs(0.1); 
        end
    end
    
    %%%%%%%%%%%%%%%%%%%%%%
    
elseif ~CALIBRATING && ~PRACTICE 
    %%%%%%%%%%%%%%%%%%%%%%%%%
    % MAIN EXPERIMENT TRIALS - although note that the first block of this
    % is for Practice. 
    
    % get the next effort/stake combination from the predetermined list
    if trialIndex==0
        tr.exptStartTime=GetSecs; % record start of expt which is NOW!
    end
    trialIndex = trialIndex+1; 
    tr.trialIndex = trialIndex; % overwrite the output trial index with the global serial trial index 
             
    tr.effort = ex.ForceLevel(   ex.array_effort(trialIndex + 25*(tr.block-1)));
    tr.n      = ex.array_reward(trialIndex + 25*(tr.block-1)); % n is stake index (1-5)
    tr.stake  = ex.applesInStake( tr.n ); % look up stake value (in apples), based on stake 'level' (1-5)
    
    % INSERT Cross-hair and JITTER HERE *************************
    Screen('Filloval',scr.w, [ex.silver],[x0-20 y0-20 x0+20 y0+20]);
    Screen('Flip',scr.w); %
    WaitSecs(1+ex.jitter(trialIndex + 25*(tr.block-1))); %pause for variable time before displaying choice stimulus.
    
    % draw tree with effort and stake in centre of screen, for choice.
    drawTree(scr,ex,0,tr.n , tr.effort, 0, true, [], true);
    
    fbfunc = @(f) drawTree(scr,ex,0,tr.n , tr.effort, 0, true, [], false);
    
    %tr=logevent(scr,ex,el,tr,'startStim'); % if there is an issue with logging startStim and startChoice, delete startStim log event
    WaitSecs(pa.timeBeforeChoice); % And note that this is set to zero so stimulus and Yes/No options appear at same time. 
    % draw again with 'yes/no'
    drawTree(scr,ex,0,tr.n , tr.effort, 0, true, [], false); 
    drawTextCentred(scr, 'Yes', ex.fgColour, scr.centre +[-300 200])
    drawTextCentred(scr, 'No', ex.fgColour, scr.centre + [300 200])
    Screen('Flip',scr.w,[],1);
    
    % Needs to know time of last acquisition, in order to de-queue buffer.
        
   %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% 
   % Wait for subject to make yes or no choice (with left or right hand
   % respectively)
   [data, k, TLA]  = waitForForceData(ex,tr.startSqueezyAcquisition, ex.maxTimeToWait, ex.ResponseThreshold*MVC,fbfunc,scr,el,tr,TB);
   %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

    Yestrial = find( any( bsxfun(@ge, data , ex.ResponseThreshold*MVC),1) );
    %now, yestrial is 2 when left sqeuuze and 1 for rt but empty or has 2 elements  if something went wrong
    Yestrial=Yestrial-1; %now 1 is left and 0 is right
    
    %%%%%%%% NO TRIAL %%%%%%%%
    if Yestrial==0  % If participants Reject offer
        
        drawTextCentred(scr, 'No', ex.forceColour, scr.centre +[300 200])
        Screen('Flip', scr.w,[],1);
        WaitSecs(ex.choiceOnScreen);
        Screen('Flip', scr.w);

        drawTextCentred(scr, 'No response required', ex.fgColour, scr.centre +[0 0])
        Screen('Flip', scr.w,[],1);
        tr=logevent(scr,ex,el,tr,'endNotrial',TB);
        WaitSecs(ex.responseDuration+1.5+ex.jitter(trialIndex + 25*(tr.block-1))); % +/- add avg jitter time for acceptance to the waiting time here
        Screen('Flip', scr.w);
        
        drawTextCentred( scr, sprintf('Total in basket: %d',totalReward), pa.fgColour, scr.centre);
        Screen('Flip',scr.w,[],1);
        
        tr=logevent(scr,ex,el,tr,'startreward',TB);
        WaitSecs(pa.rewardDuration);
        tr=logevent(scr,ex,el,tr,'endreward',TB);
        Screen('Flip', scr.w);
        WaitSecs(pa.delayAfterEndofTrial)
        
        %%%%%%%%% YES TRIAL %%%%%%%%
    elseif Yestrial==1 
        
        ChoiceYes = ChoiceYes + 1;
        drawTextCentred(scr, 'Yes', ex.fgColour2, scr.centre +[-300 200])
        Screen('Flip', scr.w,[],1);
        WaitSecs(ex.choiceOnScreen);
        Screen('Flip', scr.w);
        
        %%%%%%%%%%%%%%%% Response period %%%%%%%%%%%%%%%%
        % Previously every 4 'yes' trials, did not have to squeeze - but also
        % didn't receive reward, which led to some complaints/confusion from
        % participants and theoretically also introduces a 'risk of having
        % to respond' element to the task which we would ideally avoid. At
        % this stage, instead of completely recoding,just change ratio so
        % always have to respond...
        
        % INSERT 'Get Ready to Respond' and JITTER HERE *******************
        drawTextCentred(scr, 'Get Ready to Respond', ex.fgColour, scr.centre +[0 0])
        Screen('Flip', scr.w,[],1);
        tr=logevent(scr,ex,el,tr,'GetReady',TB);
        WaitSecs(1.5 + ex.jitter(trialIndex + 25*(tr.block-1))); %pause for variable time before displaying choice stimulus.
        


        sideLR = (pa.hand==1)*pa.LEFT_BAR + (pa.hand==2)*pa.RIGHT_BAR; % chooose left arrow for hand==1
        % was drawResponseFlip, then drawResponseNowFlip for function
        fbfunc = @(f) drawTree(scr,ex,sideLR,tr.n,tr.effort,  f(pa.hand)/MVC(pa.hand), false, 'RESPOND NOW', true);
        [data, k, TLA]  = waitForForceData(ex, TLA, ex.responseDuration, inf , fbfunc,scr,el,tr,TB);
        tr.maximumForce = max(data(:,pa.hand));
        tr.maximumTime =  find(data(:,pa.hand)==tr.maximumForce,1); % units are SAMPLES
        tr.MVC          = MVC;
        tr.data1=data(:,1); tr.data2=data(:,2);   % store all force data

        %%%% CHECK KEYPRESSES
        [keyisdown,secs,keycode] = KbCheck; % check for real key
        if keycode(27)  
        EXIT=1;  
        end         % check for ESCAPE

        %%%% POLL squeezes from MP150
        Screen('Flip',scr.w);

        WaitSecs(ex.delayAfterResponse);
        %%%% Display Reward
        % ~23 Hz sampling, so stay above for 1s want > 23 samples
        if pa.hand == 1
            forcedata = tr.data1;
        else             
            forcedata = tr.data2;
        end
        tr.timeAboveTarget = length(find(forcedata >= tr.effort*MVC(pa.hand)));
        if length(find(forcedata >= tr.effort*MVC(pa.hand))) >= 23     
            % Recorded trial length is 5s squeeze, and need to stay above
            % for 1s = NEED TO CHECK THIS ON EACH MACHINE
            tr.reward = tr.stake;
        else
            tr.reward = 0;
        end


        totalReward = totalReward + tr.reward;
        drawTextCentred( scr, sprintf('Apples gathered: %d',tr.reward), pa.fgColour, scr.centre + [0,-100] );
        drawTextCentred( scr, sprintf('Total in basket: %d',totalReward), pa.fgColour, scr.centre + [0,100]);
        Screen('Flip',scr.w,[],1);

        tr=logevent(scr,ex,el,tr,'startreward',TB);
        WaitSecs(pa.rewardDuration);
        tr=logevent(scr,ex,el,tr,'endreward',TB);
        Screen('Flip', scr.w);
        WaitSecs(pa.delayAfterEndofTrial)
        
        tr.Yestrial    = Yestrial;
        tr.R = 1; % you can set it to pa.R_NEEDS_REPEATING_LATER to repeat the trial 
    end
        
end
if tr.R == pa.R_INCOMPLETE
    tr.R = 1; % trial went OK - so on to next trial


end
tr.totalReward = totalReward; % store in results
%tr=logevent(scr,ex,el,tr,'TrialEnd',TB);

%%%%%%%%%%%%% end of trial

end
function tr = waitOrBreak(ex, tr, waitsecs)
% wait for time "waitsecs"
% or exit if esape is pressed.
t    = GetSecs;   
EXIT = 0;
prevkey = false;
while GetSecs<t+waitsecs && ~EXIT
    WaitSecs(0.010); % check keyboard every 10 ms
    [~,~,k]=KbCheck;
    if ~prevkey && k(ex.ESCAPE)  % if escape goes down,
        EXIT = 1;
    end
    prevkey = any(k); % store last keyboard state
end
if EXIT, tr.R = ex.R_ESCAPE; 
end
end

