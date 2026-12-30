% Run test_VideoPlayerController with the controller folder on the path.
testSyntheticPlayer();

function testSyntheticPlayer()
base=tempname;
file=[base '.avi'];
wav=[base '.wav'];
v=VideoWriter(file,'Motion JPEG AVI');
v.FrameRate=10;
open(v);
for k=1:20
    writeVideo(v,repmat(uint8(10*k),[512 320 3]));
end
close(v);
audiowrite(wav,0.01*sin((1:16000)'*2*pi*440/8000),8000);
fig=uifigure('Visible','off');
guard=onCleanup(@()cleanup(fig,file,wav));
h.Axes=uiaxes(fig);
h.Image=[];
h.Slider=uislider(fig,'Limits',[1 20]);
h.LblTime=uilabel(fig);
for key={'BtnOpenVid','BtnOpenAud','BtnPlay','BtnStop'}
    h.(key{1})=uibutton(fig);
end
for key={'ChkUseExt','ChkMuteVid','ChkScale480'}
    h.(key{1})=uicheckbox(fig);
end
o=VideoPlayerController(h);
o.setDefaultVideoFolder(tempdir);
o.setDefaultAudioFolder(tempdir);
o.setScale480p(true);
o.setMuteVideo(true);
o.seek(1);
addlistener(o,'Loaded',@(s,~)s.setSegmentByFrames(6,15));
addlistener(o,'TimeChanged',@(s,~)setappdata(fig,'time',s.CurrentTime));
addlistener(o,'StateChanged',@(s,~)setappdata(fig,'playing',s.IsPlaying));
o.loadVideo(file);
assert(o.Duration==1 && o.SegmentStart==.5 && o.CurrentFrame==6);
im=findobj(h.Axes,'Type','image');
assert(size(im.CData,1)==480 && abs(double(im.CData(1))-60)<5);
o.setScale480p(false);
assert(size(im.CData,1)==512);
o.seek(.3);
assert(o.CurrentFrame==9 && getappdata(fig,'time')==.3);
o.stepFrames(-1);
assert(o.CurrentFrame==8);
h.Slider.Value=12;
feval(h.Slider.ValueChangedFcn,h.Slider,[]);
assert(o.CurrentFrame==12);
o.seek(5);
assert(o.CurrentFrame==15);
o.seek(-1);
feval(h.BtnPlay.ButtonPushedFcn,[],[]);
assert(getappdata(fig,'playing'));
pause(.18);
o.pause();
t=o.CurrentTime;
pause(.1);
assert(t>0 && o.CurrentTime==t && ~getappdata(fig,'playing'));
o.stop();
assert(o.CurrentFrame==6);
o.play();
startTime=tic;
while o.IsPlaying && toc(startTime)<5, pause(.05); end
assert(~o.IsPlaying && o.CurrentFrame==15 && o.CurrentTime==1);
o.loadAudio(wav);
assert(h.ChkUseExt.Value);
o.setSegmentByFrames(30,35);
assert(o.CurrentFrame==20 && o.Duration==.1);
q=VideoPlayerController(h);
assert(~isvalid(o));
delete(fig);
assert(~isvalid(q));
disp('PASS synthetic VideoPlayerController');
end

function cleanup(fig,file,wav)
if isvalid(fig), delete(fig); end
delete(file);
delete(wav);
end
