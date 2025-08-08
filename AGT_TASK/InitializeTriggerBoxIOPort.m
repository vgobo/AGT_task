try
% PHOTODIODE
% DRAW PHOTODIODE SPOT
% Done in Try Catch so that if TB not plugged in, TB variable will not
% exist and no events will be sent, no PhotoDiode pulses
    if ex.SendEvents
        TB = IOPort('OpenSerialPort', 'COM3');
    else
        TB=[];
    end
    dotSizePix = 50;
    fixSizePix = 35;
    dotColorBlack = [0 0 0];
    dotColorGray = [40 40 40];
    dotColorWhite = [255 255 255];
    [screenXpixels, screenYpixels] = Screen('WindowSize', scr.w);
    dotXpos = screenXpixels - dotSizePix*1.5;
    dotYpos = screenYpixels - dotSizePix*1.5;

if ex.SendEvents
    IOPort('Write', TB, uint8(EC.('TrialStart')), 0);
end
Screen('DrawDots', scr.w, [dotXpos dotYpos], dotSizePix, dotColorWhite, [], 2);
Screen('Flip', scr.w,[],1);
[y, Fs] = audioread('beep.wav'); % Load Beep for video alignment
soundsc(y,Fs); %play beep for video alignment
pause(3-length(y)/Fs); %Total 3 second pause between photoiode flashing (subtracting audio durtaion)
Screen('DrawDots', scr.w, [dotXpos dotYpos], dotSizePix, dotColorBlack, [], 2);
Screen('Flip', scr.w,[],1);
    
catch
   
end