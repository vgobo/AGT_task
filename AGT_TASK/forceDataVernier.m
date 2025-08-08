function [squeezeData keys timeOfLastAcquisition] = forceDataVernier(ex,...
    maxTimeToWait, stopRecordingAtThreshold ,continuousFeedbackFunction,scr,el,tr,TB)

tr=logevent(scr,ex,el,tr,'startresponse',TB);
EXIT = 0;
startRecordingTime = GetSecs;
record = zeros(10000,2);
numSamples = 0;

ex.sdaqSession = sdaq.createSession;
sdaq.addSensor(ex.sdaqSession,1,sdaq.Sensors.HandDynamometer);
sdaq.addSensor(ex.sdaqSession,2,sdaq.Sensors.HandDynamometer);
scale = sdaq.getScaleFun(sdaq.Sensors.HandDynamometer, 2);
lastread = GetSecs;


ex.sdaqSession.Rate=10000;

while(GetSecs < startRecordingTime + maxTimeToWait && ~EXIT)              % how do I do this for right and left hand
    %%%% CHECK KEYPRESSES
    [keyisdown,secs,keycode] = KbCheck; % check for real key
    keys=find(keycode);
    if(any(keys==27)) 
        EXIT=1; 
    end         % check for ESCAPE
    
     rawdata = ex.sdaqSession.inputSingleScan;
     data = scale(rawdata);
     data = scale(ex.sdaqSession.inputSingleScan);

     numSamples = numSamples +1;
     size(record);
     sample = data;
     
     record(numSamples,:) = sample;
     
     lastread = GetSecs;
     sampleBufferSize = 5;
     
    
    if numSamples>sampleBufferSize+1
        mu  = mean( record((numSamples-sampleBufferSize):numSamples, :) );       % 20ms mean force
        mud = mean( diff(record((numSamples-sampleBufferSize):numSamples, :)) ); % 20ms mean differential
        if any(mu > stopRecordingAtThreshold)
            EXIT=1;
        end
     end
     
    if exist('continuousFeedbackFunction','var')&& exist('mu','var')
        continuousFeedbackFunction( mu ); % if the user supplied a feedback 
        % function, call it now with the mean force over last 20ms (this is
        % a vector with two elements, one for each channel)
    end
end
heythere = 5;
record = record(1:numSamples,:);

delete(ex.sdaqSession);
squeezeData = record; % send back the actual data recorded



timeOfLastAcquisition = lastread; % send back the time we last read the device
tr=logevent(scr,ex,el,tr,'endresponse',TB);