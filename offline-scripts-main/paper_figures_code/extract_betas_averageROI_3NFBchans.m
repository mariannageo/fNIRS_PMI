%% ========================================================================
%  Extract GLM betas from individualized NFB channels (Localizer & NFB)
% ========================================================================
%
% MATLAB version: R2021b
%
% Description:
% This script extracts HbR GLM betas from individualized NFB channels
% for both Localizer and Neurofeedback (NFB) sessions. For each participant,
% the script selects the best channels, averages beta values across ROIs (dlpfc, pre-sma) andruns,
% and organizes the results into a structured table.
%
% Output:
% - A table where:
%   Column 1: Participant ID
%   Remaining columns: Mean beta values from the 3 best channels
%   across sessions and runs (per Condition).
%
% Notes:
% - Localizer and NFB outputs should be concatenated manually for
%   downstream statistical analysis.
% - HbR extraction is enabled by default.
% - HbO extraction code is available but commented out.
%
% % Created by Marianna Georgiou
% Department of Psychiatry, Psychotherapy and Psychosomatics, University
% Hospital RWTH Aachen, Aachen, Germany
% email: mariannag43@gmail.com
%% ========================================================================



clear all; close all; clc;

%Adjust these two parameters as needed
mod = 'Localizer'; % 'Localizer' or 'NFB'
sessions = 4; % 3 for NFB, 4 for Localizer (4th = post-training localizer)
chromo = 'hbr';

%% ========================================================================
%% 1. Setup paths and parameters
%% ========================================================================

% NOTE: adapt paths to local environment
RT_PATH_og = 'C:\Users\mgeorgiou\OneDrive - Uniklinik RWTH Aachen\Desktop\PMI_SUBMISSION\PMI_CODE_DATA\data\online_processed_TSI_data\NFB\S';
MAINPATH = 'C:\Users\mgeorgiou\OneDrive - Uniklinik RWTH Aachen\Desktop\PMI_SUBMISSION\PMI_CODE_DATA\post-processed_tsi_data\data\preprocessed\';


resultsMap = containers.Map();
dlpfc_chans = [4; 5; 6; 16];
presma_chans = [8; 9; 10];
%% ========================================================================
%% 2. Extract best channels per participant
%% ========================================================================

for s = 1:sessions
    if s == 4
       RT_PATH = [RT_PATH_og num2str(3)]
    else
        RT_PATH = [RT_PATH_og num2str(s)];
    end

    cd(RT_PATH)

    participants = dir('P*');   % participant folders (P01, P02, ...)
    participants = participants([participants.isdir]);

    bestChanDict = containers.Map();

    for p = 1:length(participants)

        pname = participants(p).name;
        ppath = fullfile(RT_PATH, pname);

        cd(ppath)
        load(dir('rt*').name);

        % best channels defined during NFB training
        best_chans = NFB_settings_online.channels;
        bestChanDict(pname) = best_chans;

    end

    %% ====================================================================
    %% 3. Load GLM data
    %% ====================================================================

    BETAS_PATH = [MAINPATH mod '\S' num2str(s)];
    cd(BETAS_PATH)

    if mod == "Localizer"
        load("PMI_Localizer_GLM.mat")
        runs_per_participant = 2;
    else
        load("PMI_NFB_GLM.mat")
        runs_per_participant = 3;
    end

    %% ====================================================================
    %% 4. Extract betas (HbR, selected condition)
    %% ====================================================================

    COND = 'PMI:01';

    % HbR index for selected condition
    idx_hbr = find(strcmp(SubjStats_pruned(1,1).variables.type, chromo) & ...
        strcmp(SubjStats_pruned(1,1).variables.cond, COND));

    % IMPORTANT:
    % assumes SubjStats_pruned is ordered by participant in blocks of
    % size runs_per_participant

    for p = 1:24

        start_idx = (p-1)*runs_per_participant + 1;
        end_idx   = start_idx + runs_per_participant - 1;

        selected_runs = SubjStats_pruned(start_idx:end_idx);
        desc = selected_runs(1,1).description;

        % extract participant ID (e.g., P01, P12)
        match = regexp(desc, 'P\d{1,2}', 'match');
        participant_name = match{1}
        if strcmp(participant_name, 'P28')
            continue;
        end

        % reset per participant
        betas_hbr_loc = [];

        for n = 1:length(selected_runs)

            % extract HbR betas per run
            betas_hbr_loc(:, n) = selected_runs(1,n).beta(idx_hbr);

        end

        % Channels belonging to each region
        bestChans = bestChanDict(participant_name);

        best_dlpfc = bestChans(ismember(bestChans, dlpfc_chans))
        best_presma = bestChans(ismember(bestChans, presma_chans))

        % DLPFC
        if ~isempty(best_dlpfc)
            best_dlpfc_runbetas = betas_hbr_loc(best_dlpfc, :)
            avg_betas_dlpfc = mean(best_dlpfc_runbetas(:))
        else
            avg_betas_dlpfc = [];
        end

        % preSMA
        if ~isempty(best_presma)
            best_presma_runbetas = betas_hbr_loc(best_presma, :)
            avg_betas_presma = mean(best_presma_runbetas(:))
        else
            avg_betas_presma = [];
        end


        % average across selected channels
        %avg_betas = mean(best_runbetas, 1);

         %% ================================================================
        %% 5. Aggregate results
        %% ================================================================

        if ~isKey(resultsMap, participant_name)
            entry.Participant = participant_name;
        else
            entry = resultsMap(participant_name);
        end

        % store session/run averages
        colname_dlpfc = sprintf('%s_S%d_dlpfc', mod, s);
        colname_presma = sprintf('%s_S%d_presma', mod, s);
        
        entry.(colname_dlpfc) = avg_betas_dlpfc;
        entry.(colname_presma) = avg_betas_presma;

        resultsMap(participant_name) = entry;

    end
end

%% ========================================================================
%% 6. Save output
%% ========================================================================

keysList = keys(resultsMap);
results = cellfun(@(k) resultsMap(k), keysList, 'UniformOutput', false);
results = [results{:}];

T = struct2table(results);

outfile = fullfile('C:\Users\mgeorgiou\OneDrive - Uniklinik RWTH Aachen\Desktop\PMI_SUBMISSION\PMI_CODE_DATA\extra_analysis_not_incl\tables', ...
                   ['mean3best_ROIs_' chromo '_betas_1-4' mod '.xlsx']);

writetable(T, outfile);

disp(['Saved: ' outfile]);
