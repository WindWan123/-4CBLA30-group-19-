%% Sensor Data Visualization Dashboard
% Supports two input modes:
%   1. LIVE – read directly from Arduino serial port, save CSV, then plot
%   2. FILE – load a previously saved .txt / .csv log file, then plot
%
% Expected numeric line format (11 comma-separated values):
%   Time(ms), T1(C), H1(%), T2(C), H2(%), T3(C), H3(%), Weight(g), V(V), I(mA), P(mW)
% Verbose "Time: ... ms | ..." lines are automatically skipped.

%% ═══════════════════════════════════════════════════════════════════════════
%  SECTION 0 – MODE SELECTION
%% ═══════════════════════════════════════════════════════════════════════════
choice = questdlg('Choose data source:', 'Sensor Dashboard', ...
                  'Live Serial Port', 'Load File', 'Cancel', 'Live Serial Port');

switch choice
    case 'Live Serial Port'
        data     = readFromSerial();          % capture → CSV → return matrix
        filename = 'live_capture';
    case 'Load File'
        [fname, pname] = uigetfile('*.txt;*.csv', 'Select Sensor Log File');
        if isequal(fname, 0), disp('Cancelled.'); return; end
        filename = fname;
        data     = parseFile(fullfile(pname, fname));
    otherwise
        disp('Cancelled.'); return;
end

if isempty(data)
    error('No valid data was loaded.');
end

%% ═══════════════════════════════════════════════════════════════════════════
%  SECTION 1 – EXTRACT COLUMNS
%% ═══════════════════════════════════════════════════════════════════════════
time_s = data(:,1) / 1000;          % ms → seconds, start from 0
time_s = time_s - time_s(1);
T1 = data(:,2);   H1 = data(:,3);
T2 = data(:,4);   H2 = data(:,5);
T3 = data(:,6);   H3 = data(:,7);
Weight = data(:,8);
V  = data(:,9);
I  = data(:,10);
P  = data(:,11);

fprintf('Plotting %d samples (%.1f s duration).\n', numel(time_s), time_s(end));

%% ═══════════════════════════════════════════════════════════════════════════
%  SECTION 2 – COMMON STYLE
%% ═══════════════════════════════════════════════════════════════════════════
lw = 1.8;  fs = 11;
colors = [0.20 0.60 0.86;    % blue   – sensor 1
          0.93 0.49 0.19;    % orange – sensor 2
          0.24 0.71 0.29];   % green  – sensor 3

%% ═══════════════════════════════════════════════════════════════════════════
%  SECTION 3 – GROUP 1: DHT22 Temperature & Humidity
%% ═══════════════════════════════════════════════════════════════════════════
figure('Name','Group 1 – DHT22 Temperature & Humidity', ...
       'NumberTitle','off','Color','w','Position',[80 440 940 400]);

subplot(1,2,1); hold on; grid on; box on;
plot(time_s,T1,'Color',colors(1,:),'LineWidth',lw,'DisplayName','Sensor 1');
plot(time_s,T2,'Color',colors(2,:),'LineWidth',lw,'DisplayName','Sensor 2');
plot(time_s,T3,'Color',colors(3,:),'LineWidth',lw,'DisplayName','Sensor 3');
xlabel('Time (s)','FontSize',fs); ylabel('Temperature (°C)','FontSize',fs);
title('Temperature – DHT22','FontSize',fs+1,'FontWeight','bold');
legend('Location','best','FontSize',fs-1); set(gca,'FontSize',fs);

subplot(1,2,2); hold on; grid on; box on;
plot(time_s,H1,'Color',colors(1,:),'LineWidth',lw,'DisplayName','Sensor 1');
plot(time_s,H2,'Color',colors(2,:),'LineWidth',lw,'DisplayName','Sensor 2');
plot(time_s,H3,'Color',colors(3,:),'LineWidth',lw,'DisplayName','Sensor 3');
xlabel('Time (s)','FontSize',fs); ylabel('Humidity (%)','FontSize',fs);
title('Humidity – DHT22','FontSize',fs+1,'FontWeight','bold');
legend('Location','best','FontSize',fs-1); set(gca,'FontSize',fs);

sgtitle(sprintf('Group 1 – DHT22  |  %s',filename),'FontSize',fs+2,'FontWeight','bold');

%% ═══════════════════════════════════════════════════════════════════════════
%  SECTION 4 – GROUP 2: Weight (HX711)
%% ═══════════════════════════════════════════════════════════════════════════
figure('Name','Group 2 – Weight (HX711)', ...
       'NumberTitle','off','Color','w','Position',[80 220 700 320]);

hold on; grid on; box on;
plot(time_s,Weight,'Color',[0.55 0.20 0.75],'LineWidth',lw);
xlabel('Time (s)','FontSize',fs); ylabel('Weight (g)','FontSize',fs);
title(sprintf('Weight Variation – HX711  |  %s',filename),...
      'FontSize',fs+2,'FontWeight','bold');
set(gca,'FontSize',fs);

%% ═══════════════════════════════════════════════════════════════════════════
%  SECTION 5 – GROUP 3: Voltage, Current, Power (INA226)
%% ═══════════════════════════════════════════════════════════════════════════
figure('Name','Group 3 – Electrical Measurements (INA226)', ...
       'NumberTitle','off','Color','w','Position',[80 0 1100 320]);

subplot(1,3,1); hold on; grid on; box on;
plot(time_s,V,'Color',[0.84 0.19 0.19],'LineWidth',lw);
xlabel('Time (s)','FontSize',fs); ylabel('Voltage (V)','FontSize',fs);
title('Voltage','FontSize',fs+1,'FontWeight','bold'); set(gca,'FontSize',fs);

subplot(1,3,2); hold on; grid on; box on;
plot(time_s,I,'Color',[0.18 0.45 0.70],'LineWidth',lw);
xlabel('Time (s)','FontSize',fs); ylabel('Current (mA)','FontSize',fs);
title('Current','FontSize',fs+1,'FontWeight','bold'); set(gca,'FontSize',fs);

subplot(1,3,3); hold on; grid on; box on;
plot(time_s,P,'Color',[0.13 0.63 0.50],'LineWidth',lw);
xlabel('Time (s)','FontSize',fs); ylabel('Power (mW)','FontSize',fs);
title('Power','FontSize',fs+1,'FontWeight','bold'); set(gca,'FontSize',fs);

sgtitle(sprintf('Group 3 – INA226  |  %s',filename),'FontSize',fs+2,'FontWeight','bold');

fprintf('Done. All figures generated.\n');


%% ╔═══════════════════════════════════════════════════════════════════════════╗
%% ║  LOCAL FUNCTION – SERIAL CAPTURE                                         ║
%% ╚═══════════════════════════════════════════════════════════════════════════╝
function data = readFromSerial()
    data = [];

    % ── 1. Discover available serial ports ───────────────────────────────────
    availablePorts = serialportlist("available");
    if isempty(availablePorts)
        errordlg('No serial ports found. Make sure Arduino is connected and Arduino IDE Serial Monitor is CLOSED.', 'Serial Error');
        return;
    end

    % ── 2. Let user pick port & baud rate ────────────────────────────────────
    [portIdx, ok] = listdlg( ...
        'PromptString', 'Select Arduino COM port:', ...
        'SelectionMode','single', ...
        'ListString',   availablePorts, ...
        'ListSize',     [260 120], ...
        'Name',         'Serial Port');
    if ~ok, return; end
    selectedPort = availablePorts(portIdx);

    baudOptions = {'9600','19200','38400','57600','115200','230400'};
    [baudIdx, ok] = listdlg( ...
        'PromptString', 'Select baud rate (match Arduino sketch):', ...
        'SelectionMode','single', ...
        'ListString',   baudOptions, ...
        'InitialValue', 5, ...           % default: 115200
        'ListSize',     [260 120], ...
        'Name',         'Baud Rate');
    if ~ok, return; end
    baudRate = str2double(baudOptions{baudIdx});

    % ── 3. Ask how long to record ─────────────────────────────────────────────
    answer = inputdlg( ...
        {'Recording duration (seconds):', 'Output CSV filename (no extension):'}, ...
        'Serial Capture Settings', 1, {'60','sensor_data'});
    if isempty(answer), return; end
    duration_s  = str2double(answer{1});
    csvName     = strtrim(answer{2});
    if isnan(duration_s) || duration_s <= 0, duration_s = 60; end
    if isempty(csvName), csvName = 'sensor_data'; end
    csvPath = fullfile(pwd, [csvName '.csv']);

    % ── 4. Open serial port ───────────────────────────────────────────────────
    fprintf('Connecting to %s at %d baud...\n', selectedPort, baudRate);
    try
        s = serialport(selectedPort, baudRate);
        configureTerminator(s, "LF");    % Arduino println uses LF
        flush(s);
    catch ME
        errordlg(sprintf('Could not open port %s:\n%s', selectedPort, ME.message), 'Serial Error');
        return;
    end

    % ── 5. Record loop ────────────────────────────────────────────────────────
    fprintf('Recording for %d s → %s\n', duration_s, csvPath);
    fprintf('Press Ctrl+C in the Command Window to stop early.\n');

    % Write CSV header
    fid = fopen(csvPath, 'w');
    fprintf(fid, 'Time_ms,T1_C,H1_pct,T2_C,H2_pct,T3_C,H3_pct,Weight_g,V_V,I_mA,P_mW\n');

    rawLines = {};          % keep raw lines for parsing after capture
    t_start  = tic;
    hWait    = waitbar(0, sprintf('Recording... 0 / %d s', duration_s), ...
                       'Name','Serial Capture', ...
                       'CreateCancelBtn','setappdata(gcbf,''cancel'',true)');
    setappdata(hWait,'cancel',false);

    while toc(t_start) < duration_s
        % Check cancel button
        if getappdata(hWait,'cancel'), break; end

        % Update progress bar
        elapsed = toc(t_start);
        waitbar(elapsed/duration_s, hWait, ...
                sprintf('Recording... %.0f / %d s  |  %d lines captured', ...
                        elapsed, duration_s, numel(rawLines)));

        % Read one line if available (non-blocking: timeout 0.1 s)
        if s.NumBytesAvailable > 0
            line = strtrim(readline(s));
            if ~isempty(line)
                rawLines{end+1} = line; %#ok<AGROW>
                % Write numeric lines straight to CSV
                if ~isempty(regexp(line, '^\d', 'once'))
                    fprintf(fid, '%s\n', line);
                end
            end
        else
            pause(0.05);
        end
    end

    fclose(fid);
    delete(hWait);
    clear s;    % closes port automatically

    fprintf('Capture complete. %d raw lines received.\n', numel(rawLines));
    fprintf('CSV saved to: %s\n', csvPath);

    % ── 6. Parse captured lines into matrix ───────────────────────────────────
    data = [];
    for k = 1:numel(rawLines)
        line = strtrim(rawLines{k});
        if isempty(line) || isempty(regexp(line,'^\d','once')), continue; end
        nums = str2double(strsplit(line, ','));
        if numel(nums) == 11 && ~any(isnan(nums))
            data(end+1,:) = nums; %#ok<AGROW>
        end
    end
    fprintf('Parsed %d valid data rows.\n', size(data,1));
end


%% ╔═══════════════════════════════════════════════════════════════════════════╗
%% ║  LOCAL FUNCTION – FILE PARSER                                            ║
%% ╚═══════════════════════════════════════════════════════════════════════════╝
function data = parseFile(filepath)
    data = [];
    fid  = fopen(filepath, 'r');
    if fid == -1, error('Cannot open: %s', filepath); end

    lineCount = 0;
    while ~feof(fid)
        raw = strtrim(fgetl(fid));
        lineCount = lineCount + 1;
        if isempty(raw) || ~ischar(raw), continue; end
        if isempty(regexp(raw, '^\d', 'once')), continue; end
        nums = str2double(strsplit(raw, ','));
        if numel(nums) == 11 && ~any(isnan(nums))
            data(end+1,:) = nums; %#ok<AGROW>
        end
    end
    fclose(fid);
    fprintf('Parsed %d rows from %d lines in %s\n', size(data,1), lineCount, filepath);
end
