dev = daqlist("ni");
d = daq('ni');
ch1 = addoutput(d,dev.DeviceID,'port0/line0','Digital');
ch2 = addoutput(d,dev.DeviceID,'port0/line1','Digital');
ch3 = addoutput(d,dev.DeviceID,'port0/line2','Digital');
ch4 = addoutput(d,dev.DeviceID,'port0/line3','Digital');

write(d,[0,0,0,1])
pause(1)
write(d,[0,0,0,0])
pause(1)
write(d,[0,0,1,0])
pause(1)
write(d,[0,0,0,0])
pause(1)
write(d,[0,1,0,0])
pause(1)
write(d,[0,0,0,0])
pause(1)
write(d,[1,0,0,0])
pause(1)
write(d,[0,0,0,0])