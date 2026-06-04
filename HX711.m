clear all
delete(serialportfind)   % closes any lingering serialport objects


%% Collect multi-sensor Arduino data and save to TXT
port     = "COM13";              % match Tools > Port in Arduino IDE
baud     = 9600;
outfile  = "sensor_log.txt";     % output text file
duration = 10;                  % recording time in seconds

% --- Open serial port (close the Arduino Serial Monitor first!) ---
s = serialport(port, baud);
configureTerminator(s, "LF");
flush(s);


% Column names matching the Arduino CSV header
colNames = {'Time_ms','T1_C','H1_pct','T2_C','H2_pct','T3_C','H3_pct', ...
            'Weight_g','Voltage_V','Current_mA','Power_mW'};

data = [];   % numeric matrix, one row per sample

fprintf("Recording for %d s... (Serial Monitor must be closed)\n", duration);
tStart = tic;

% Save whatever we have even if stopped early (Ctrl+C) or on error
cleanupObj = onCleanup(@() saveData(outfile, data, colNames));

try
    while toc(tStart) < duration
        if s.NumBytesAvailable > 0
            line = strtrim(readline(s));

            % Split on commas and convert to numbers
            parts = str2double(split(line, ","));

            % Keep only well-formed 11-column data rows
            % (skips header, prompts, and calibration-mode lines)
            if numel(parts) == 11 && ~any(isnan(parts))
                data(end+1, :) = parts';   %#ok<AGROW>
                fprintf("t=%.1f s   weight=%.2f g\n", toc(tStart), parts(8));
            end
        end
    end
catch ME
    fprintf("Stopped: %s\n", ME.message);
end

clear s   % close port

% --- Plot weight vs time as a quick check ---
if ~isempty(data)
    figure;
    plot(data(:,1)/1000, data(:,8), '-');   % Time(ms)->s, Weight column
    xlabel('Time (s)'); ylabel('Weight (g)');
    title('Reactor Weight vs Time'); grid on;
end

% --- local function ---
function saveData(outfile, data, colNames)
    if isempty(data), return; end
    T = array2table(data, 'VariableNames', colNames);
    writetable(T, outfile, 'Delimiter', '\t');   % tab-separated .txt
    fprintf("Saved %d samples to %s\n", height(T), outfile);
end