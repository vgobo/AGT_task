function sendEventMarker(TB,code,scr,dotXpos,dotYpos,dotSizePix,dotColorWhite,dotColorBlack)

IOPort('Write', TB, uint8(code), 0);
Screen('DrawDots', scr.w, [dotXpos dotYpos], dotSizePix, dotColorWhite, [], 2);
pause(0.04);
Screen('DrawDots', scr.w, [dotXpos dotYpos], dotSizePix, dotColorBlack, [], 2);
end