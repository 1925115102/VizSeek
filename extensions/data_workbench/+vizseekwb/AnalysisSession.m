classdef (Sealed) AnalysisSession < handle
    % Navigation stores references to successful executions, never data snapshots.
    properties (SetAccess=private)
        Workspace
        Engine
        Active = ""
        ActiveID = []
        Page = 1
        PageSize = 50
        Path = zeros(1,0)
        Cursor = 0
        SetupCount = 0
    end
    properties (Access=private)
        Steps = struct('HistoryID',{},'Before',{},'After',{})
    end
    methods
        function obj = AnalysisSession(workspace,setup)
            if nargin<1, workspace = vizseekwb.VariableWorkspace; end
            obj.Workspace = workspace;
            obj.Engine = vizseekwb.OperationEngine(workspace);
            if nargin>1, setup(workspace,obj.Engine); end
            obj.SetupCount = numel(obj.Engine.History);
            obj.sync();
        end

        function items = list(obj)
            items = obj.Workspace.list();
            items.Section = ones(height(items),1);
            for j=find(~items.Original)'
                e = obj.Workspace.get(items.Name(j));
                ref = e.Variable.Metadata;
                items.Section(j) = 2;
                if isfield(ref,'Workbench')
                    if isfield(ref.Workbench,'Members')
                        items.Section(j) = 3;
                    elseif isfield(ref.Workbench,'Registry')
                        items.Section(j) = 4;
                    end
                end
            end
        end

        function select(obj,name)
            e = obj.Workspace.get(name);
            obj.Active = string(e.Name);
            obj.ActiveID = e.ID;
            obj.Page = 1;
        end

        function [part,total] = preview(obj,page,limit)
            if nargin<3, limit = obj.PageSize; end
            if nargin<2, page = obj.Page; end
            assert(isscalar(limit) && ismember(limit,[50 100 500 1000]),'VizSeek:Parameters','Invalid page size.');
            validateattributes(page,{'numeric'},{'scalar','finite','integer'});
            obj.PageSize = limit;
            if obj.Active==""
                part = table(); total = 0; obj.Page = 1; return
            end
            e = obj.Workspace.get(obj.Active);
            assert(e.ID==obj.ActiveID,'VizSeek:Stale','Refresh the workspace.');
            total = height(e.Variable.Data);
            obj.Page = max(1,min(page,ceil(total/limit)));
            start = (obj.Page-1)*limit+1;
            part = e.Variable.Data(start:min(total,start+limit-1),:);
        end

        function [entry,report] = execute(obj,operator,mode,inputs,parameters,output)
            assert(obj.Active~="" && obj.valid(obj.state()),'VizSeek:Stale','Select a current variable.');
            before = obj.state();
            [entry,report] = obj.Engine.execute(operator,mode,inputs,parameters,output);
            obj.select(entry.Name);
            step = struct('HistoryID',report.SequenceNumber,'Before',before,'After',obj.state());
            obj.Steps(end+1) = step;
            obj.Path = [obj.Path(1:obj.Cursor) numel(obj.Steps)];
            obj.Cursor = numel(obj.Path);
        end

        function [back,forward] = available(obj)
            obj.sync();
            back = obj.Cursor>0;
            forward = obj.Cursor<numel(obj.Path);
        end

        function cfg = undo(obj)
            [back,~] = obj.available();
            assert(back,'VizSeek:Stale','No previous state.');
            step = obj.Steps(obj.Path(obj.Cursor));
            cfg = obj.config(step.HistoryID);
            if isequal(obj.ActiveID,step.After.ID)
                obj.Steps(obj.Path(obj.Cursor)).After = obj.state();
            end
            obj.restore(step.Before);
            obj.Cursor = obj.Cursor-1;
        end

        function cfg = redo(obj)
            [~,forward] = obj.available();
            assert(forward,'VizSeek:Stale','No result to restore.');
            step = obj.Steps(obj.Path(obj.Cursor+1));
            cfg = obj.config(step.HistoryID);
            obj.restore(step.After);
            obj.Cursor = obj.Cursor+1;
        end

        function cfg = revise(obj,id)
            cfg = obj.config(id);
            obj.select(cfg.Parents{1});
        end

        function name = suggest(obj,base)
            name = string(base);
            k = 2;
            while obj.Workspace.has(name)
                name = string(base)+"_"+k;
                k = k+1;
            end
        end

        function info = deletion(obj,name)
            items = obj.Workspace.list();
            e = obj.Workspace.get(name);
            assert(~e.Original,'VizSeek:Original','Original variables are protected.');
            for j=find(~items.Original)'
                child = obj.Workspace.get(items.Name(j));
                assert(~any(child.Provenance.ParentIDs==e.ID),'VizSeek:Dependent', ...
                    'Still used by %s.',child.Name);
            end
            info = 0;
            for k=obj.Path
                step = obj.Steps(k);
                info = info+double(step.Before.ID==e.ID || step.After.ID==e.ID);
            end
        end

        function remove(obj,name,confirmed)
            if nargin<3, confirmed = false; end
            refs = obj.deletion(name);
            assert(refs==0 || confirmed,'VizSeek:Referenced','Confirm removal of %d navigation references.',refs);
            obj.Workspace.removeDerived(name);
            obj.sync();
        end

        function rows = recent(obj,limit,ids)
            last = numel(obj.Engine.History);
            if nargin<3, ids = last:-1:max(1,last-limit+1); end
            rows = cell(numel(ids),5);
            steps = [obj.Steps.HistoryID];
            for k=1:numel(ids)
                id = ids(k);
                r = obj.Engine.History(id);
                state = 'Failed';
                if strcmp(r.Status,'succeeded')
                    if ~obj.Workspace.has(r.Output) || obj.Workspace.get(r.Output).ID~=r.OutputID
                        state = 'Deleted';
                    elseif isequal(obj.ActiveID,r.OutputID)
                        state = 'Active';
                    elseif id<=obj.SetupCount
                        state = 'Demo';
                    elseif ismember(id,steps(obj.Path(obj.Cursor+1:end)))
                        state = 'Undone';
                    elseif ~ismember(id,steps(obj.Path))
                        state = 'Branch';
                    else
                        state = 'Saved';
                    end
                end
                op = ''; mode = '';
                if isfield(r.Request,'Operator'), op = r.Request.Operator; end
                if isfield(r.Request,'Mode'), mode = r.Request.Mode; end
                rows(k,:) = {id,op,mode,r.Output,state};
            end
        end
    end

    methods (Access=private)
        function s = state(obj)
            s = struct('Name',obj.Active,'ID',obj.ActiveID,'Page',obj.Page,'Size',obj.PageSize);
        end

        function tf = valid(obj,s)
            tf = s.Name~="" && obj.Workspace.has(s.Name) && obj.Workspace.get(s.Name).ID==s.ID;
        end

        function restore(obj,s)
            obj.select(s.Name);
            obj.Page = s.Page; obj.PageSize = s.Size;
        end

        function sync(obj)
            keep = true(size(obj.Path));
            for k=1:numel(obj.Path)
                step = obj.Steps(obj.Path(k));
                keep(k) = obj.valid(step.Before) && obj.valid(step.After);
            end
            obj.Cursor = nnz(keep(1:obj.Cursor));
            obj.Path = obj.Path(keep);
            if ~obj.valid(obj.state())
                items = obj.Workspace.list();
                obj.Active = ""; obj.ActiveID = []; obj.Page = 1;
                if ~isempty(items), obj.select(items.Name(1)); end
            end
        end

        function cfg = config(obj,id)
            assert(isscalar(id) && id>=1 && id<=numel(obj.Engine.History) && fix(id)==id, ...
                'VizSeek:Stale','Unknown execution.');
            r = obj.Engine.History(id);
            assert(strcmp(r.Status,'succeeded'),'VizSeek:Stale','Choose a successful execution.');
            cfg = r.Request;
            for k=1:numel(cfg.Parents)
                name = cfg.Parents{k};
                assert(obj.Workspace.has(name) && obj.Workspace.get(name).ID==cfg.ParentIDs(k), ...
                    'VizSeek:Stale','The original input is unavailable.');
            end
            cfg.Output = r.Output;
            cfg.Suggestion = obj.suggest(string(r.Output)+"_rev");
        end
    end
end


