function result = RunExperimentFR2_TC(doTrial, ex, params, blockStart)
% the varoab;e "subject" was removed 2024-03-29 in the input for this function
% Eventually "subject" will be added. 
% The body of the experiment: RunExperiment (@doTrial, ex, params [, @blockStart])
% (c) Sanjay Manohar 2008
%
% What It Does:
% ------------
% 1) Create screen (type 'help prepareScreen' for details)
%
% 2) Initialise eyelink (if ex.useEyelink==1), recording default eye
%    position information to a date-numbered file. (if useEyelink==2 then
%    use a dummy eyelink setup)
%
% 3) Combine information from 'ex' and 'params' structures. Params is
%    either interpreted as values that override those of ex, or alternatively
%    if params is the result from a previous experiment, then simply continue
%    the previous experiment.
%    If not continuing a previous experiment, create trial structure
%    (type help createTrials) using parameters in ex.
%
% 4) Iteratively call the given trial function: doTrial(scr, el, ex, trial)
%    Parameters sent: screen structure, eyelink structure,
%      experiment parameters structure, and trial parameters structure
%
% 5) Handles eyelink trial, calibration, drift correction, and abort logic.
%
% 6) Handles keypresses
%      'R'    repeat trial now
%      'D'    drift correct
%      'C'    tracker setup screen
%      'F1'   allow keyboard input to modift experiment
%      escape exit block and exit experiment.
%    The key result should be passed
%    back from doTrial in the return structure as trial.key, and trial.R
%    should return a status (R_ERROR terminates block).
%
% 7) Handles errors: saves all data in 'errordump.mat', cleans screen and
%    shuts down eyelink; also attempts to upload EDF file to current
%    directory. Also, data is saved at every block-end, in LastExperiment.dat
%
% NOTE:
%  1) ex.R_ERROR (any number) and ex.useEyelink (true/false) must be defined.
%  2) doTrial must be a function handle (passed using @) with the
%     parameters as described in 4 above
%
% functions:
%
% doTrial:          user-supplied function of the form
%                   trialResult = doTrial(scr, el, ex, trial)
% params:           Either - additional experimental parameters which
%                   override those in 'ex', or 'result' returned from
%                   a previous RunExperiment.
%                   set a field 'overrideParameters' if you want to
%                   automatically override any parameters set in the
%                   experiment program, otherwise you will be asked.
%
% ex:
%  practiceTrials   = number of practice trials
%  blocks           = number of blocks, or alternatively an array of
%                     integers specifying the block types for each block to
%                     run. Default = 1
%  blockLen         = number of trials per block
%  blockVariables.varName1  = [value1, value2, value3]
%  trialVariables.varName2  = [value4, value5]
%  useEyelink       = whether to use eyelink
%  useScreen        = whether to use the PsychToolbox Screen command
%  useSqueezy       = initialise squeezy device. default initialises to
%                     500Hz, 2 channels
%  MP_SAMPLE_RATE   = sample rate for the squeezy - Hz
%
%  R_NEEDS_REPEATING
%  R_ERROR          = arbitrary constants given as results in tr.R
%  R_ESCAPE
%
% blockStart:       user supplied function of the form
%                   blockStart (scr, el, ex, trial), where the trial
%                   supplied is the first trial of the block. use this to
%                   write a display needed at the start of a block.
%
%
% result:
%  file             = EDF file name for eyelink data (hopefully transferred
%                     into local working directory at end of experiment)
%  trials(block,trial) = trial parameters structure - the specific
%                     parameters created by createTrials, and sent
%                     sequentially to each doTrial.
%  params           = The experimental parameters, combined
%  data(block,trial)= The results of each trial, as returned by doTrial.
%                     Once you have discarded unwanted trials/reordered the
%                     trials for analysis, you can use
%                     transpIndex(result.data) to access the values as
%                     matrices.
%  practiceResult(i)= results returned from doTrial for the practice
%                     trials.
%  last (1x2 double)= last block and trial that was successfully completed;
%                     this is the point to continue from if 'result' is
%                     used as the 'params' input to RunTrials.
%  date             = date/time string of start of experiment.

%ex.subname =input('Enter subject name: ', 's');

% setup parameters

% values of responseType, supplied by doTrial.
% send these values in tr.R to indicate the outcome of each trial
ex.R_ERROR        = -99;            % trial was an error; leave it and do nothing
ex.R_NEEDS_REPEATING = -97;         % error: rerun trial immediately after
ex.R_NEEDS_REPEATING_LATER = -95;   % error: rerun trial at end of block
ex.R_ESCAPE       = -98;            % escape was pressed - exit immediately
ex.R_INCOMPLETE   = -96;            % trial didn't complete as expected
ex.R_UNSPECIFIED  = -94;            % experiment didn't provide a return value
EventCodeDefinitions;

last = [1 1];                       % block and trial to start at
if(exist('params','var'))           % if user specified a set of experimental
    p=params;                       % parameters in the input parameters,
    fnames=fieldnames(p);           % override parameters from the original
    for x=[1:size(fnames)]         % with those from the input structure
        if isfield(ex,fnames{x}) 
            if ~equals(p.(fnames{x}),ex.(fnames{x}))
                if(isfield(p,'overrideParameters')) % if 'overrideParameters' is set, then use that value
                    override=p.overrideParameters;
                    if(override)        % overwrite all parameters if 'overrideParameters' is specified
                        warning(['Using "' fnames{x} '" = "' p.(fnames{x}) '" from passed parameters.']);
                    else
                        warning(['Using "' fnames{x} '" = "' ex.(fnames{x}) '" from experiment program.']);
                    end
                else                    % otherwise ask specifically for each parameter
                    override=(input(['Override "' fnames{x} '": "' p.(fnames{x}) ...
                        '" instead of "' ex.(fnames{x}) '" (1/0) ?'] ));
                end
            end
        end
        ex=setfield(ex, fnames{x}, getfield(p, fnames{x}));
    end
    if isfield(params, 'last')  last=params.last; end;      % go straight to the last-executed trial
    if isfield(params,'data')   results=params.data; end;   % keep results of old trials
    if isfield(params,'trials') trials=params.trials; end;  % keep old trial structure and randomisation
    if isfield(params,'edfFiles')
        result.edfFiles=params.edfFiles;  % keep a list of EDF files used in previous runs
    else
        result.edfFiles={};
    end
    if isfield(params,'startTimes')       % keep a list of times that each run begins
        result.startTimes=params.startTimes;
    else
        result.startTimes={};
    end
    usingoldresults=1;
else 
    usingoldresults=0; 
end

if ~isfield(ex,'useEyelink') 
    ex.useEyelink=0;
end % default No Eyelink
if ~isfield(ex,'useScreen') 
    ex.useScreen=1;
end    % default Yes Screen
if ~isfield(ex,'useSqueezy') 
    ex.useSqueezy=0; 
end  % default No Squeezy
if ex.useEyelink 
    ex.useScreen=1;end             % can't have eyelink without screen
if ~ex.useScreen
    scr=0;end
if ~ex.useEyelink  
    el=0;
end
if(~exist('result','var')) 
    result.startTimes={};
end
if(~isfield(ex,'blocks')) 
    warning('Assuming 1 block only'); 
    ex.blocks=1;
end
result.startTimes   = {result.startTimes{:}, datestr(now,31)}; % store time of experiment start

%%%%%%%%%%% CREATE TRIALS %%%%%%%%%%%%%%%%%
if exist('trials')~=1,  trials = createTrials(ex); end; 
%2024-01-24
%There were intermittent errors from line 179. It turns out there were
%other creatTrials.m under matlib. JK, Sandy disabled those createTrials.m
%under matlib by naming them z_createTrials.m and zz_createTrials.m. The
%errors were from those z_createTrials.m and zz_createTrials.m (which are
%now deactivated and no longer runs)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

e=[]; % this carries any errors
try
    if ex.useScreen
        scr=prepareScreen(ex);         % initialise screen (scr struct)
        ex.screenSize=scr.ssz;
        InitializeTriggerBoxIOPort;
        


    end

    if ex.useSqueezy                   % initialise squeezy device
        ex.mplib = 'mpdev'; mpdir='.';
        if ~isfield(ex, 'MP_SAMPLE_RATE') ex.MP_SAMPLE_RATE=500;end
        x=loadlibrary([mpdir '/mpdev.dll'],[mpdir '/mpdev.h']);
        [retval, sn] = calllib(ex.mplib,'connectMPDev',101,11,'auto');
        if ~strcmp(retval,'MPSUCCESS')
            fprintf('for eyelink use IP 100.1.1.2; for MP150 use IP 169.254.111.111\n');
            error('could not initialise MP150: %s', retval);
        end
        calllib(ex.mplib, 'setSampleRate', 1000/ex.MP_SAMPLE_RATE); % ms between samples
        calllib(ex.mplib, 'setAcqChannels', int32([1 1 0 0 0 0 0 0 0 0 0 0 0 0 0 0 ]));  % which of 16 channels?
    end

    datestring=datestr(now,30);
    namebase=datestring([5:8, 10:13]); % base filename = date

    result.trials = trials;     % save trial structure in output
    result.params = ex;         % save experimental parameters in output
    fatal_error   = 0;

    %call the blockstart routine before the practice as well
    x0=scr.centre(1); y0=scr.centre(2);

    if ~ex.useScreen
        screen(scr.w, 'FillRect',ex.bgColour, scr.sszrect);
        %         myimgfile = 'InstructPreCalib.png';
        %         ima=imread(myimgfile, 'png');
        %         Screen('PutImage', scr.w, ima, [x0-340 y0-200 x0+340 y0+200]);
        drawTextCentred(scr, 'Get ready to start', ex.fgColour);
        screen('Flip', scr.w);

    else
        disp('Start of experiment - press a key');
        %tr = logevent(scr,ex,el,tr,'StartTask',TB); %removed tr= since no trial occurs
    end
    KbWait;
    % JK commented out
%     if exist('blockStart')    % call the blockStart method if supplied
%         kcode = 1; while any(kcode) [z z kcode]=KbCheck; end;
%         FlushEvents '';
%         trials(1,1).block=0;% let the block start routine know that htis is practice block
%         blockStart(scr,el,ex,trials(1,1),TB);
%     end;

    % Practice trials%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
    if isfield(ex,'practiceTrials') & prod(last)==1
        prac=createTrials(ex);
        if ex.useScreen
            drawTextCentred(scr, 'Practice trials', ex.fgColour);
            screen('Flip', scr.w);
        end;
        KbWait;
        for i=1:ex.practiceTrials
            %tr = runSingleTrialAndProcess(scr, el, ex, trials(1+floor(i/ex.blockLen),1+mod(i,ex.blockLen)),doTrial,0,i);
            tr = runSingleTrialAndProcess(scr, el, ex, trials(1,i),doTrial,0,i,TB);

            if(exist('results')==1)  % to append previous struct, ensure all the trials have the same data fields
                [results tr]=ensureStructsAssignable(results,tr);
            else results=[]; % (first trial)
            end;
            results = [results tr];  % then append
            if(tr.R==ex.R_ERROR | tr.R==ex.R_ESCAPE) fatal_error=1; break; end;
            result.practiceResult=results;

        end
    end;
    save result 


    %%%%%%%%%%%%%%%%% Main blocks and trials %%%%%%%%%%%%%%%%%
    % press a key to start the experiment


    if length(ex.blocks)==1, bnum=last(1):ex.blocks;
    else bnum = ex.blocks(last(1):end);
    end;                  % continue from last block
    for b=last(1):ex.blocks
        if exist('blockStart')    % call the blockStart method if supplied
            kcode = 1; while any(kcode) [z z kcode]=KbCheck; end;
            FlushEvents '';
            trials(b,1).block=b;
            blockStart(scr,el,ex,trials(b,1));
        end;
        repeatLater = []; % trials to repeat at end of block
        for t=1:ex.blockLen
            if(b==last(1) & t<last(2)) continue; end; % skip through trials already done
            %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% Run single trial
            tr=runSingleTrialAndProcess(scr,el,ex,trials(b,t),doTrial,b,t,TB);
            %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
            if(exist('results')==1)  % to append previous struct, ensure all the trials have the same data fields
                [results tr]=ensureStructsAssignable(results,tr);
            else results=[]; % (first trial)
            end;
            results = [results tr];  % then append
            if(tr.R==ex.R_ERROR | tr.R==ex.R_ESCAPE) fatal_error=1; break; end;
            if(isfield(ex,'R_NEEDS_REPEATING_LATER') && tr.R==ex.R_NEEDS_REPEATING_LATER)
                repeatLater=[repeatLater, t];
                fprintf('Blk %d Trial %d will be repeated at end\n',b,t);
            end;
            result.data   = results;      % store the results on the output
            result.last   = [b,t];        % keep track of what the last complete trial is
            % write the data to disc in a temporary file after every trial!
            % this allows data to be recovered in from this file after a fatal crash
            save 'LastExperiment' result
        end; %end of block
        % repeat-later trials... keep going until they don't need repeating.
        % add them to the end of the data, but put in the appropriate trial
        % index for where it would have been in the sequence.
        t=1;while (~fatal_error) && (t<=length(repeatLater))
            tr=runSingleTrialAndProcess(scr,el,ex,trials(b,repeatLater(t)),doTrial,b,repeatLater(t),TB);
            tr.trialIndex=repeatLater(t);   % make the trial index the same as it should have been
            tr.isRepeated=1;                % new flag to signify repeated trials
            [results tr]=ensureStructsAssignable(results,tr);
            results = [results tr];
            if(tr.R==ex.R_ERROR | tr.R==ex.R_ESCAPE) fatal_error=1; break; end;
            % allow the trial to repeated more than once
            if(tr.R==ex.R_NEEDS_REPEATING_LATER) repeatLater=[repeatLater, repeatLater(t)]; end;
            result.data   = results;
            save 'LastExperiment' result
            t=t+1;
        end
        % at the end each block (or when quit), save all trials with the full filename
        
        %mkdir(['C:\Users\pdcmdc_user\Desktop\OCD-Project-Data\' subject '\' char(datetime('now','Format','yyyy-MM-dd')) '\AGT\'])
        mkdir(['C:\Users\pdcmdc_user\Desktop\AGT Results\' char(datetime('now','Format','yyyy-MM-dd')) '\AGT\'])
        save(['C:\Users\pdcmdc_user\Desktop\AGT Results\' char(datetime('now','Format','yyyy-MM-dd')) '\AGT\' namebase '.mat'], 'result');
        %save(['C:\Users\pdcmdc_user\Desktop\OCD-Project-Data\' subject '\' char(datetime('now','Format','yyyy-MM-dd')) '\AGT\' namebase '.mat'], 'result');
        %save(['C:\Users\u245527\Box\Percept for Parkinson''s Disease (PD)\Data\AGT\' namebase '.mat'], 'result');
        if ex.useScreen && ~exist('blockStart')
            drawTextCentred(scr, 'End of block', ex.fgColour);
            screen('Flip', scr.w);
            KbWait;                             % wait for keypress after each block
        end;
        [z z kcode]=KbCheck;
        if kcode(27) | fatal_error  break;end;
    end;
    %%%%%%%%%%%%%  end of experiment %%%%%%%%%%%%%%%%%
catch                       % in case of an error
    e=lasterror;            % display error message
    fprintf('Error : %s\n',...
        e.message);
    for(i=1:length(e.stack))
        disp(e.stack(i));
        save 'errordump';
        if exist('results','var')
            result.data=results;% and still give back the data so far
        end;
    end
end
if ex.SendEvents
    IOPort('Write', TB, uint8(EC.('TrialEnd')), 0);
end
% Screen('DrawDots', scr.w, [dotXpos dotYpos], dotSizePix, dotColorWhite, [], 2);
Screen('DrawDots', scr.w, [dotXpos dotYpos], 10, dotColorWhite, [], 2);
Screen('Flip', scr.w,[],1);
pause(.1);
Screen('DrawDots', scr.w, [dotXpos dotYpos], 10, dotColorBlack, [], 2);
% Screen('DrawDots', scr.w, [dotXpos dotYpos], dotSizePix, dotColorBlack, [], 2);
Screen('Flip', scr.w,[],1);

if(ex.useScreen)
    Screen closeall;      % restore screen
end

if ex.useSqueezy        % close squeezy device
    calllib(ex.mplib, 'disconnectMPDev');
    unloadlibrary('mpdev');
    fprintf('disconnecting MP150\n');
end
FlushEvents '';
ShowCursor;             % show the mouse cursor again

% rethrow errors? if enabled, this will require any user code after the
% experiment to catch the error if finalisation is required. this allows
% debugging directly into the location of the problem.
if(0)
    if(~isempty(e)) rethrow(e); end;
end

%%%%%%%%% EXIT HERE %%%%%%%%%





function allowinput(scr,ex)
% this allows the user to type at the keyboard and invoke commands.
screen closeall
%screen('OpenWindow', scr.w, ex.bgColour, [0 0 100,100]);
disp('type "return" to return to experiment, or "dbquit" to end expt');
keyboard();
%Screen('OpenWindow', scr.w, ex.bgColour, [0 0 scr.ssz]);


