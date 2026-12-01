
%% ========================================================================
% Extract HbR GLM betas using independent localizer-run channel selection
%
% Selection 1:
%   Best 3 channels from Localizer Run 1
%   Extract betas from Loc1, Loc2, NFB1, NFB2, NFB3
%
% Selection 2:
%   Best 3 channels from Localizer Run 2
%   Extract betas from Loc1, Loc2, NFB1, NFB2, NFB3
%
% Output:
%   HbR_selection_LocalizerRun1.xlsx
%   HbR_selection_LocalizerRun2.xlsx
%
% Each row = one participant in one session
% Each beta = mean across the 3 selected channels
%
% MATLAB R2021b
%% ========================================================================

clear; close all; clc;

%% 1. PARAMETERS AND PATHS

sessions = 1:3;
N_CHAN_SEL = 3;
COND = 'PMI:01';

ROOT = ...
    'C:\Users\mgeorgiou\OneDrive - Uniklinik RWTH Aachen\Dokumente\fNIRS_feasibility\fnirs-tsi-offline-scripts-main';

% Saved localizer channel selections
LOCALIZER_RT_BASE = fullfile(ROOT, 'data', 'Matlab', 'Localizer');

% GLM results
GLM_BASE = fullfile(ROOT, 'tsi', 'data', 'preprocessed');

% Excel output paths
outfile_run1 = fullfile(ROOT, ...
    'HbR_selection_LocalizerRun1.xlsx');

outfile_run2 = fullfile(ROOT, ...
    'HbR_selection_LocalizerRun2.xlsx');

%% 2. INITIALIZE RESULTS

results_run1 = struct([]);
results_run2 = struct([]);

row = 0;

%% 3. LOOP THROUGH SESSIONS

for s = sessions

    fprintf('\n========== SESSION %d ==========\n', s);

    % Localizer GLM file
    loc_file = fullfile(GLM_BASE, 'Localizer', ...
        sprintf('S%d', s), 'PMI_Localizer_GLM.mat');

    % NFB GLM file
    nfb_file = fullfile(GLM_BASE, 'NFB', ...
        sprintf('S%d', s), 'PMI_NFB_GLM.mat');

    % Check files
    if ~isfile(loc_file) || ~isfile(nfb_file)
        warning('Missing GLM file(s) for Session %d. Skipping.', s);
        continue;
    end

    %% 4. LOAD GLM RESULTS

    loc_data = load(loc_file, 'SubjStats_pruned');
    nfb_data = load(nfb_file, 'SubjStats_pruned');

    loc_stats = loc_data.SubjStats_pruned;
    nfb_stats = nfb_data.SubjStats_pruned;

    %% 5. FIND PARTICIPANTS

    session_path = fullfile(LOCALIZER_RT_BASE, sprintf('S%d', s));

    participants = dir(fullfile(session_path, 'P*'));
    participants = participants([participants.isdir]);

    for p = 1:numel(participants)

        pname = participants(p).name;

        fprintf('\nProcessing %s - Session %d\n', pname, s);

        %% 6. LOAD RUNWISE CHANNEL SELECTIONS

        selection_file = fullfile(session_path, pname, ...
            'localizer_runwise_selection.mat');

        if ~isfile(selection_file)
            warning('Selection file missing: %s, S%d', pname, s);
            continue;
        end

        selection = load(selection_file);

        % Sorted channel indices (TSI indexing)
        chans_run1 = selection.NFB_chans_run1(:);
        chans_run2 = selection.NFB_chans_run2(:);

        % Exclude channels with NaN beta values in the selection run
        valid1 = ~isnan(selection.betas_run1_sorted(:));
        valid2 = ~isnan(selection.betas_run2_sorted(:));

        chans_run1 = chans_run1(valid1);
        chans_run2 = chans_run2(valid2);

        % Check sufficient channels
        if numel(chans_run1) < N_CHAN_SEL || ...
           numel(chans_run2) < N_CHAN_SEL

            warning('Fewer than 3 valid channels: %s, S%d', pname, s);
            continue;
        end

        % Three most negative channels selected independently
        chans_run1 = chans_run1(1:N_CHAN_SEL);
        chans_run2 = chans_run2(1:N_CHAN_SEL);

        %% 7. FIND PARTICIPANT RUNS IN GLM OUTPUTS

        loc_idx = findParticipantRuns(loc_stats, pname);
        nfb_idx = findParticipantRuns(nfb_stats, pname);

        % Expected: 2 localizer runs and 3 NFB runs
        if numel(loc_idx) ~= 2 || numel(nfb_idx) ~= 3

            warning(['Expected 2 localizer and 3 NFB runs for ' ...
                '%s, S%d; found %d and %d. Skipping.'], ...
                pname, s, numel(loc_idx), numel(nfb_idx));

            continue;
        end

        loc_runs = loc_stats(loc_idx);
        nfb_runs = nfb_stats(nfb_idx);

        %% 8. EXTRACT HbR BETAS FROM ALL FIVE RUNS

        % Order:
        % 1 = Localizer Run 1
        % 2 = Localizer Run 2
        % 3 = NFB Run 1
        % 4 = NFB Run 2
        % 5 = NFB Run 3

        all_runs = [loc_runs(:); nfb_runs(:)];

        beta_matrix = [];

        for r = 1:5

            variables = all_runs(r).variables;

            idx_hbr = find( ...
                strcmp(variables.type, 'hbr') & ...
                strcmp(variables.cond, COND));

            beta_vector = all_runs(r).beta(idx_hbr);

            if r == 1
                beta_matrix = NaN(numel(beta_vector), 5);
            end

            if numel(beta_vector) ~= size(beta_matrix, 1)
                error(['HbR channel count differs across runs ' ...
                    'for %s, Session %d.'], pname, s);
            end

            beta_matrix(:, r) = beta_vector(:);

        end

        %% 9. SELECTION BASED ON LOCALIZER RUN 1

        % Same three channels across all five runs
        selected_betas_run1 = beta_matrix(chans_run1, :);

        % Mean across three selected channels
        avg_run1 = mean(selected_betas_run1, 1, 'omitnan');

        %% 10. SELECTION BASED ON LOCALIZER RUN 2

        selected_betas_run2 = beta_matrix(chans_run2, :);

        avg_run2 = mean(selected_betas_run2, 1, 'omitnan');

        %% 11. STORE RESULTS SEPARATELY

        row = row + 1;

        % Selection based on Localizer Run 1
        results_run1(row).Participant = pname;
        results_run1(row).Session = s;
        results_run1(row).Loc1 = avg_run1(1);
        results_run1(row).Loc2 = avg_run1(2);
        results_run1(row).NFB1 = avg_run1(3);
        results_run1(row).NFB2 = avg_run1(4);
        results_run1(row).NFB3 = avg_run1(5);

        % Selection based on Localizer Run 2
        results_run2(row).Participant = pname;
        results_run2(row).Session = s;
        results_run2(row).Loc1 = avg_run2(1);
        results_run2(row).Loc2 = avg_run2(2);
        results_run2(row).NFB1 = avg_run2(3);
        results_run2(row).NFB2 = avg_run2(4);
        results_run2(row).NFB3 = avg_run2(5);

        fprintf('Completed %s - Session %d\n', pname, s);

    end
end

%% 12. EXPORT TWO EXCEL FILES

if isempty(results_run1)

    warning('No participant data were extracted.');

else

    T_run1 = struct2table(results_run1);
    T_run2 = struct2table(results_run2);

    % Sort participants numerically, then by session
    participant_num = cellfun(@(x) str2double( ...
        regexp(x, '\d+', 'match', 'once')), T_run1.Participant);

    T_run1.ParticipantNumber = participant_num;
    T_run2.ParticipantNumber = participant_num;

    T_run1 = sortrows(T_run1, {'ParticipantNumber', 'Session'});
    T_run2 = sortrows(T_run2, {'ParticipantNumber', 'Session'});

    T_run1.ParticipantNumber = [];
    T_run2.ParticipantNumber = [];

    % Save Excel files
    writetable(T_run1, outfile_run1);
    writetable(T_run2, outfile_run2);

    fprintf('\n========================================\n');
    fprintf('EXTRACTION COMPLETED\n');
    fprintf('========================================\n');

    fprintf('\nRun 1 selection saved to:\n%s\n', outfile_run1);
    fprintf('\nRun 2 selection saved to:\n%s\n', outfile_run2);

end

%% ========================================================================
% LOCAL FUNCTION: FIND PARTICIPANT RUNS
%% ========================================================================

function indices = findParticipantRuns(stats, participant_name)

    indices = [];

    target_id = str2double(regexp( ...
        participant_name, '\d+', 'match', 'once'));

    for k = 1:numel(stats)

        desc = char(string(stats(k).description));

        match = regexp(desc, 'P0*(\d+)', 'tokens', 'once');

        if isempty(match)
            continue;
        end

        current_id = str2double(match{1});

        if current_id == target_id
            indices(end+1) = k;
        end

    end

end



%% ========================================================================
% BOXPLOTS: HbR GLM betas across all five runs
%
% Figure 1: Channels selected from Localizer Run 1
% Figure 2: Channels selected from Localizer Run 2
%
% Runs:
%   Loc1, Loc2, NFB1, NFB2, NFB3
%
% Beta values averaged across Sessions 1-3 for each participant
%
% No participant connecting lines
%% ========================================================================

clear; close all; clc;

%% ========================================================================
% 1. PATHS AND PARAMETERS
%% ========================================================================

ROOT = ...
    'C:\Users\mgeorgiou\OneDrive - Uniklinik RWTH Aachen\Dokumente\fNIRS_feasibility\fnirs-tsi-offline-scripts-main';

files = {
    'HbR_selection_LocalizerRun1_restructured.xlsx'
    'HbR_selection_LocalizerRun2_restructured.xlsx'
};

titles = {
    'Channel selection based on Localizer Run 1'
    'Channel selection based on Localizer Run 2'
};

sessions = 1:3;

run_names = {'Loc1', 'Loc2', 'NFB1', 'NFB2', 'NFB3'};

%% ========================================================================
% 2. LOOP THROUGH CHANNEL SELECTION METHODS
%% ========================================================================

for f = 1:2

    % Load Excel table
    input_file = fullfile(ROOT, files{f});
    T = readtable(input_file);

    nParticipants = height(T);

    % Initialize matrix:
    % Rows = participants
    % Columns = five runs
    beta_matrix = NaN(nParticipants, 5);

    %% ====================================================================
    % 3. AVERAGE EACH RUN ACROSS SESSIONS
    %% ====================================================================

    for r = 1:5

        cols = {};

        for s = sessions

            if r <= 2

                % Localizer Run 1 or 2
                colname = sprintf('Loc_S%d_R%d', s, r);

            else

                % NFB Run 1, 2, or 3
                colname = sprintf('NFB_S%d_R%d', s, r-2);

            end

            cols{end+1} = colname;

        end

        % Mean across sessions for each participant
        beta_matrix(:,r) = mean(T{:,cols}, 2, 'omitnan');

    end

    %% ====================================================================
    % 4. CREATE BOXPLOTS
    %% ====================================================================

    figure('Color', 'w', ...
           'Position', [200 200 900 500]);

    boxplot(beta_matrix, ...
        'Labels', run_names);

    hold on;

    % Horizontal reference line at zero
    yline(0, '--k', 'LineWidth', 1);

    % Axis labels
    xlabel('Run', 'FontSize', 12);
    ylabel('Mean HbR GLM beta', 'FontSize', 12);

    % Figure title
    title(titles{f}, 'FontSize', 14);

    % Formatting
    set(gca, 'FontSize', 11);
    grid on;
    box off;

    %% ====================================================================
    % 5. SAVE FIGURES
    %% ====================================================================

    output_name = sprintf('HbR_allruns_selection_Run%d', f);

    % Save PNG
    saveas(gcf, fullfile(ROOT, [output_name '.png']));

    % Save editable MATLAB figure
    savefig(gcf, fullfile(ROOT, [output_name '.fig']));

    %% ====================================================================
    % 6. DISPLAY DESCRIPTIVE STATISTICS
    %% ====================================================================

    fprintf('\n========================================\n');
    fprintf('%s\n', titles{f});
    fprintf('========================================\n');

    for r = 1:5

        values = beta_matrix(:,r);

        % Remove missing values
        values = values(~isnan(values));

        fprintf('%s: Mean = %.4f, SD = %.4f, n = %d\n', ...
            run_names{r}, ...
            mean(values), ...
            std(values), ...
            numel(values));

    end

end

fprintf('\nAll boxplots created and saved successfully.\n');

