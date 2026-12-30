classdef (Sealed) DataAdapter
    % Value snapshot. Table columns follow the input matrix in source order.
    properties (SetAccess = private)
        Type
        Raw
        Data
        Metadata
        Diagnostics
    end

    methods
        function obj = DataAdapter(type, raw, metadata)
            if nargin < 3, metadata = struct(); end
            type = vizseekwb.DataAdapter.name(type);
            assert(isstruct(metadata) && isscalar(metadata), ...
                'VizSeek:Metadata','Metadata must be a scalar struct.');
            vizseekwb.DataAdapter.checkValue(metadata);
            if strcmp(type,'table')
                % Non-temporal analysis output. Preserve plain table properties.
                assert(istable(raw) && ~istimetable(raw) && ...
                    isempty(properties(raw.Properties.CustomProperties)), ...
                    'VizSeek:Table','Expected a table without custom properties.');
                vizseekwb.DataAdapter.checkValue(raw.Properties.UserData);
                for k = 1:width(raw)
                    vizseekwb.DataAdapter.checkValue(raw.(k));
                end
                obj.Type = type;
                obj.Raw = raw;
                obj.Data = raw;
                obj.Metadata = metadata;
                obj.Diagnostics = struct('RowCount',height(raw));
                return
            end
            assert(isnumeric(raw) && isreal(raw) && ismatrix(raw) && ~issparse(raw), ...
                'VizSeek:Matrix','Expected a full real numeric matrix.');
            vizseekwb.DataAdapter.checkValue(raw);
            switch type
                case 'cont'
                    names = {'TimeSec','Value'};
                case 'cstream'
                    names = {'TimeSec','Code'};
                case 'event'
                    names = {'OnsetSec','OffsetSec'};
                case 'cevent'
                    names = {'OnsetSec','OffsetSec','Code'};
                otherwise
                    error('VizSeek:Type','Unsupported laboratory type: %s',type);
            end
            obj.Raw = raw;
            obj.Type = type;
            obj.Metadata = metadata;
            % [] has no schema. Preserve [] in Raw and type only the view.
            if isequal(size(raw),[0 0])
                raw = zeros(0,numel(names),'like',raw);
            end
            n = size(raw,2);
            assert(n >= numel(names),'VizSeek:Width', ...
                'Type %s requires at least %d columns.', type,numel(names));
            if strcmp(type,'cont') && n > 2
                names = [{'TimeSec'},cellstr(compose('Value%d',1:n-1))];
            else
                for k = numel(names)+1:n
                    names{k} = sprintf('Extra%d',k);
                end
            end
            obj.Data = array2table(raw,'VariableNames',names);
            for field = {'SubjectID','TrialID'}
                key = field{1};
                if isfield(metadata,key) && ~isempty(metadata.(key))
                    id = metadata.(key);
                    assert((isnumeric(id) || isstring(id)) && (isstring(id) || isreal(id)) && ...
                        (isscalar(id) || (isvector(id) && numel(id)==size(raw,1))), ...
                        'VizSeek:ID','%s must be scalar or one ID per row.',key);
                    if isscalar(id), id = repmat(id,size(raw,1),1); end
                    obj.Data.(key) = id(:);
                end
            end
            d.RowCount = size(raw,1);
            d.MissingRows = find(any(isnan(raw),2));
            d.NonfiniteRows = find(any(~isfinite(raw),2));
            d.InvalidIntervals = zeros(0,1);
            if ismember(type,{'event','cevent'})
                d.InvalidIntervals = find(~all(isfinite(raw(:,1:2)),2) | raw(:,2)<=raw(:,1));
            end
            obj.Diagnostics = d;
        end
    end

    methods (Static)
        function obj = fromLab(sid, variable, api)
            % Supply function handles only for isolated interface tests.
            validateattributes(sid,{'numeric'},{'scalar','real','finite','integer'});
            variable = vizseekwb.DataAdapter.name(variable);
            assert(isempty(regexp(variable,'[\\/:*?"<>|]|\.\.','once')) && ...
                ~endsWith(variable,'.mat','IgnoreCase',true), ...
                'VizSeek:Basename','Supply a variable basename, not a path.');
            if nargin < 3
                api = struct('type',@get_data_type,'read',@get_variable, ...
                    'info',@var_info,'path',@get_variable_path, ...
                    'timing',@get_timing,'times',@get_trial_times);
            end
            kind = api.type(variable);
            assert(ismember(kind,{'cont','cstream','cevent','event'}), ...
                'VizSeek:Type','Unsupported laboratory type.');
            if nargin < 3, m.Source = 'multi-lib'; else, m.Source = 'injected'; end
            m.Variable = variable;
            m.SubjectID = sid;
            m.Path = api.path(sid,variable);
            raw = api.read(sid,variable);
            notes = {};
            try
                m.Info = api.info(sid,variable);
            catch err
                notes{end+1} = ['var_info: ' err.message];
                m.Info = [];
            end
            if isstruct(m.Info) && isscalar(m.Info) && isfield(m.Info,'units')
                m.Units = m.Info.units;
            end
            obj = vizseekwb.DataAdapter(kind,raw,m);
            try
                timing = api.timing(sid,'include_missing');
                m.TrialFrames = timing.trials;
                m.ValidTrialRows = find(~any(timing.trials==-1,2));
                m.TrialTimesSec = api.times(sid);
            catch err
                notes{end+1} = ['timing: ' err.message];
            end
            if isfield(m,'TrialTimesSec')
                assert(size(m.TrialTimesSec,1)==numel(m.ValidTrialRows), ...
                    'VizSeek:Timing','Trial metadata disagree; check timing source.');
            end
            vizseekwb.DataAdapter.checkValue(m);
            obj.Metadata = m;
            obj.Diagnostics.MetadataWarnings = notes;
        end

        function s = name(s)
            assert((ischar(s) && isrow(s)) || ...
                (isstring(s) && isscalar(s) && ~ismissing(s)), ...
                'VizSeek:Name','Expected a text scalar.');
            s = char(s);
            assert(~isempty(strtrim(s)) && strcmp(s,strtrim(s)), ...
                'VizSeek:Name','Names cannot be blank or padded.');
        end

        function checkValue(x)
            % Exclude handle aliases, including those buried inside structs.
            if isstruct(x)
                vizseekwb.DataAdapter.checkValue(struct2cell(x));
            elseif iscell(x)
                for k = 1:numel(x)
                    vizseekwb.DataAdapter.checkValue(x{k});
                end
            elseif ~ismember(class(x),{'char','string','categorical','logical','double','single', ...
                    'int8','int16','int32','int64','uint8','uint16','uint32','uint64'})
                error('VizSeek:Reference','Unsupported metadata or parameter class: %s',class(x));
            end
        end
    end
end


