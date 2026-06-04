clear all
delete(serialportfind)   % closes any lingering serialport objects

%% Collect multi-sensor Arduino data and save to TXT
port     = "COM13";              % match Tools > Port in Arduino IDE
baud     = 9600;
outfile  = "sensor_log_2.txt";     % output text file
duration = 600;                   % recording time in seconds

% --- Open serial port (close the Arduino Serial Monitor first!) ---
s = serialport(port, baud);
configureTerminator(s, "LF");
flush(s);

colNames = {'Time_ms','T1_C','H1_pct','T2_C','H2_pct','T3_C','H3_pct', ...
            'Weight_g','Voltage_V','Current_mA','Power_mW'};

data = [];   % numeric matrix, one row per sample

fprintf("Recording for %d s... (Serial Monitor must be closed)\n", duration);
tStart = tic;

while toc(tStart) < duration
    if s.NumBytesAvailable > 0
        line = strtrim(readline(s));
        parts = str2double(split(line, ","));
        if numel(parts) == 11 && ~any(isnan(parts))
            data(end+1, :) = parts';   %#ok<AGROW>
            fprintf("t=%.1f s   weight=%.2f g\n", toc(tStart), parts(8));
        end
    end
end

clear s   % close port

% --- Save to TXT ---
if ~isempty(data)
    T = array2table(data, 'VariableNames', colNames);
    writetable(T, outfile, 'Delimiter', '\t');
    fprintf("Saved %d rows to %s\n", height(T), fullfile(pwd, outfile));
else
    fprintf("No data captured — nothing saved.\n");
end

% --- Plot weight vs time ---
if ~isempty(data)
    figure;
    plot(data(:,1)/1000, data(:,8), '-');
    xlabel('Time (s)'); ylabel('Weight (g)');
    title('Reactor Weight vs Time'); grid on;
end