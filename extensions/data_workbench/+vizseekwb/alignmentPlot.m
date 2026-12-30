function alignmentPlot(ax,w,name,id,C)
% Bound graphics work to the first observation page per track.
W = w.get(name).Variable.Data;
cla(ax,'reset'); ax.Tag = 'AlignAxis';
if ~W.Valid(id), title(ax,'Invalid window'); return; end
hold(ax,'on');
labels = C.Variable;
for j=1:height(C)
    T = vizseekwb.alignedPage(w,name,C.Variable(j),id,1);
    if isempty(T)
        labels(j) = labels(j)+" ("+C.Status(j)+")";
        continue
    end
    switch C.Type(j)
        case 'cont'
            col = find(startsWith(T.Properties.VariableNames,'Value'),1);
            y = double(T{:,col}); y(~isfinite(y)) = NaN;
            span = max(y)-min(y);
            if span==0, span = 1; end
            scatter(ax,T.RelativeTimestampSec,j+.64*((y-min(y))/span-.5),18,[.06 .35 .62],'filled');
            labels(j) = labels(j)+" · "+T.Properties.VariableNames{col}+" (scaled)";
        case 'cstream'
            good = isfinite(T.CategoryID);
            scatter(ax,T.RelativeTimestampSec(good),repmat(j,nnz(good),1),40, ...
                colors(T.CategoryID(good),w.get(C.Variable(j)).ID),'filled');
        otherwise
            for k=1:height(T)
                color = [.25 .4 .55];
                if C.Type(j)=="cevent"
                    color = colors(T.CategoryID(k),w.get(C.Variable(j)).ID);
                end
                plot(ax,[T.RelativeOnsetSec(k) T.RelativeOffsetSec(k)],[j j], ...
                    'Color',color,'LineWidth',9);
            end
    end
end
bounds = [W.EffectiveStart(id),W.EffectiveEnd(id)]-W.ReferenceSec(id);
extent = [xlim(ax) 0 bounds];
pad = .035*(max(extent)-min(extent));
xlim(ax,[min(extent)-pad max(extent)+pad]);
xline(ax,bounds,':','Color',[.15 .45 .4]);
xline(ax,0,'--','Zero','LineWidth',1.6);
ylim(ax,[.4 height(C)+.6]);
yticks(ax,1:height(C)); yticklabels(ax,labels); ax.TickLabelInterpreter = 'none';
xlabel(ax,'Relative seconds   /   dotted boundaries = effective window');
title(ax,'First 50 rows per variable   /   category colors local to source');
end

function rgb = colors(x,id)
x = double(x(:));
missing = ~isfinite(x);
x(missing) = 0;
rgb = hsv2rgb([mod(.618034*x+.173*id,1) repmat([.72 .78],numel(x),1)]);
rgb(missing,:) = .6;
end


