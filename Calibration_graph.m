% Known weights you placed (grams) and the raw reading averaged at each
known_weights = [0, 50, 100, 150, 200, 250];        % your reference masses
raw_readings  = [0.4, 46.6, 98.2, 147.17, 188.0, ];  % avg raw at each

% Linear fit: raw = p(1)*weight + p(2)
p = polyfit(known_weights, raw_readings, 1);
slope = p(1);          % this is your calibration_factor (counts/g)
offset = p(2);

% R-squared (goodness of fit)
fitvals = polyval(p, known_weights);
ssres = sum((raw_readings - fitvals).^2);
sstot = sum((raw_readings - mean(raw_readings)).^2);
R2 = 1 - ssres/sstot;

fprintf("Calibration factor (slope): %.2f counts/g\n", slope);
fprintf("Offset: %.1f counts\n", offset);
fprintf("R^2 = %.5f\n", R2);

% Plot
figure;
plot(known_weights, raw_readings, 'o', 'MarkerSize', 8, 'MarkerFaceColor', 'b');
hold on;
xfit = linspace(min(known_weights), max(known_weights), 100);
plot(xfit, polyval(p, xfit), 'r-', 'LineWidth', 1.5);
xlabel('Known weight (g)');
ylabel('Raw reading (counts)');
title(sprintf('Load Cell Calibration  (R^2 = %.4f)', R2));
legend('Measured', 'Linear fit', 'Location', 'northwest');
grid on;