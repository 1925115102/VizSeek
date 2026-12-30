function [ok,info,d] = matchConditions(A,B,i,j,p,d)
n = numel(i);
ok = true(n,1);
info = table('Size',[n 0],'VariableTypes',{});
d.InvalidAnchor = false(height(A),1);
d.MissingTemporalValues = [0 0];
d.CategoryMismatches = 0;
d.MissingCategories = 0;
d.UnmappedCategories = 0;
if isfield(p,'Category')
    c = p.Category;
    names = {'Left','Right','Rule','Missing'};
    if isfield(c,'Map'), names = [names {'Map','Unmapped'}]; end
    fieldsRequired(c,names);
    rule = vizseekwb.DataAdapter.name(c.Rule);
    assert(ismember(rule,{'same','different','target','mapped'}),'VizSeek:Category','Unknown rule.');
    a = matchColumn(A,c.Left); b = matchColumn(B,c.Right);
    x = a(i,:); y = b(j,:);
    bad = ismissing(x) | ismissing(y);
    d.MissingCategories = nnz(bad);
    if isfield(c,'Map')
        fieldsRequired(c.Map,{'Left','Right'});
        M = struct2table(c.Map);
        u = matchColumn(M,'Left'); v = matchColumn(M,'Right');
        assert(isstring(x)==isstring(u) && isstring(y)==isstring(v) && ...
            ~any(ismissing(u) | ismissing(v)),'VizSeek:Category','Invalid mapping domains.');
        [~,~,l] = unique([u;x]); [~,~,r] = unique([v;y]);
        h = height(M);
        same = ismember([l(h+1:end,:) r(h+1:end,:)],[l(1:h,:) r(1:h,:)],'rows');
        unmapped = ~bad & (~ismember(x,u) | ~ismember(y,v));
        d.UnmappedCategories = nnz(unmapped);
        ok = ok & permit(c.Unmapped,unmapped,rule);
    else
        assert(~strcmp(rule,'mapped') && isstring(a)==isstring(b),'VizSeek:Category','Supply explicit mapping.');
        same = x==y;
        unmapped = false(n,1);
    end
    ok = ok & permit(c.Missing,bad,rule);
    label = repmat("Other",n,1);
    label(same) = "Target";
    label(unmapped) = "Unmapped";
    label(bad) = "Missing";
    info.CategoryRelation = label;
    if ~strcmp(rule,'target')
        pass = same;
        if strcmp(rule,'different'), pass = ~same; end
        d.CategoryMismatches = nnz(~bad & ~unmapped & ~pass);
        ok = ok & pass;
    end
end
if ~isfield(p,'Time'), return; end
t = p.Time;
names = {'Left','Right','Units','Relation'};
rel = vizseekwb.DataAdapter.name(t.Relation);
if strcmp(rel,'relative'), names = [names {'Reference','Offsets'}]; end
fieldsRequired(t,names);
assert(strcmp(vizseekwb.DataAdapter.name(t.Units),'s'),'VizSeek:Time','Declare seconds.');
[L,lv,lmissing] = times(A,t.Left);
[R,rv,rmissing] = times(B,t.Right);
d.InvalidAnchor = ~lv;
d.InvalidRight = ~rv;
d.MissingTemporalValues = [lmissing rmissing];
a = L(i,1); b = L(i,end); x = R(j,1); y = R(j,end);
both = size(L,2)==2 && size(R,2)==2;
if ismember(rel,{'overlap','contains','containedBy','coversOffset','endsWithin'}) || strcmp(p.Selection,'maxOverlap')
    assert(both,'VizSeek:Time','Requires two intervals.');
end
if both
    lo = max(a,x); hi = min(b,y);
    dur = max(0,hi-lo);
    lo(dur==0) = NaN; hi(dur==0) = NaN;
    info.OverlapStart = lo;
    info.OverlapEnd = hi;
    info.OverlapSeconds = dur;
end
switch rel
    case 'overlap', pass = a<y & b>x;
    case 'contains', pass = a<=x & b>=y;
    case 'containedBy', pass = x<=a & y>=b;
    case 'coversOnset'
        assert(size(R,2)==2,'VizSeek:Time','Right must be interval.');
        pass = x<=a & a<y;
    case 'coversOffset', pass = x<b & b<=y;
    case 'startsWithin'
        assert(size(L,2)==2,'VizSeek:Time','Left must be interval.');
        pass = a<=x & x<b;
    case 'endsWithin', pass = a<y & y<=b;
    case 'before', pass = y<=a;
    case 'after', pass = x>=b;
    case 'relative'
        validateattributes(t.Offsets,{'numeric'},{'real','finite','size',[1 2]});
        assert(t.Offsets(1)<t.Offsets(2),'VizSeek:Time','Invalid offsets.');
        switch vizseekwb.DataAdapter.name(t.Reference)
            case 'start', origin = a;
            case 'end', origin = b;
            otherwise, error('VizSeek:Time','Expected start or end.');
        end
        pass = origin+double(t.Offsets(1))<=x & x<origin+double(t.Offsets(2));
    otherwise, error('VizSeek:Time','Unknown temporal relation.');
end
ok = ok & lv(i,:) & rv(j,:) & pass;
info.SignedDistance = x-a;
end

function keep = permit(policy,mask,rule)
switch vizseekwb.DataAdapter.name(policy)
    case 'exclude', keep = ~mask;
    case 'error'
        assert(~any(mask),'VizSeek:Category','Missing or unmapped category.');
        keep = true(size(mask));
    case 'label'
        assert(strcmp(rule,'target'),'VizSeek:Category','label requires target classification.');
        keep = true(size(mask));
    otherwise, error('VizSeek:Category','Invalid policy.');
end
end

function [v,valid,missingCount] = times(T,fields)
if ischar(fields), fields = string(fields); end
assert(isstring(fields) && isvector(fields) && ismember(numel(fields),[1 2]) && ...
    numel(unique(fields))==numel(fields),'VizSeek:Time','Supply one point or two interval columns.');
v = zeros(height(T),numel(fields));
for k=1:numel(fields)
    x = matchColumn(T,fields(k));
    assert(isnumeric(T.(fields(k))),'VizSeek:Time','Numeric times required.');
    units = T.Properties.VariableUnits;
    if ~isempty(units)
        u = units{strcmp(T.Properties.VariableNames,fields(k))};
        assert(isempty(u) || ismember(lower(u),{'s','sec','second','seconds'}),'VizSeek:Time','Conflicting units.');
    end
    v(:,k) = x;
end
missingCount = nnz(~isfinite(v));
valid = all(isfinite(v),2);
if size(v,2)==2, valid = valid & v(:,2)>v(:,1); end
end
