classdef (Sealed) OperationEngine < handle
    % Built-in operators and trusted Sprint 1 callbacks.
    properties (SetAccess = private)
        History = struct('SequenceNumber',{},'StartedUTC',{},'Request',{}, ...
            'Output',{},'OutputID',{},'Status',{},'Diagnostics',{}, ...
            'ErrorID',{},'Message',{})
    end
    properties (Access = private)
        Workspace
    end
    methods
        function obj = OperationEngine(workspace)
            assert(isa(workspace,'vizseekwb.VariableWorkspace') && isscalar(workspace), ...
                'VizSeek:Workspace','Expected one VariableWorkspace.');
            obj.Workspace = workspace;
        end

        function [entry,report] = execute(obj,operator,mode,inputs,parameters,output,handler)
            ws = obj.Workspace;
            report = struct('SequenceNumber',numel(obj.History)+1, ...
                'StartedUTC',datetime('now','TimeZone','UTC'), ...
                'Request',struct(),'Output','','OutputID',[], ...
                'Status','failed','Diagnostics',struct(),'ErrorID','','Message','');
            try
                report.Request.Operator = vizseekwb.DataAdapter.name(operator);
                report.Request.Mode = vizseekwb.DataAdapter.name(mode);
                report.Output = vizseekwb.DataAdapter.name(output);
                vizseekwb.DataAdapter.checkValue(inputs);
                if strcmp(report.Request.Operator,'Match') && isstruct(parameters) && isscalar(parameters) && ...
                        isfield(parameters,'Category') && isstruct(parameters.Category) && isscalar(parameters.Category) && ...
                        isfield(parameters.Category,'Map') && istable(parameters.Category.Map)
                    mapping = vizseekwb.DataAdapter('table',parameters.Category.Map);
                    parameters.Category.Map = table2struct(mapping.Data,'ToScalar',true);
                end
                vizseekwb.DataAdapter.checkValue(parameters);
                report.Request.Parents = inputs;
                report.Request.Parameters = parameters;
                [request,values] = ws.resolve(inputs,operator,mode,parameters);
                report.Request = request;
                assert(~ws.has(output),'VizSeek:Duplicate','Name already registered: %s',output);
                if strcmp(request.Operator,'Workflow') && strcmp(request.Mode,'eventAlignment')
                    assert(nargin==6,'VizSeek:Inputs','Unexpected callback.');
                    [value,diagnostics] = alignEvents(ws,request);
                elseif strcmp(request.Operator,'Match')
                    registry = strcmp(request.Mode,'registry');
                    assert(nargin==6 && numel(values)==2-registry,'VizSeek:Inputs','Invalid Match inputs.');
                    left = ws.get(request.Parents{1});
                    if registry
                        assert(isempty(fieldnames(parameters)),'VizSeek:Parameters','Expected empty registry parameters.');
                        [value,diagnostics] = windowTable(left,ws);
                    else
                        [value,diagnostics] = matchRows(left,ws.get(request.Parents{2}),request);
                    end
                elseif strcmp(request.Operator,'Slice')
                    anchored = ismember(request.Mode,{'event','relative'});
                    assert(nargin==6 && numel(values)==1+anchored,'VizSeek:Inputs', ...
                        'Slice expects a source and, for event/relative, an anchor.');
                    anchor = [];
                    if anchored, anchor = ws.get(request.Parents{2}); end
                    [value,diagnostics] = runOperator(ws.get(request.Parents{1}),request,anchor);
                elseif ismember(request.Operator,{'Select','Filter','Mutate','Group','Aggregate','Sequence'})
                    assert(nargin==6 && isscalar(values),'VizSeek:Inputs', ...
                        'Built-ins expect one input and no callback.');
                    [value,diagnostics] = runOperator(ws.get(request.Parents{1}),request);
                else
                    assert(nargin==7 && isa(handler,'function_handle') && isscalar(handler), ...
                        'VizSeek:Handler','Unknown operator or missing trusted callback.');
                    [value,diagnostics] = handler(values,parameters,request.Mode);
                end
                assert(isa(value,'vizseekwb.DataAdapter') && isscalar(value), ...
                    'VizSeek:Variable','Handler must return one DataAdapter.');
                assert(isstruct(diagnostics) && isscalar(diagnostics), ...
                    'VizSeek:Diagnostics','Diagnostics must be a scalar struct.');
                vizseekwb.DataAdapter.checkValue(diagnostics);
                report.Diagnostics.Handler = diagnostics;
                report.Diagnostics.Result = value.Diagnostics;
                % Reject a stale result if a callback removed and reused a name.
                latest = ws.resolve(request.Parents,operator,mode,parameters);
                assert(isequal(latest.ParentIDs,request.ParentIDs), ...
                    'VizSeek:Stale','Inputs changed during execution.');
                entry = ws.registerDerived(output,value,request.Parents,operator,mode,parameters);
                report.OutputID = entry.ID;
                report.Status = 'succeeded';
            catch err
                if isfield(report.Request,'Operator') && strcmp(report.Request.Operator,'Sequence') && ...
                        strcmp(err.identifier,'VizSeek:Identity')
                    report.Diagnostics.Handler = struct('IdentityConflicts',1,'StoppedAtFirstConflict',true);
                end
                report.ErrorID = err.identifier;
                report.Message = err.message;
                obj.History(end+1) = report;
                rethrow(err)
            end
            obj.History(end+1) = report;
        end
    end
end











