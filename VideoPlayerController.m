classdef VideoPlayerController < handle
    % Absolute 1-based frames at the UI boundary, relative seconds for seek.
    events
        Loaded
        TimeChanged
        StateChanged
    end
    properties (SetAccess=private)
        CurrentTime = 0
        Duration = 0
        SegmentStart = 0
        IsPlaying = false
        CurrentFrame = 0
    end
    properties (Access=private)
        H
        Reader
        First
        Last
        Count
        Clock
        Epoch
        Anchor
        Watch
        VideoDir = ''
        AudioDir = ''
        VideoFile = ''
        AudioFile = ''
        Sound
        Scale = true
        Muted = false
        External = false
    end
    methods
        function o=VideoPlayerController(h)
            key='VizSeekController';
            if isappdata(h.Axes,key)
                old=getappdata(h.Axes,key);
                if isvalid(old), delete(old); end
            end
            o.H=h;
            setappdata(h.Axes,key,o);
            o.Watch=addlistener(h.Axes,'ObjectBeingDestroyed',@(~,~)delete(o));
            h.BtnOpenVid.ButtonPushedFcn=@(~,~)o.choose(false);
            h.BtnOpenAud.ButtonPushedFcn=@(~,~)o.choose(true);
            h.BtnPlay.ButtonPushedFcn=@(~,~)o.toggle();
            h.BtnStop.ButtonPushedFcn=@(~,~)o.stop();
            h.Slider.ValueChangingFcn=@(~,e)o.scrub(e.Value);
            h.Slider.ValueChangedFcn=@(s,~)o.scrub(s.Value);
            h.ChkScale480.ValueChangedFcn=@(s,~)o.setScale480p(s.Value);
            h.ChkMuteVid.ValueChangedFcn=@(s,~)o.setMuteVideo(s.Value);
            h.ChkUseExt.ValueChangedFcn=@(s,~)o.useExternal(s.Value);
            h.ChkUseExt.Value=false;
            h.BtnPlay.Text='Play';
            h.LblTime.Text='00:00 / 00:00';
            o.Clock=timer('ExecutionMode','fixedRate','BusyMode','drop',...
                'Period',0.03,'TimerFcn',@(~,~)o.tick());
        end
        function setDefaultVideoFolder(o,d)
            o.VideoDir=char(d);
        end
        function setDefaultAudioFolder(o,d)
            o.AudioDir=char(d);
        end
        function setScale480p(o,b)
            o.Scale=logical(b);
            o.H.ChkScale480.Value=o.Scale;
            if ~isempty(o.Reader), o.render(); end
        end
        function setMuteVideo(o,b)
            o.Muted=logical(b);
            o.H.ChkMuteVid.Value=o.Muted;
            if o.IsPlaying, o.audio(); end
        end
        function loadVideo(o,file)
            r=VideoReader(file);
            n=r.NumFrames;
            assert(n>=1,'No video frames found.');
            read(r,1);
            o.pause();
            o.Reader=r;
            o.VideoFile=char(file);
            o.Count=n;
            o.First=1;
            o.Last=n;
            o.Duration=n/r.FrameRate;
            o.SegmentStart=0;
            o.CurrentTime=0;
            o.render();
            notify(o,'Loaded');
            notify(o,'TimeChanged');
        end
        function loadAudio(o,file)
            audioinfo(file);
            o.AudioFile=char(file);
            o.useExternal(true);
        end
        function setSegmentByFrames(o,a,b)
            if isempty(o.Reader), return; end
            validateattributes(a,{'numeric'},{'scalar','real','finite'});
            validateattributes(b,{'numeric'},{'scalar','real','finite'});
            o.pause();
            o.First=min(o.Count,max(1,round(double(a))));
            o.Last=min(o.Count,max(o.First,round(double(b))));
            o.SegmentStart=(o.First-1)/o.Reader.FrameRate;
            o.Duration=(o.Last-o.First+1)/o.Reader.FrameRate;
            o.seek(0);
        end
        function seek(o,t)
            if isempty(o.Reader), return; end
            validateattributes(t,{'numeric'},{'real','scalar','finite'});
            o.CurrentTime=min(o.Duration,max(0,double(t)));
            o.render();
            if o.IsPlaying
                if o.CurrentTime>=o.Duration
                    o.pause();
                else
                    o.restart();
                end
            end
            notify(o,'TimeChanged');
        end
        function stepFrames(o,n)
            if isempty(o.Reader), return; end
            o.pause();
            f=min(o.Last,max(o.First,o.CurrentFrame+round(n)));
            o.seek((f-o.First)/o.Reader.FrameRate);
        end
        function play(o)
            if o.IsPlaying || isempty(o.Reader), return; end
            if o.CurrentTime>=o.Duration, o.seek(0); end
            o.restart();
            o.IsPlaying=true;
            o.H.BtnPlay.Text='Pause';
            start(o.Clock);
            notify(o,'StateChanged');
        end
        function pause(o)
            if ~o.IsPlaying, return; end
            o.IsPlaying=false;
            stop(o.Clock);
            o.silence();
            o.H.BtnPlay.Text='Play';
            notify(o,'StateChanged');
        end
        function stop(o)
            o.pause();
            o.seek(0);
        end
        function delete(o)
            o.IsPlaying=false;
            if ~isempty(o.Clock) && isvalid(o.Clock)
                stop(o.Clock);
                delete(o.Clock);
            end
            o.silence();
            delete(o.Watch);
            h=o.H;
            if isempty(h) || ~isvalid(h.Axes) || strcmp(h.Axes.BeingDeleted,'on'), return; end
            rmappdata(h.Axes,'VizSeekController');
            if ~isempty(h.Image) && isvalid(h.Image), delete(h.Image); end
            for name={'BtnOpenVid','BtnOpenAud','BtnPlay','BtnStop'}
                c=h.(name{1});
                if isvalid(c), c.ButtonPushedFcn=[]; end
            end
            for name={'ChkUseExt','ChkMuteVid','ChkScale480','Slider'}
                c=h.(name{1});
                if isvalid(c), c.ValueChangedFcn=[]; end
            end
            if isvalid(h.Slider), h.Slider.ValueChangingFcn=[]; end
        end
    end
    methods (Access=private)
        function choose(o,audioOnly)
            if audioOnly
                folder=o.AudioDir;
                mask='*.wav;*.m4a;*.flac;*.mp3;*.ogg;*.mp4';
            else
                folder=o.VideoDir;
                mask='*.mp4;*.avi;*.mov;*.m4v;*.wmv;*.mj2';
            end
            if ~isfolder(folder), folder=pwd; end
            [f,d]=uigetfile({mask,'Media';'*.*','All files'},'Open media',fullfile(folder,filesep));
            if isequal(f,0), return; end
            try
                if audioOnly, o.loadAudio(fullfile(d,f)); else, o.loadVideo(fullfile(d,f)); end
            catch err
                uialert(ancestor(o.H.Axes,'figure'),err.message,'Media error');
            end
        end
        function toggle(o)
            if o.IsPlaying, o.pause(); else, o.play(); end
        end
        function scrub(o,v)
            if ~isempty(o.Reader)
                o.seek((round(v)-o.First)/o.Reader.FrameRate);
            end
        end
        function restart(o)
            o.audio();
            o.Anchor=o.CurrentTime;
            o.Epoch=tic;
        end
        function tick(o)
            if ~o.IsPlaying, return; end
            try
                o.CurrentTime=min(o.Duration,o.Anchor+toc(o.Epoch));
                f=o.frame();
                if f~=o.CurrentFrame, o.render(); end
                notify(o,'TimeChanged');
                if isvalid(o) && o.CurrentTime>=o.Duration, o.pause(); end
            catch err
                if isvalid(o), o.pause(); end
                warning('VizSeek:Playback','%s',err.message);
            end
        end
        function f=frame(o)
            f=min(o.Last,o.First+floor(o.CurrentTime*o.Reader.FrameRate+1e-8));
        end
        function render(o)
            f=o.frame();
            rgb=read(o.Reader,f);
            if size(rgb,3)==1, rgb=repmat(rgb,1,1,3); end
            [height,width,~]=size(rgb);
            if o.Scale && height>480
                rgb=rgb(round(linspace(1,height,480)),round(linspace(1,width,max(1,round(width*480/height)))),:);
            end
            ax=o.H.Axes;
            if isempty(o.H.Image) || ~isvalid(o.H.Image)
                o.H.Image=image(ax,rgb);
                ax.YDir='reverse';
                ax.Visible='off';
                axis(ax,'image');
            else
                set(o.H.Image,'CData',rgb,'XData',[1 size(rgb,2)],'YData',[1 size(rgb,1)]);
            end
            ax.XLim=[.5 size(rgb,2)+.5];
            ax.YLim=[.5 size(rgb,1)+.5];
            o.CurrentFrame=f;
            s=o.H.Slider;
            s.Value=min(s.Limits(2),max(s.Limits(1),f));
            t=o.CurrentTime;
            d=o.Duration;
            o.H.LblTime.Text=sprintf('%02d:%02d / %02d:%02d',floor(t/60),floor(mod(t,60)),floor(d/60),floor(mod(d,60)));
        end
        function useExternal(o,b)
            o.External=logical(b);
            o.H.ChkUseExt.Value=o.External;
            if o.IsPlaying, o.audio(); end
        end
        function silence(o)
            if ~isempty(o.Sound), stop(o.Sound); o.Sound=[]; end
        end
        function audio(o)
            o.silence();
            if o.External
                file=o.AudioFile;
            elseif ~o.Muted
                file=o.VideoFile;
            else
                return
            end
            if isempty(file), return; end
            try
                info=audioinfo(file);
                fs=info.SampleRate;
                a=1+floor((o.SegmentStart+o.CurrentTime)*fs);
                b=min(info.TotalSamples,round((o.SegmentStart+o.Duration)*fs));
                if b<a, return; end
                y=audioread(file,[a b]);
                o.Sound=audioplayer(y(:,1:min(2,end)),fs);
                play(o.Sound);
            catch err
                warning('VizSeek:Audio','Audio unavailable: %s',err.message);
            end
        end
    end
end
