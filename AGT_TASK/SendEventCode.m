function SendEventCode(serial_port_id, event_code_enum)
    if serial_port_id ~= -1
        byte = uint8(event_code_enum);
        num_bytes_written = fwrite(serial_port_id, byte);

        if num_bytes_written == 0
            disp('Warning: failed to send event code to USB Event Marker');
        end
    end
end
