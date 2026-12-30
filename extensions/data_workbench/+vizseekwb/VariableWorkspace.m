classdef (Sealed) VariableWorkspace < handle
    % One in-memory namespace, with stable IDs even after a name is reused.
    properties (Access = private)
        Entries = struct('Name',{},'ID',{},'Original',{},'Variable',{},'Provenance',{})
        NextID = 1
    end

    methods
        function entry = registerOriginal(obj,name,variable)
            entry = obj.insert(name,variable,true,struct());
        end

        function entry = registerDerived(obj,name,variable,parents,operator,mode,parameters)
            [p,~] = obj.resolve(parents,operator,mode,parameters);
            entry = obj.insert(name,variable,false,p);
        end

        function entry = get(obj,name)
            name = vizseekwb.DataAdapter.name(name);
            idx = find(strcmp(name,{obj.Entries.Name}),1);
            assert(~isempty(idx),'VizSeek:Missing','Unknown variable: %s',name);
            entry = obj.Entries(idx);
        end

        function tf = has(obj,name)
            name = vizseekwb.DataAdapter.name(name);
            tf = any(strcmp(name,{obj.Entries.Name}));
        end

        function t = list(obj)
            items = obj.Entries;
            n = numel(items);
            t = table(strings(n,1),zeros(n,1),false(n,1),strings(n,1),zeros(n,1), ...
                'VariableNames',{'Name','ID','Original','Type','Rows'});
            for k = 1:n
                t.Name(k) = string(items(k).Name);
                t.ID(k) = items(k).ID;
                t.Original(k) = items(k).Original;
                t.Type(k) = string(items(k).Variable.Type);
                t.Rows(k) = height(items(k).Variable.Data);
            end
        end

        function result = preview(obj,name,n)
            if nargin < 3, n = 5; end
            validateattributes(n,{'numeric'},{'scalar','integer','finite','nonnegative'});
            entry = obj.get(name);
            v = entry.Variable;
            result = rmfield(entry,'Variable');
            result.Type = v.Type;
            result.Metadata = v.Metadata;
            result.Diagnostics = v.Diagnostics;
            result.Data = v.Data(1:min(double(n),height(v.Data)),:);
        end

        function removeDerived(obj,name)
            entry = obj.get(name);
            assert(~entry.Original,'VizSeek:Original','Original variables cannot be removed.');
            for k = 1:numel(obj.Entries)
                other = obj.Entries(k);
                if ~other.Original && any(other.Provenance.ParentIDs == entry.ID)
                    error('VizSeek:Dependent','Still used by %s.',other.Name);
                end
            end
            obj.Entries([obj.Entries.ID] == entry.ID) = [];
        end

        function [p,inputs] = resolve(obj,parents,operator,mode,parameters)
            p.Operator = vizseekwb.DataAdapter.name(operator);
            p.Mode = vizseekwb.DataAdapter.name(mode);
            assert(isstruct(parameters) && isscalar(parameters), ...
                'VizSeek:Parameters','Parameters must be a scalar struct.');
            vizseekwb.DataAdapter.checkValue(parameters);
            p.Parameters = parameters;
            if ischar(parents), parents = {parents}; end
            if isstring(parents)
                assert(~any(ismissing(parents(:))),'VizSeek:Parents','Missing input name.');
                parents = cellstr(parents);
            end
            assert(iscell(parents) && isvector(parents) && ~isempty(parents), ...
                'VizSeek:Parents','Supply at least one parent variable name.');
            inputs = cell(1,numel(parents));
            p.Parents = cell(size(inputs));
            p.ParentIDs = zeros(size(inputs));
            for k = 1:numel(parents)
                item = obj.get(parents{k});
                p.Parents{k} = item.Name;
                p.ParentIDs(k) = item.ID;
                inputs{k} = item.Variable;
            end
        end
    end

    methods (Access = private)
        function entry = insert(obj,name,variable,original,provenance)
            name = vizseekwb.DataAdapter.name(name);
            assert(~obj.has(name),'VizSeek:Duplicate','Name already registered: %s',name);
            assert(isa(variable,'vizseekwb.DataAdapter') && isscalar(variable), ...
                'VizSeek:Variable','Expected one DataAdapter snapshot.');
            entry = struct('Name',name,'ID',obj.NextID,'Original',original, ...
                'Variable',variable,'Provenance',provenance);
            obj.Entries(end+1) = entry;
            obj.NextID = obj.NextID+1;
        end
    end
end
