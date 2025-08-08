function [squeezeData, keys, timeOfLastAcquisition] = waitForForceData(ex,...
    timeOfLastAcquisition, ...
    maxTimeToWait, stopRecordingAtThreshold , ...
    continuousFeedbackfunction,scr,el,tr,TB )

%% FIACHRA: This new Fake force data allows you to switch between vernier hardware and faked data. 
%% FIACHRA: The selection is set around line 150-155 or AGT_Simplified.m

if ex.useAllFakeData 
   [squeezeData, keys, timeOfLastAcquisition] = forceDataFake(ex, timeOfLastAcquisition, maxTimeToWait, stopRecordingAtThreshold , ISI, continuousFeedbackFunction );
elseif ex.useVernier
   [squeezeData, keys, timeOfLastAcquisition] = forceDataVernier(ex, maxTimeToWait, stopRecordingAtThreshold , continuousFeedbackfunction,scr,el,tr,TB );
end
