%% COMBINED BLOCK-AVERAGES FOR LOCALIZER + NFB: 7 CHANNELS x 7 ROWS
%
% Generates TWO figures:
%
% FIGURE 1: FULL SAMPLE
%   48 subplots share identical Y-axis limits.
%   S2-D1 in Localizer Session 2 has independent limits.
%
% FIGURE 2: SUBGROUP (N = 15)
%   All 49 subplots share identical Y-axis limits.
%   No exceptional subplot.
%%
%
% Export: PNG (600 PPI), PDF (vector), SVG (vector).

close all; clearvars; clc;

%% ======================== PATHS ========================

scriptPath = mfilename('fullpath');

if isempty(scriptPath)
    error(['Save and run this code as an .m script ', ...
           'so its location can be determined.']);
end

PATHPLOTS = fileparts(scriptPath);
MAINPATH = fileparts(PATHPLOTS);

if exist(fullfile(PATHPLOTS, 'plotlib'), 'dir')
    addpath(fullfile(PATHPLOTS, 'plotlib'));
end

%% ================= PARTICIPANT SELECTION ===============

selected_ids = ["P1", "P10", "P11", "P13", "P15", ...
                "P18", "P19", "P21", "P22", "P23", ...
                "P25", "P29", "P3", "P5", "P8"];

nSelected = numel(selected_ids);

fprintf('\nSelected subgroup participants (N = %d):\n', ...
    nSelected);

disp(selected_ids');

%% ======================= SETTINGS ======================

montage = 1;

custom_labels = ["S2-D5", "S2-D2", "S2-D1", ...
                 "S5-D2", "S3-D2", "S3-D3", "S3-D4"];

source_ids   = [2, 2, 2, 5, 3, 3, 3];
detector_ids = [5, 2, 1, 2, 2, 3, 4];

if montage ~= 1
    error('This version is configured for PMI 8x8 only.');
end

row_sessions = [1 1 2 2 3 3 4];

row_types = ["localizer", "NFB", ...
             "localizer", "NFB", ...
             "localizer", "NFB", ...
             "localizer"];

row_titles = ["Localizer | Session 1", ...
              "NFB | Session 1", ...
              "Localizer | Session 2", ...
              "NFB | Session 2", ...
              "Localizer | Session 3", ...
              "NFB | Session 3", ...
              "Post-Training Localizer | Session 3"];

pre_sec = 5;
post_sec = 25;

stim_name = 'stim_channel2';

mean_field = ['stim_' stim_name '_allSubj_BA'];
indiv_field = ['stim_' stim_name '_indiv_BA'];

nRows = numel(row_sessions);
nCh = numel(custom_labels);

%% ==================== Y-AXIS SETTINGS ==================

symmetric_yaxis = false;
y_padding = 0.02;

%% Exceptional subplot settings
% Applied ONLY to the full-sample figure.

special_session = 2;
special_type = "localizer";
special_channel = "S2-D1";

special_row = find(row_sessions == special_session & ...
                   row_types == special_type);

special_ch = find(custom_labels == special_channel);

if numel(special_row) ~= 1 || numel(special_ch) ~= 1
    error('Could not uniquely identify the exceptional subplot.');
end

%% ==================== EXPORT SETTINGS ==================

export_resolution = 600;

PATHOUT = fullfile( ...
    MAINPATH, ...
    'mean_bas', ...
    'combined_localizer_NFB');

if ~exist(PATHOUT, 'dir')
    mkdir(PATHOUT);
end

%% ==================== FIGURE SETTINGS ==================

fig_width = 28;
fig_height = 34;

%% Colors

orange = [248 105 35]/255;
blue = [102 134 176]/255;

orange_shade = orange*0.4 + 0.6;
blue_shade = blue*0.4 + 0.6;

%% Figure geometry

left   = 0.085;
right  = 0.025;

bottom = 0.055;
top    = 0.065;

colGap = 0.022;
rowGap = 0.042;

plotW = (1-left-right-(nCh-1)*colGap)/nCh;

plotH = (1-bottom-top-(nRows-1)*rowGap)/nRows;

%% =======================================================
% MAIN LOOP: FULL SAMPLE AND SUBGROUP
% ========================================================

for sample = 1:2

    %% ================= SAMPLE SETTINGS =================

    is_subset = (sample == 2);

    % Independent Y-axis is enabled ONLY for full sample.

    use_special = ~is_subset;

    if is_subset

        sample_name = sprintf( ...
            'SUBGROUP (N = %d)', nSelected);

        base_name = sprintf( ...
            ['PMI_8x8_LOCALIZER_NFB_ALL_SESSIONS_', ...
             '7x7_COMMON_YAXIS_SUBSET_N%d'], ...
             nSelected);

    else

        sample_name = 'FULL SAMPLE';

        base_name = ...
            ['PMI_8x8_LOCALIZER_NFB_ALL_SESSIONS_', ...
             '7x7_HYBRID_YAXIS'];

    end

    fprintf('\n\n');
    fprintf('========================================\n');
    fprintf('PROCESSING: %s\n', sample_name);
    fprintf('========================================\n');

    %% ================= DATA STORAGE ====================

    plotData = repmat(struct( ...
        't', [], ...
        'mean_hbo', [], ...
        'mean_hbr', [], ...
        'sem_hbo', [], ...
        'sem_hbr', []), nRows, nCh);

    %% Store participant counts for each row

    participant_counts = zeros(nRows, 1);
    record_counts = zeros(nRows, 1);

    %% ========== LOAD AND COMPUTE BLOCK AVERAGES =========

    for r = 1:nRows

        session = row_sessions(r);
        data_type_str = char(row_types(r));

        session_dir = fullfile( ...
            MAINPATH, 'tsi', 'data', 'preprocessed', ...
            data_type_str, ['S' num2str(session)]);

        filename_data = fullfile(session_dir, ...
            ['PMI_' data_type_str '_preprocessed.mat']);

        if ~isfile(filename_data)

            error('Missing data file for row %d (%s):\n%s', ...
                r, char(row_titles(r)), filename_data);

        end

        loaded = load(filename_data, 'Hb_SDCcor');

        if ~isfield(loaded, 'Hb_SDCcor')

            error('Hb_SDCcor is missing from %s', ...
                filename_data);

        end

        Hb_SDCcor = loaded.Hb_SDCcor;

        %% ============= EXTRACT PARTICIPANT IDs ==========
        %
        % Participant IDs are extracted from description.
        %
        % Example:
        % ...\data\Raw\Localizer\S1\P1\2025-06-11_003.nirs
        %
        % Extracted ID: P1

        nRecords = numel(Hb_SDCcor);

        participant_ids = strings(nRecords, 1);

        for k = 1:nRecords

            description = char(Hb_SDCcor(k).description);

            % Match complete participant folder names.
            % Supports Windows and Unix path separators.

            token = regexp(description, ...
                '[\\/](P\d+)[\\/]', ...
                'tokens', 'once', 'ignorecase');

            if isempty(token)

                error(['Could not identify participant in ', ...
                       'record %d of %s.\n', ...
                       'Description: %s'], ...
                       k, char(row_titles(r)), description);

            end

            participant_ids(k) = upper(string(token{1}));

        end

        %% ============== PARTICIPANT FILTERING ===========
        %
        % Full sample: retain all participants.
        % Subgroup: retain only the selected 15 participants.

        if is_subset

            keep_idx = ismember( ...
                participant_ids, selected_ids);

            found_ids = unique( ...
                participant_ids(keep_idx));

            missing_ids = setdiff( ...
                selected_ids, found_ids);

            %% Check that all 15 participants are available

            if ~isempty(missing_ids)

                error(['Missing selected participants in %s:\n%s\n', ...
                       'Analysis stopped to ensure the same ', ...
                       'participant subset across sessions.'], ...
                       char(row_titles(r)), ...
                       char(strjoin(missing_ids, ', ')));

            end

        else

            % Keep all records for the full sample.

            keep_idx = true(nRecords, 1);

        end

        %% Apply participant filtering BEFORE block averaging

        Hb_SDCcor = Hb_SDCcor(keep_idx);

        retained_ids = participant_ids(keep_idx);

        unique_ids = unique(retained_ids);

        if isempty(Hb_SDCcor)

            error('No participants found in %s.', ...
                char(row_titles(r)));

        end

        %% Store participant and record counts

        participant_counts(r) = numel(unique_ids);

        record_counts(r) = numel(Hb_SDCcor);

        %% Display participant selection information

        fprintf('\n----------------------------------------\n');

        fprintf('%s\n', sample_name);

        fprintf('%s\n', char(row_titles(r)));

        fprintf('Original number of records: %d\n', ...
            nRecords);

        fprintf('Retained number of records: %d\n', ...
            numel(Hb_SDCcor));

        fprintf('Unique participants: %d\n', ...
            numel(unique_ids));

        fprintf('\nParticipants included:\n');

        disp(unique_ids');

        %% Display number of records per participant

        fprintf('Records per participant:\n');

        for p = 1:numel(unique_ids)

            nParticipantRecords = ...
                sum(retained_ids == unique_ids(p));

            fprintf('%s: %d\n', ...
                char(unique_ids(p)), ...
                nParticipantRecords);

        end

        fprintf('----------------------------------------\n');

        %% ================= BLOCK AVERAGE ================

        job = nirs.modules.BlockAverage;

        job.pre = pre_sec;
        job.post = post_sec;
        job.stim_names = {stim_name};

        HbX_BA = job.run(Hb_SDCcor);

        if ~isfield(HbX_BA, mean_field) || ...
           ~isfield(HbX_BA, indiv_field)

            error('Missing block-average fields for %s.', ...
                char(row_titles(r)));

        end

        all_mean = HbX_BA.(mean_field);

        all_indiv = HbX_BA.(indiv_field);

        t = linspace(-pre_sec, post_sec, ...
            size(all_mean, 1));

        link = Hb_SDCcor(1).probe.link;

        %% ============== EXTRACT SELECTED CHANNELS =======

        for ch = 1:nCh

            match_base = ...
                link.source == source_ids(ch) & ...
                link.detector == detector_ids(ch) & ...
                link.ShortSeperation == 0;

            idx_hbo = find(match_base & ...
                strcmp(link.type, 'hbo'));

            idx_hbr = find(match_base & ...
                strcmp(link.type, 'hbr'));

            if numel(idx_hbo) ~= 1 || numel(idx_hbr) ~= 1

                error(['Expected one HbO and one HbR for ', ...
                       '%s in %s; found %d and %d.'], ...
                    char(custom_labels(ch)), ...
                    char(row_titles(r)), ...
                    numel(idx_hbo), numel(idx_hbr));

            end

            %% Mean signals

            mean_hbo = reshape( ...
                all_mean(:, idx_hbo), 1, []);

            mean_hbr = reshape( ...
                all_mean(:, idx_hbr), 1, []);

            %% SEM

            indiv_hbo = all_indiv(:, :, idx_hbo);

            indiv_hbr = all_indiv(:, :, idx_hbr);

            sem_hbo = reshape( ...
                std(indiv_hbo, 0, 1, 'omitnan') ./ ...
                sqrt(sum(~isnan(indiv_hbo), 1)), 1, []);

            sem_hbr = reshape( ...
                std(indiv_hbr, 0, 1, 'omitnan') ./ ...
                sqrt(sum(~isnan(indiv_hbr), 1)), 1, []);

            %% Check dimensions

            if numel(mean_hbo) ~= numel(t) || ...
               numel(mean_hbr) ~= numel(t) || ...
               numel(sem_hbo) ~= numel(t) || ...
               numel(sem_hbr) ~= numel(t)

                error(['Time and signal lengths do not ', ...
                       'match in %s, %s.'], ...
                    char(row_titles(r)), ...
                    char(custom_labels(ch)));

            end

            %% Store data

            plotData(r,ch).t = t;

            plotData(r,ch).mean_hbo = mean_hbo;
            plotData(r,ch).mean_hbr = mean_hbr;

            plotData(r,ch).sem_hbo = sem_hbo;
            plotData(r,ch).sem_hbr = sem_hbr;

        end

        fprintf('Loaded %s (N = %d)\n', ...
            char(row_titles(r)), ...
            participant_counts(r));

    end

    %% ==================== Y-AXIS LIMITS =================
    %
    % FULL SAMPLE:
    %   Common Y-axis for 48 subplots.
    %   Independent Y-axis for S2-D1 in Localizer S2.
    %
    % SUBGROUP:
    %   Common Y-axis for all 49 subplots.
    %
    % Only mean HbO and HbR are considered.
    % SEM shading is excluded.

    all_values = [];

    special_values = [];

    for r = 1:nRows

        for ch = 1:nCh

            d = plotData(r,ch);

            vals = [d.mean_hbo, d.mean_hbr];

            %% Remove NaN and Inf values

            vals = vals(isfinite(vals));

            %% Exceptional subplot only for full sample

            is_special = use_special && ...
                (r == special_row && ch == special_ch);

            if is_special

                special_values = vals;

            else

                all_values = [all_values, vals];

            end

        end

    end

    %% Calculate common Y-axis limits

    global_ylims = calculate_ylims( ...
        all_values, symmetric_yaxis, y_padding);

    %% Calculate independent Y-axis only for full sample

    if use_special

        special_ylims = calculate_ylims( ...
            special_values, ...
            symmetric_yaxis, ...
            y_padding);

    else

        special_ylims = [];

    end

    %% Display calculated Y-axis limits

    fprintf('\n========================================\n');

    fprintf('Y-AXIS LIMITS: %s\n', sample_name);

    fprintf('========================================\n');

    if use_special

        fprintf('Common Y-axis (%d subplots):\n', ...
            nRows*nCh-1);

    else

        fprintf('Common Y-axis (%d subplots):\n', ...
            nRows*nCh);

    end

    fprintf('Minimum: %g\n', global_ylims(1));

    fprintf('Maximum: %g\n', global_ylims(2));

    if use_special

        fprintf('\nIndependent Y-axis:\n');

        fprintf('%s | Session %d | %s\n', ...
            char(special_type), ...
            special_session, ...
            char(special_channel));

        fprintf('Minimum: %g\n', special_ylims(1));

        fprintf('Maximum: %g\n', special_ylims(2));

    end

    fprintf('========================================\n\n');

    %% ==================== CREATE FIGURE =================

    fig = figure( ...
        'Color', 'w', ...
        'Units', 'centimeters', ...
        'Position', [1 1 fig_width fig_height], ...
        'Renderer', 'painters', ...
        'InvertHardcopy', 'off', ...
        'Name', sample_name, ...
        'NumberTitle', 'off');

    legend_handles = gobjects(1,2);

    ax_handles = gobjects(nRows,nCh);

    %% ======================== PLOTTING ==================

    for r = 1:nRows

        y = 1-top-r*plotH-(r-1)*rowGap;

        %% Row title

        annotation(fig, 'textbox', ...
            [left, y+plotH+0.021, ...
             1-left-right, 0.016], ...
            'String', char(row_titles(r)), ...
            'EdgeColor', 'none', ...
            'HorizontalAlignment', 'center', ...
            'VerticalAlignment', 'middle', ...
            'FontName', 'Arial', ...
            'FontSize', 11, ...
            'FontWeight', 'bold', ...
            'Interpreter', 'none', ...
            'Margin', 0);

        %% Plot individual channels

        for ch = 1:nCh

            x = left+(ch-1)*(plotW+colGap);

            ax = axes( ...
                'Parent', fig, ...
                'Units', 'normalized', ...
                'Position', [x y plotW plotH]);

            ax_handles(r,ch) = ax;

            hold(ax, 'on');

            d = plotData(r,ch);

            t = d.t;

            %% Exceptional subplot
            %
            % TRUE only for S2-D1 in Localizer S2
            % of the FULL SAMPLE.
            %
            % Always FALSE for subgroup.

            is_special = use_special && ...
                (r == special_row && ch == special_ch);

            %% HbO SEM shading

            fill(ax, ...
                [t fliplr(t)], ...
                [d.mean_hbo+d.sem_hbo, ...
                 fliplr(d.mean_hbo-d.sem_hbo)], ...
                orange_shade, ...
                'EdgeColor', 'none', ...
                'HandleVisibility', 'off');

            %% HbR SEM shading

            fill(ax, ...
                [t fliplr(t)], ...
                [d.mean_hbr+d.sem_hbr, ...
                 fliplr(d.mean_hbr-d.sem_hbr)], ...
                blue_shade, ...
                'EdgeColor', 'none', ...
                'HandleVisibility', 'off');

            %% Reference lines

            yline(ax, 0, 'k-', ...
                'LineWidth', 0.6, ...
                'HandleVisibility', 'off');

            xline(ax, 0, 'k-', ...
                'LineWidth', 0.6, ...
                'HandleVisibility', 'off');

            xline(ax, 15, 'k-', ...
                'LineWidth', 0.6, ...
                'HandleVisibility', 'off');

            %% HbO mean

            h1 = plot(ax, t, d.mean_hbo, ...
                'Color', orange, ...
                'LineStyle', '-', ...
                'LineWidth', 1.5);

            %% HbR mean

            h2 = plot(ax, t, d.mean_hbr, ...
                'Color', blue, ...
                'LineStyle', '-.', ...
                'LineWidth', 1.5);

            %% Y-axis limits

            if is_special

                % Full sample: independent Y-axis
                % for S2-D1 in Localizer Session 2.

                ylim(ax, special_ylims);

            else

                % Common Y-axis.
                % Applied to all 49 subgroup subplots.

                ylim(ax, global_ylims);

            end

            %% Common X-axis

            xlim(ax, [-pre_sec post_sec]);

            xticks(ax, [-5 0 15 25]);

            %% Axis appearance

            set(ax, ...
                'FontName', 'Arial', ...
                'FontSize', 8, ...
                'Color', 'w', ...
                'Box', 'off', ...
                'TickDir', 'out', ...
                'LineWidth', 0.7, ...
                'TickLength', [0.018 0.018], ...
                'Layer', 'top', ...
                'Clipping', 'on');

            %% Channel title above EVERY subplot

            if is_special

                % Asterisk only for the full sample.

                channel_title = ...
                    [char(custom_labels(ch)) '*'];

            else

                % No asterisk for subgroup.

                channel_title = char(custom_labels(ch));

            end

            title(ax, channel_title, ...
                'FontName', 'Arial', ...
                'FontSize', 9, ...
                'FontWeight', 'bold', ...
                'Interpreter', 'none');

            %% Y-axis tick labels
            %
            % Show numerical labels in the first row.
            % Also show labels for exceptional subplot,
            % but only in the full-sample figure.

            if is_special

                ax.YTickLabelMode = 'auto';

            elseif r ~= 1

                ax.YTickLabel = [];

                ax.YAxis.Exponent = 0;

            end

            %% X-axis labels
            %
            % Show time labels only in the final row.

            if r ~= nRows

                ax.XTickLabel = [];

            else

                xlabel(ax, 'Time (s)', ...
                    'FontWeight', 'bold', ...
                    'FontSize', 9);

            end

            %% Y-axis title

            if ch == 1

                ylabel(ax, '\Delta Hb', ...
                    'FontWeight', 'bold', ...
                    'FontSize', 9);

            end

            %% Legend handles

            if r == 1 && ch == 1

                legend_handles = [h1 h2];

            end

        end

    end

    %% ==================== LINK COMMON AXES ==============
    %
    % FULL SAMPLE:
    %   Link 48 subplots.
    %   Exclude S2-D1 in Localizer Session 2.
    %
    % SUBGROUP:
    %   Link all 49 subplots.

    common_mask = true(nRows, nCh);

    if use_special

        common_mask(special_row, special_ch) = false;

    end

    common_axes = ax_handles(common_mask);

    %% Link common axes

    linkaxes(common_axes, 'y');

    %% Explicitly enforce common Y-axis limits

    ylim(common_axes(1), global_ylims);

    %% Identical Y-axis tick positions

    common_yticks = yticks(common_axes(1));

    for k = 1:numel(common_axes)

        yticks(common_axes(k), common_yticks);

    end

    %% Preserve independent Y-axis ONLY for full sample

    if use_special

        special_ax = ax_handles(special_row, special_ch);

        ylim(special_ax, special_ylims);

        special_ax.YTickMode = 'auto';

        special_ax.YTickLabelMode = 'auto';

    end

    %% ======================== LEGEND ====================

    lgd = legend( ...
        ax_handles(1,1), ...
        legend_handles, ...
        {'HbO', 'HbR'}, ...
        'Orientation', 'horizontal', ...
        'FontName', 'Arial', ...
        'FontSize', 10, ...
        'Box', 'off');

    lgd.Units = 'normalized';

    lgd.Position = [0.025 0.974 0.15 0.020];

    %% Restore first axes position

    first_y = 1-top-plotH;

    ax_handles(1,1).Position = ...
        [left first_y plotW plotH];

    %% ====================== EXPORT ======================

    png_file = fullfile(PATHOUT, [base_name '.png']);

    pdf_file = fullfile(PATHOUT, [base_name '.pdf']);

    svg_file = fullfile(PATHOUT, [base_name '.svg']);

    %% Set exact physical dimensions for print exports

    set(fig, ...
        'PaperUnits', 'centimeters', ...
        'PaperSize', [fig_width fig_height], ...
        'PaperPosition', [0 0 fig_width fig_height], ...
        'PaperPositionMode', 'manual');

    drawnow;

    %% PNG: 600 PPI

    exportgraphics(fig, png_file, ...
        'Resolution', export_resolution, ...
        'BackgroundColor', 'white');

    %% PDF: vector graphics

    exportgraphics(fig, pdf_file, ...
        'ContentType', 'vector', ...
        'BackgroundColor', 'white');

    %% SVG: vector graphics

    print(fig, svg_file, '-dsvg', '-painters');

    %% ===================== CONFIRMATION =================

    fprintf('\n========================================\n');

    fprintf('SUCCESSFULLY EXPORTED: %s\n', sample_name);

    fprintf('========================================\n');

    fprintf('\nPNG (600 PPI):\n%s\n\n', png_file);

    fprintf('PDF (vector):\n%s\n\n', pdf_file);

    fprintf('SVG (vector):\n%s\n\n', svg_file);

    fprintf('Output directory:\n%s\n\n', PATHOUT);

    fprintf('Common Y-axis limits: [%g, %g]\n', ...
        global_ylims(1), global_ylims(2));

    fprintf('\n%d subplots share the same Y-axis.\n', ...
        numel(common_axes));

    if use_special

        fprintf('Independent Y-axis limits: [%g, %g]\n', ...
            special_ylims(1), special_ylims(2));

        fprintf('Independent subplot: %s | Session %d | %s\n', ...
            char(special_type), ...
            special_session, ...
            char(special_channel));

    else

        fprintf('No independent subplot.\n');

    end

    %% Display participant counts across sessions

    fprintf('\nPARTICIPANT COUNTS:\n');

    for r = 1:nRows

        fprintf('%s: N = %d, Records = %d\n', ...
            char(row_titles(r)), ...
            participant_counts(r), ...
            record_counts(r));

    end

    %% Store Y-axis limits and participant counts
    % Useful for comparing full sample and subgroup
    % after both figures have been generated.

    results(sample).sample_name = sample_name;

    results(sample).global_ylims = global_ylims;

    results(sample).special_ylims = special_ylims;

    results(sample).participant_counts = participant_counts;

    results(sample).record_counts = record_counts;

    results(sample).png_file = png_file;

    results(sample).pdf_file = pdf_file;

    results(sample).svg_file = svg_file;

end

%% =======================================================
% FINAL SUMMARY
% ========================================================

fprintf('\n\n');
fprintf('========================================\n');
fprintf('ALL FIGURES SUCCESSFULLY GENERATED\n');
fprintf('========================================\n');

fprintf('\nFULL SAMPLE:\n');

fprintf('48 subplots share the same Y-axis.\n');

fprintf('S2-D1 in Localizer Session 2 is independent.\n');

fprintf('Common Y-axis: [%g, %g]\n', ...
    results(1).global_ylims(1), ...
    results(1).global_ylims(2));

fprintf('Independent Y-axis: [%g, %g]\n', ...
    results(1).special_ylims(1), ...
    results(1).special_ylims(2));

fprintf('\nSUBGROUP (N = %d):\n', nSelected);

fprintf('All 49 subplots share the same Y-axis.\n');

fprintf('No independent subplot.\n');

fprintf('Common Y-axis: [%g, %g]\n', ...
    results(2).global_ylims(1), ...
    results(2).global_ylims(2));

fprintf('\nOutput directory:\n%s\n', PATHOUT);

fprintf('========================================\n');

%% Optional: open output folder automatically
% Uncomment the following line if desired.

% winopen(PATHOUT);

%% ===================== LOCAL FUNCTION ==================
%
% Calculate Y-axis limits using mean signals only.
% Includes zero and adds the specified padding.
%
% Keep this function at the end of the script.

function yl = calculate_ylims(values, symmetric_yaxis, y_padding)

    values = values(isfinite(values));

    if isempty(values)

        warning('No finite mean values found for Y-axis calculation.');

        yl = [-1e-6 1e-6];

        return;

    end

    %% Include zero so the baseline remains visible

    ymin = min([values, 0]);

    ymax = max([values, 0]);

    if symmetric_yaxis

        %% Symmetric Y-axis around zero

        max_abs = max(abs([ymin ymax]));

        if max_abs == 0

            max_abs = 1e-6;

        end

        max_abs = max_abs * (1 + y_padding);

        yl = [-max_abs max_abs];

    else

        %% Tighter asymmetric Y-axis

        yrange = ymax - ymin;

        if yrange == 0

            yl = [-1e-6 1e-6];

        else

            padding = yrange * y_padding;

            yl = [ymin-padding, ymax+padding];

        end

    end

end