function temporalDemo(w)
% Synthetic rows reproduced from testMatch and testSequence.
m = struct('SubjectID',1,'TrialID',1);
add('ParentNaming',[2 2.1 7;6 6.1 7;10 10.1 7],m);
add('ChildEye',[1 3 7;6.4 7 7;8 9 7],m);
add('Behavior',[0 1 1;1.5 2 2;3 4 1;10 11 1],struct('SubjectID',3,'TrialID',[1;1;1;2]));
m = struct('SubjectID',[1;1;2],'TrialID',[11;11;22]);
add('Observation',[0 1.5 7;2.5 4.5 7;6 7 7],m);
add('Anchor',[1 1.1 7;3 3.1 7;1 1.1 7],m);
m = struct('SubjectID',4,'TrialID',7);
add('X',[0 1 1;1 2 2;2 3 3],m);
add('Y',[0 1 1;1 2 2;2 3 3],m);
add('Ties',[0 2 1;0 1 2;1 3 2],m);
add('Empty',[],m);
add('Unscoped',[0 1 1],struct());
T = table([0;2],[2;3],'VariableNames',{'A','B'});
T.Properties.VariableUnits = {'ms','ms'};
w.registerOriginal('Millis',vizseekwb.DataAdapter('table',T));
    function add(k,x,meta)
        w.registerOriginal(k,vizseekwb.DataAdapter('cevent',x,meta));
    end
end
