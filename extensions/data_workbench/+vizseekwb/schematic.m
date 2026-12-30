function schematic(ax,op,mode,p,scope,aliases)
if nargin<5, scope = "Known identities protected"; aliases = []; end
% Synthetic teaching examples. No data or workspace access.
cla(ax); ax.XLim = [-1 12]; ax.YLim = [0 5]; ax.YTick = []; ax.XTick = 0:10;
ax.XGrid = 'on'; ax.Toolbar.Visible = 'off';
title(ax,'SCHEMATIC   /   synthetic example only');
xlabel(ax,'Illustrative seconds');
a = [3 7]; b = [5 9]; labelA = 'Left [a,b)'; labelB = 'Right [x,y)';
msg = ""; extra = "";
if strcmp(op,'Slice')
    labelA = 'Window [L,H)'; labelB = 'Interval [x,y)';
    msg = "Point: L ≤ t < H";
    if isfield(p,'Offsets')
        extra = string(p.Reference)+" offsets "+mat2str(p.Offsets)+" s";
        xline(ax,3,'--','Reference (illustrative)','LabelOrientation','horizontal');
    elseif isfield(p,'Bounds')
        extra = "First requested bounds "+mat2str(p.Bounds(1,:))+" s · diagram not to scale";
    end
    switch p.Policy
        case 'clip', bar([5 7],1,'Clipped',3); msg = msg+"   ·   clip intersection";
        case 'overlap', msg = msg+"   ·   x < H and y > L";
        case 'contained', b = [4 6]; msg = msg+"   ·   L ≤ x and y ≤ H";
        case 'onsetWithin', msg = msg+"   ·   L ≤ x < H";
        case 'offsetWithin', b = [1 7]; msg = msg+"   ·   L < y ≤ H";
    end
elseif strcmp(op,'Sequence')
    ax.XTick = []; ax.XGrid = 'off'; xlabel(ax,'Illustrative positions in one ordered sequence');
    offset = 1; if isfield(p,'Offset'), offset = p.Offset; end
    labelA = 'Current'; labelB = 'Next'; a = [0 2]; b = [4 6];
    switch mode
        case 'previous'
            labelA = 'Earlier'; labelB = 'Current'; msg = "Look back "+offset+" step(s)";
        case 'next'
            msg = "Look ahead "+offset+" step(s)";
        case 'pair'
            msg = "Adjacent pair → one record";
        case 'gap'
            msg = "Next "+p.Difference(2)+" − current "+p.Difference(1);
            if isequal(string(p.Difference(:)),["OffsetSec";"OnsetSec"])
                bar([2 4],1,'Gap',3);
            end
        case 'transition'
            labelA = 'From A'; labelB = 'To B'; msg = "Change A → B";
            if isfield(p,'ExcludeSelf') && p.ExcludeSelf, msg = msg+" · skip A → A"; end
        case 'run'
            labelA = 'A · 1 of 2'; labelB = 'A · 2 of 2'; msg = "Equal consecutive values → one run";
            if isfield(p,'MaxGap'), msg = msg+" if gap ≤ "+p.MaxGap+" s"; end
    end
    bar(a,3.6,labelA,1); bar(b,2.3,labelB,2);
    xline(ax,7.5,'--'); bar([9 11],3.6,'New sequence',3);
    text(ax,9.8,2.4,'No link across','HorizontalAlignment','center');
    text(ax,9.8,2,'a boundary','HorizontalAlignment','center');
    if isfield(p,'Partition'), scope = scope+newline+"Also separate by "+strjoin(vizseekwb.fieldLabels(p.Partition,aliases),", "); end
    title(ax,["SCHEMATIC · synthetic only";msg;splitlines(scope)],'Interpreter','none','FontSize',11);
    return
elseif isfield(p,'Time')
    switch p.Time.Relation
        case 'overlap', msg = "a < y and b > x";
        case 'contains', b = [4 6]; msg = "a ≤ x and b ≥ y";
        case 'containedBy', b = [1 9]; msg = "x ≤ a and y ≥ b";
        case 'coversOnset', b = [1 5]; msg = "x ≤ a < y";
        case 'coversOffset', msg = "x < b ≤ y";
        case 'startsWithin', msg = "a ≤ x < b";
        case 'endsWithin', b = [1 5]; msg = "a < y ≤ b";
        case 'before', b = [0 3]; msg = "y ≤ a";
        case 'after', b = [7 10]; msg = "x ≥ b";
        case 'relative', msg = "Right onset in [reference + low, reference + high)";
            extra = string(p.Time.Reference)+" "+mat2str(p.Time.Offsets)+" s";
    end
    if isfield(p,'Selection')
        extra = extra+" · "+p.Selection;
        bar([6 10],1,'Alternative candidate',3);
    end
else
    xlabel(ax,'Choose Slice, Sequence or a Match time condition.'); return
end
bar(a,3.6,labelA,1); bar(b,2.3,labelB,2);
title(ax,["SCHEMATIC   /   synthetic example only";string(mode)+" · "+msg;extra],'Interpreter','none');
    function bar(x,y,label,k)
        colors = [.03 .42 .44;.17 .34 .62;.76 .38 .1];
        line(ax,x,[y y],'LineWidth',7,'Color',colors(k,:));
        text(ax,mean(x),y+.35,label,'HorizontalAlignment','center','FontWeight','bold');
    end
end


