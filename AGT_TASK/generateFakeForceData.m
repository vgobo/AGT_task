function [data lq] = generateFakeForceData(lq,sampleRate)

%lq = 1500;
%sampleRate = 500;
sinFreq = 0.2;

rightNow = GetSecs;
sampleTime = 1/sampleRate;
totalTime = sampleTime*lq;
startTime = rightNow - totalTime;

timeCol = startTime:sampleTime:(rightNow-sampleTime);

value1 = sin(2*pi*sinFreq*timeCol);
value2 = cos(2*pi*sinFreq*timeCol);

channel1 = [timeCol; value1];
channel2 = [timeCol; value2];

data = [value1; value2]';
