function make_openneuro_figure2(root, outdir)
% MAKE_OPENNEURO_FIGURE2 Recreate the four-panel OpenNeuro DCM Figure 2.
%
% Panels A-C use locally generated CSV files. Panel D displays PUBLISHED
% DataLad rerun evidence from figure2_provenance.tsv; it does NOT claim
% that rerun has been performed in the current checkout.
%
% Usage (from the superdataset root):
%   addpath(fullfile(pwd,'code','visualisation'));
%   make_openneuro_figure2(pwd);
%
% Requirements: MATLAB R2023a or later (readmatrix, tiledlayout,
% exportgraphics); no SPM graphical functions are used.

if nargin < 1 || isempty(root), root = pwd; end
root = char(root);
if nargin < 2 || isempty(outdir)
    outdir = fullfile(fileparts(root),'figure2_output');
end
outdir = char(outdir);
assert(isfolder(root), 'Pipeline directory not found: %s', root);
if ~isfolder(outdir), mkdir(outdir); end

nodes = {'IFJL','IFJR','aINSL','aINSR','SMAL','SMAR'};
TR = 0.75;
boldfile = fullfile(root,'bolds','results','bold_signals', ...
    'sub-0001_emdn_bold_signals_mni.csv');
dcmfile = fullfile(root,'dcm','dcm_output','dcm_matrices', ...
    'spDCM_sub-0001_emdn_Amatrix.csv');
pebfile = fullfile(root,'peb','peb_results','emdn', ...
    'bma_A_emdn_Intercept.csv');
manifest = fullfile(fileparts(mfilename('fullpath')), 'figure2_provenance.tsv');

assert(isfile(boldfile), 'Missing computed BOLD CSV: %s',boldfile);
assert(isfile(dcmfile), 'Missing computed DCM CSV: %s',dcmfile);
assert(isfile(pebfile), 'Missing computed PEB CSV: %s',pebfile);
Y = readmatrix(boldfile); A = readmatrix(dcmfile); BMA = readmatrix(pebfile);
assert(isequal(size(Y),[480 6]), 'BOLD CSV must be 480 x 6.');
assert(isequal(size(A),[6 6]), 'DCM CSV must be 6 x 6.');
assert(isequal(size(BMA),[6 6]), 'PEB CSV must be 6 x 6.');
assert(all(isfinite([Y(:); A(:); BMA(:)])), 'Nonfinite input values.');
P = loadProvenance(manifest);

fig = figure('Color','w','Units','centimeters', ...
    'Position',[2 2 24 19],'Renderer','painters','Visible','off');
cleanup = onCleanup(@() close(fig));
tl = tiledlayout(fig,2,2,'TileSpacing','loose','Padding','compact');
fontName = 'Arial';

% A: Standardized, vertically separated regional BOLD traces
axA = nexttile(tl,1); hold(axA,'on');
t = (0:size(Y,1)-1)*TR;
sd = std(Y,0,1);
assert(all(sd>0), 'BOLD time series has a zero-variance region.');
Z = (Y-mean(Y,1))./sd;
spacing = 5; offsets = (5:-1:0)*spacing;
lineColors = lines(6);
for k=1:6
    plot(axA,t,Z(:,k)+offsets(k),'Color',lineColors(k,:), ...
        'LineWidth',0.75);
end
[sortedOffsets, sortIdx] = sort(offsets);
set(axA,'YTick',sortedOffsets,'YTickLabel',nodes(sortIdx), ...
    'YLim',[-4 29],'XLim',[0 t(end)],'FontName',fontName, ...
    'FontSize',9,'TickDir','out','Box','off');
xlabel(axA,'Time (s)'); ylabel(axA,'eMDN region');
title(axA,'A  Regional BOLD signals','FontWeight','bold','FontSize',12);
text(axA,0.01,0.02, ...
    'sub-0001 | 480 volumes | z-scored, vertically offset', ...
    'Units','normalized','FontSize',8,'Color',[.35 .35 .35]);

% Common diverging scale for subject and group A matrices
maxAbs = max(abs([A(:);BMA(:)]));
assert(maxAbs>0,'Both connectivity matrices are zero.');
half=128;
blue=[.16 .36 .65]; white=[1 1 1]; red=[.73 .22 .21];
map1=[linspace(blue(1),white(1),half)', ...
      linspace(blue(2),white(2),half)', ...
      linspace(blue(3),white(3),half)'];
map2=[linspace(white(1),red(1),half)', ...
      linspace(white(2),red(2),half)', ...
      linspace(white(3),red(3),half)'];
divmap=[map1;map2];

% B: Subject DCM A matrix
axB = nexttile(tl,2); imagesc(axB,A); axis(axB,'image');
colormap(axB,divmap); clim(axB,[-maxAbs maxAbs]);
set(axB,'XTick',1:6,'XTickLabel',nodes, ...
    'YTick',1:6,'YTickLabel',nodes,'FontName',fontName, ...
    'FontSize',9,'TickDir','out','Box','off');
xtickangle(axB,45); xlabel(axB,'Column region'); ylabel(axB,'Row region');
title(axB,'B  Subject-level spectral DCM', ...
    'FontWeight','bold','FontSize',12);
cbB = colorbar(axB); cbB.Label.String='A-matrix estimate';
addMatrixGrid(axB,6);

% C: Group BMA A matrix
axC = nexttile(tl,3); imagesc(axC,BMA); axis(axC,'image');
colormap(axC,divmap); clim(axC,[-maxAbs maxAbs]);
set(axC,'XTick',1:6,'XTickLabel',nodes, ...
    'YTick',1:6,'YTickLabel',nodes,'FontName',fontName, ...
    'FontSize',9,'TickDir','out','Box','off');
xtickangle(axC,45); xlabel(axC,'Column region'); ylabel(axC,'Row region');
title(axC,'C  Group-level PEB / BMA (n = 20)', ...
    'FontWeight','bold','FontSize',12);
cbC = colorbar(axC); cbC.Label.String='BMA A-matrix estimate';
addMatrixGrid(axC,6);

% D: Published original/replay provenance (not newly rerun)
axD = nexttile(tl,4); cla(axD); axis(axD,[0 1 0 1]);
axis(axD,'off'); hold(axD,'on');
title(axD,'D  DataLad provenance replay', ...
    'FontWeight','bold','FontSize',12);
drawReplay(axD,0.03,'Spectral DCM',P.DCM);
drawReplay(axD,0.52,'One-group PEB',P.PEB);
text(axD,.5,.08,'Verified DataLad rerun provenance', ...
    'HorizontalAlignment','center','FontSize',8, ...
    'Color',[.35 .35 .35]);
text(axD,.5,.025,'Full SHA-256 values: figure2_provenance.tsv', ...
    'HorizontalAlignment','center','FontSize',7, ...
    'Color',[.35 .35 .35]);

exportgraphics(fig,fullfile(outdir,'Figure2_OpenNeuro_DCM.pdf'), ...
    'ContentType','vector');
exportgraphics(fig,fullfile(outdir,'Figure2_OpenNeuro_DCM.png'), ...
    'Resolution',400);
exportgraphics(axA,fullfile(outdir,'Figure2A_BOLD.png'),'Resolution',400);
exportgraphics(axB,fullfile(outdir,'Figure2B_DCM.png'),'Resolution',400);
exportgraphics(axC,fullfile(outdir,'Figure2C_PEB.png'),'Resolution',400);
exportgraphics(axD,fullfile(outdir,'Figure2D_DataLad.png'),'Resolution',400);

% Export complete publication evidence alongside rendered figure
copyfile(manifest,fullfile(outdir,'figure2_provenance.tsv'));
fprintf('Figure 2 exported to: %s\n',outdir);
fprintf('Panel D uses published SHA-256 evidence, not local rerun verification.\n');
end

function P = loadProvenance(filename)
assert(isfile(filename),'Missing provenance TSV: %s',filename);
lines = readlines(filename);
lines = lines(strlength(strtrim(lines))>0);
assert(numel(lines)>=3,'Expected header and two provenance rows.');
expected = ["analysis","original_commit","rerun_commit", ...
            "output_path","sha256"];
header = split(lines(1),sprintf('\t'));
assert(isequal(header(:)',expected),'Unexpected TSV header.');
P = struct();
for k=2:numel(lines)
    fields=split(lines(k),sprintf('\t'));
    assert(numel(fields)==5,'Malformed provenance TSV row %d.',k);
    key=char(fields(1));
    assert(any(strcmp(key,{'DCM','PEB'})), ...
        'Unexpected provenance analysis: %s',key);
    record=struct('original',char(fields(2)), ...
        'rerun',char(fields(3)), ...
        'output',char(fields(4)), ...
        'sha256',lower(char(fields(5))));
    assert(~isempty(regexp(record.sha256,'^[0-9a-f]{64}$','once')), ...
        'Invalid SHA-256 for %s',key);
    assert(~isfield(P,key),'Duplicate provenance record: %s',key);
    P.(key)=record;
end
assert(isfield(P,'DCM') && isfield(P,'PEB'), ...
    'Provenance TSV must contain DCM and PEB.');
end

function addMatrixGrid(ax,n)
hold(ax,'on');
for k=.5:1:n+.5
    line(ax,[.5 n+.5],[k k],'Color',[.75 .75 .75], ...
        'LineWidth',.4,'HandleVisibility','off');
    line(ax,[k k],[.5 n+.5],'Color',[.75 .75 .75], ...
        'LineWidth',.4,'HandleVisibility','off');
end
hold(ax,'off');
end

function drawReplay(ax,x0,label,record)
w=.45; light=[.94 .96 .98];
text(ax,x0+w/2,.89,label,'HorizontalAlignment','center', ...
    'FontWeight','bold','FontSize',10);
rectangle(ax,'Position',[x0 .68 w .14],'FaceColor',light, ...
    'EdgeColor',[.6 .65 .7],'Curvature',.07);
text(ax,x0+w/2,.75,['Original: ' record.original(1:min(8,numel(record.original)))], ...
    'HorizontalAlignment','center','FontSize',9);
quiver(ax,x0+w/2,.66,0,-.10,0,'Color',[.35 .35 .35], ...
    'LineWidth',1.5,'MaxHeadSize',.7);
rectangle(ax,'Position',[x0 .39 w .14],'FaceColor',light, ...
    'EdgeColor',[.6 .65 .7],'Curvature',.07);
text(ax,x0+w/2,.46,['Replay: ' record.rerun(1:min(8,numel(record.rerun)))], ...
    'HorizontalAlignment','center','FontSize',9);
text(ax,x0+w/2,.29,'MATCHING SHA-256', ...
    'HorizontalAlignment','center','FontWeight','bold', ...
    'FontSize',9,'Color',[.13 .47 .29]);
text(ax,x0+w/2,.20,['SHA-256: ' record.sha256(1:8) '...'], ...
    'HorizontalAlignment','center','FontSize',8, ...
    'Color',[.35 .35 .35]);
end
