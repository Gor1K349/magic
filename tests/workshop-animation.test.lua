-- Playback identity and observation contract; no Roblox or animation writes.
local Core=assert(loadfile(arg[1] or "workshop/recording_core.luau"))()
local rows={};local trace=Core.animationTrace(rows)
local a,b={},{}
local input={AnimationId="asset",Position=0,Speed=1,Length=0,Looped=false,IsPlaying=true,
    Priority="Action",WeightCurrent=0,WeightTarget=1}
local first=trace:played(a,input,1,false)
input.Position=0.75;input.Speed=2.5;input.Length=3
trace:observe(a,input,1.01,"deferred-start")
assert(first.StartPosition==0 and first.Speed==1 and first.Samples[2].Position==0.75)
input.Position=1;input.Speed=0;trace:observe(a,input,1.1)
input.Speed=-1;input.Position=0.9;trace:observe(a,input,1.2)
assert(first.Samples[3].Speed==0 and first.Samples[4].Speed==-1)
local before=#first.Samples
input.Position=0.2;input.Speed=2
local second=trace:played(a,input,1.3,false)
assert(second.TrackId==first.TrackId and second.PlayId==2 and second.StartPosition==0.2)
assert(first.ReplacedAt==1.3 and first.EndReason=="restarted" and first.LastPositionBeforeReplay==0.9)
assert(#first.Samples==before and not first.Stopped and first.FinalPosition==nil)
trace:stopped(a,input,1.31);trace:ended(a,input,1.32)
assert(not second.Stopped and not second.ClosedAt and trace.Stats.IgnoredStopSignals==1 and trace.Stats.IgnoredEndSignals==1)
input.Position=0.5;input.IsPlaying=false;input.WeightCurrent=0.7
trace:stopped(a,input,1.5)
input.WeightCurrent=0.3;trace:observe(a,input,1.6)
assert(second.Stopped==1.5 and second.FinalPosition==0.5 and not second.FadeEndedAt)
input.Position=0;input.WeightCurrent=0;trace:ended(a,input,1.7)
assert(second.FinalPosition==0.5 and second.FadeEndedAt==1.7 and trace:current(a)==nil)
local endedSamples=#second.Samples;trace:observe(a,input,1.8);assert(#second.Samples==endedSamples)
input.Position=1;input.IsPlaying=true;input.Looped=true
local baseline=trace:played(b,input,2,true)
assert(baseline.TrackId~=first.TrackId and baseline.AlreadyPlaying)
assert(trace:played(b,input,2.01,true)==baseline and #rows==3,"inventory must not invent another play")
trace:looped(b,input,2.1);assert(baseline.LoopSignals==1)
input.Position=2;trace:observe(b,input,2.2,"record-stop")
trace:finish(2.3)
assert(baseline.RecordEndedAt==2.3 and baseline.PositionAtRecordStop==2 and not baseline.Stopped)
assert(not first.PositionAtRecordStop and not second.PositionAtRecordStop,"later record stop cannot rewrite historical plays")
assert(trace.Stats.Tracks==2 and trace.Stats.Plays==3 and trace.Stats.Restarts==1 and trace.Stats.BaselinePlays==1)
local active=0;trace:eachActive(function() active=active+1 end);assert(active==0)
-- Missing/invalid properties stay unknown, never become NaN/inf in saved JSON.
local corrupt=trace:played(a,{Position=0/0,Speed=math.huge,Length=0,IsPlaying=true},3,false)
assert(corrupt.StartPosition==nil and corrupt.Speed==nil and trace.Stats.InvalidValues==2)
trace:detach(a,3.1);assert(corrupt.EndReason=="actor-left" and corrupt.Stopped==nil)
-- A missed Stopped signal can be bounded by a false IsPlaying observation.
local polled=trace:played(b,{Position=0,Speed=1,IsPlaying=true},4,false)
trace:observe(b,{Position=0.4,Speed=1,IsPlaying=false},4.5)
assert(polled.Stopped==4.5 and polled.StopSource=="observed-not-playing")
trace:finish(4.6)
print("PASS animation observations: track/play identity, deferred pose, speed 0/reverse, replay isolation, stale signals, fade-out, baseline, clipping, invalid values, detached actor")
