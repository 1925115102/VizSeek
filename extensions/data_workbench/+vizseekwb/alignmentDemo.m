function alignmentDemo(w)
% Trial clocks deliberately repeat.
m = struct('SubjectID',[1;1;1;1;2;1;1],'TrialID',[1;1;1;2;1;1;1], ...
    'AlignmentTrialBounds',[0 12]);
w.registerOriginal('ParentNaming',vizseekwb.DataAdapter('cevent', ...
    [1 2 1;1 2 2;3 4 1;1 2 1;1 2 1;9 10 3;6 5 1],m));
m = struct('SubjectID',[1;1;1;1;2],'TrialID',[1;1;1;2;1]);
w.registerOriginal('ChildGaze',vizseekwb.DataAdapter('cevent', ...
    [0 1 1;1 2 2;2 5 3;1 2 4;1 2 5],m));
w.registerOriginal('ParentGaze',vizseekwb.DataAdapter('cevent', ...
    [.2 2 5;2 3 2;3 6 1;1 2 2;1 2 3],m));
w.registerOriginal('ChildInhand',vizseekwb.DataAdapter('event', ...
    [0 2;2 4;5 6;0 4;0 2],m));
m.AlignmentCoverage = [0 4];
w.registerOriginal('GazeSamples',vizseekwb.DataAdapter('cstream',[0 1;1 3;3 2;1 4;1 5],m));
t = (0:.1:5)';
x = sin(2*t); x(16:20) = NaN;
w.registerOriginal('ObjectSize',vizseekwb.DataAdapter('cont',[t x], ...
    struct('SubjectID',1,'TrialID',1,'AlignmentCoverage',[0 5.1])));
w.registerOriginal('Unavailable',vizseekwb.DataAdapter('cont',[],struct('SourceMissing',true)));
end
