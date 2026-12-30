function schematic(ax,op,mode,p)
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
    a = [1 3]; b = [5 8]; labelA = 'Current'; labelB = 'Next';
    msg = "Adjacent order example · positions, not durations";
    if strcmp(mode,'gap')
        msg = "Next "+string(p.Difference(2))+" − current "+string(p.Difference(1));
        bar([3 5],1,'Offset to onset example',3);
    end
    if strcmp(mode,'previous'), labelA = 'Previous'; labelB = 'Current'; end
    extra = "Order: "+string(p.Order)+" · ties use input row";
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
