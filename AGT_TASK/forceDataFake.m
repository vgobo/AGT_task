function [squeezeData keys timeOfLastAcquisition] = forceDataFake(ex,...
    timeOfLastAcquisition, ...
    maxTimeToWait, stopRecordingAtThreshold , ISI, ...
    continuousFeedbackFunction )


EXIT = 0;
startRecordingTime = GetSecs;

queueLen = @(lastread)2*floor((GetSecs-lastread)*ex.MP_SAMPLE_RATE);
lq = queueLen(timeOfLastAcquisition);
buffer=nan*zeros(lq,1);
record=nan*zeros(ex.MP_SAMPLE_RATE*ISI,2);


[data numSamples] = generateFakeForceData(lq,ex.MP_SAMPLE_RATE);
record(1:numSamples,:) = data;
nTotalRead = numSamples;
lastread=GetSecs;

%[z buffer nread] = calllib(ex.mplib, 'receiveMPData', buffer,lq,0);
%record(1:(nread/2),:)=[buffer(1:2:nread) buffer(2:2:nread)]; % store both channels
%nTotalRead=nread/2; 


fprintf('err=%g',GetSecs-lastread);

while(GetSecs < startRecordingTime + maxTimeToWait && ~EXIT)              % how do I do this for right and left hand
    %%%% CHECK KEYPRESSES
    [keyisdown,secs,keycode] = KbCheck; % check for real key
    keys=find(keycode);
    if(any(keys==27)) EXIT=1; end         % check for ESCAPE
    
    %%%% POLL squeezes from MP150
    lq = queueLen(lastread); % required length of queue

    if(lq>0)                 % any data in queue?
        [data numSamples] = generateFakeForceData(lq,ex.MP_SAMPLE_RATE);
        record(nTotalRead+1:nTotalRead+numSamples,:) = data;
        nTotalRead = nTotalRead + numSamples;
        lastread=GetSecs;
        
        if nTotalRead>20
            mu  = mean( record((nTotalRead-20):nTotalRead, :) );       % 20ms mean force
            mud = mean( diff(record((nTotalRead-20):nTotalRead, :)) ); % 20ms mean differential
            if any(mu > stopRecordingAtThreshold)
                EXIT=1;
            end
        end
    end
    if exist('continuousFeedbackFunction','var')&& exist('mu','var')
        continuousFeedbackFunction( mu ); % if the user supplied a feedback 
        % function, call it now with the mean force over last 20ms (this is
        % a vector with two elements, one for each channel)
    end
end
squeezeData = record; % send back the actual data recorded
timeOfLastAcquisition = lastread; % send back the time we last read the device