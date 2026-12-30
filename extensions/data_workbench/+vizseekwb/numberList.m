function values = numberList(input,example)
% Accept a single optional pair of brackets and literal decimal numbers.
s = strtrim(char(input));
if startsWith(s,'[') && endsWith(s,']'), s = strtrim(s(2:end-1)); end
assert(~isempty(s),'Enter at least one number.');
assert(isempty(regexp(s,'(^,|,$|,\s*,)','once')),'Missing number near a comma.');
tokens = regexp(s,'\s*,\s*|\s+','split');
ok = ~cellfun('isempty',regexp(tokens,'^[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?$','once'));
assert(all(ok),'Use numbers separated by commas or spaces, e.g. [1, 3, 5].');
values = str2double(tokens);
assert(all(isfinite(values)),'A number is outside the finite range.');
for j=find(values==0)
    significand = regexp(tokens{j},'^[^Ee]+','match','once');
    assert(isempty(regexp(significand,'[1-9]','once')),'A number is too small to represent.');
end
if islogical(example)
    assert(all(ismember(values,[0 1])),'Logical values must be 0 or 1.');
elseif isinteger(example)
    assert(all(fix(values)==values & abs(values)<flintmax & ...
        values>=double(intmin(class(example))) & values<=double(intmax(class(example)))),...
        'Use integers in the column range that are exactly representable.');
end
end
