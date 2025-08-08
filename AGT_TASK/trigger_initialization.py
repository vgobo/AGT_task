import serial 
import time

Connected = True
PulseWidth = 0.3

# Replace COM with Appropriate Port
port = serial.Serial("COM3") 

port.write([0x00])
time.sleep(PulseWidth)
port.write([0x01])
time.sleep(PulseWidth)
port.write([0x10])
time.sleep(PulseWidth)
port.write([0xFF])
time.sleep(PulseWidth)
Connected = False
port.close()
