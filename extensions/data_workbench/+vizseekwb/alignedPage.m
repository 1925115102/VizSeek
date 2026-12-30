function [T,C,total] = alignedPage(w,result,source,id,page)
% Page size 50. Resolve by stable ID, never by a timestamp join.
e = w.get(result);
W = e.Variable.Data;
validateattributes(id,{'numeric'},{'integer','positive','scalar','<=',height(W)});
validateattributes(page,{'numeric'},{'integer','positive','scalar','finite'});
A = e.Variable.Metadata.Alignment;
b = A(strcmp({A.Name},source));
s = w.get(source);
assert(isscalar(b) && b.SourceID==s.ID,'VizSeek:Stale','Source ID mismatch.');
total = b.Count(id);
idx = (page-1)*50+1:min(total,page*50);
assert(page==1 || ~isempty(idx),'Page out of range.');
i = b.First(id)-1+idx(:);
rows = b.SourceRow(i,:);
T = s.Variable.Data(rows,:);
if ismember('Code',T.Properties.VariableNames), T = renamevars(T,'Code','CategoryID'); end
if ismember('TimeSec',T.Properties.VariableNames)
    T = renamevars(T,'TimeSec','TimestampSec');
    T.RelativeTimestampSec = b.Relative(i,:);
else
    T = renamevars(T,{'OnsetSec','OffsetSec'},{'OriginalOnsetSec','OriginalOffsetSec'});
    T.EffectiveOnsetSec = b.Effective(i,1);
    T.EffectiveOffsetSec = b.Effective(i,2);
    T.RelativeOnsetSec = b.Relative(i,1);
    T.RelativeOffsetSec = b.Relative(i,2);
    T.Clipped = b.Clipped(i,:);
end
T.WindowID = b.WindowID(i,:);
T.SourceID = repmat(s.ID,height(T),1);
T.SourceRow = rows;
T.Uses = b.Uses(i,:);
T = movevars(T,{'WindowID','SourceID','SourceRow','Uses'},'Before',1);
C = table(id,string(source),string(b.Type),b.Available(id),total,b.Status(id),b.Extent(id), ...
    b.Coverage(id,1),b.Coverage(id,2),b.CoveredSeconds(id),b.Conflict(id), ...
    'VariableNames',{'WindowID','Variable','Type','Available','Rows','Status','Coverage','StartSec','EndSec','CoveredSec','Conflict'});
end
