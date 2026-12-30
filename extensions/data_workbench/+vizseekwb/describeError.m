function result = describeError(failure)
% Accept a failed History entry or a caught exception. Never changes it.
if isa(failure,'MException')
    id = string(failure.identifier); detail = string(failure.message);
else
    assert(isstruct(failure) && isscalar(failure) && all(isfield(failure,{'ErrorID','Message'})) && ...
        ~isempty(failure.ErrorID),'VizSeek:Parameters','Expected failed report or MException.');
    id = string(failure.ErrorID); detail = string(failure.Message);
end
kind = "internal"; hint = "请保留原始错误和调用栈，检查执行环境。";
if startsWith(id,"MATLAB:") && (contains(id,"expected") || contains(id,"validateattributes"))
    kind = "parameter"; hint = "检查参数的类型、形状和范围。";
elseif startsWith(id,"VizSeek:")
    switch extractAfter(id,"VizSeek:")
        case {"Inputs","Missing","Original","Dependent","Duplicate","Workspace","Variable","Parents","Stale","Source","Basename"}
            kind = "input"; hint = "检查输入、输出名称及工作区依赖。";
        case {"Type","Table","Matrix","Width","Precision","Reference"}
            kind = "type"; hint = "检查变量格式、列类型或数值精度。";
        case {"Metadata","Lineage","Time","Timing","Registry","Coverage"}
            kind = "metadata"; hint = "检查来源、时间单位、观察范围或窗口信息。";
        case {"Identity","ID"}
            kind = "identity"; hint = "核对主体、试次和窗口身份，勿跳过冲突。";
        case "Cardinality"
            kind = "cardinality"; hint = "核对重复键及预期配对基数。";
        case "Limit"
            kind = "limit"; hint = "缩小输入范围或增加分区键。";
        case {"Parameters","Mode","Name","Method","Key","Keys","Columns","Condition","MissingKey", ...
                "Order","Origin","Rank","Bounds","Category","Policy","Operator","Handler"}
            kind = "parameter"; hint = "检查模式、参数及列名。";
    end
end
result = struct('Category',kind,'Hint',hint,'Identifier',id,'Detail',detail);
end
