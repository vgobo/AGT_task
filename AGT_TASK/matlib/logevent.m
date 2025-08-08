function tr=logevent(scr,ex, el, tr, event,TB)
% tr = LogEvent ( ex, el, tr, eventName )
% sets tr.(eventName) to the current time
% and sends the message to the eyelink screen and EDF file.
EventCodeDefinitions;
    dotSizePix = 50;
    fixSizePix = 35;
    dotColorBlack = [0 0 0];
    dotColorGray = [40 40 40];
    dotColorWhite = [255 255 255];
    [screenXpixels, screenYpixels] = Screen('WindowSize', scr.w);
    dotXpos = screenXpixels - dotSizePix*1.5;
    dotYpos = screenYpixels - dotSizePix*1.5;


    tr.(event)=GetSecs();
if(ex.useEyelink)
    eyelink('message', 'B %d T %d : %s', tr.block, tr.trialIndex, event);
    eyelink('command', ['record_status_message ' event]);
end
if ex.SendEvents
    IOPort('Write', TB, uint8(EC.(event)), 0);
end
Screen('DrawDots', scr.w, [dotXpos dotYpos], dotSizePix, dotColorWhite, [], 2);
Screen('Flip', scr.w,[],1);
pause(.1);
Screen('DrawDots', scr.w, [dotXpos dotYpos], dotSizePix, dotColorBlack, [], 2);
Screen('Flip', scr.w,[],1);
end