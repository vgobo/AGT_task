function serial_port_id = OpenUSBEventMarker()
    [status, command_out] = system('~/USB-event-marker/find_event_marker_port.py');

    if status ~= 0
        % The script failed (or doesn't exist)
        disp('Warning: failed to find USB Event Marker: ');
        disp(command_out);

        serial_port_id = -1;
        return;
    end

    path = strtrim(command_out);
    serial_port_id = fopen(path, 'w');
    if serial_port_id == -1
        disp(strcat('failed to open USB Event Marker serial port: ', path));
    end
end