"""Bounded native receiver + current business callback, actual AceSerializer."""
import unittest
from profile_fixture import client
class CommGuardTests(unittest.TestCase):
    def setUp(self):
        self.l=client('Reader');self.l.execute('Receive=NativeReceive')
    def test_unknown_oversized_and_deep_packets_never_deserialize(self):
        self.l.execute('''local original=A.serializer.Deserialize;local calls=0
          A.serializer.Deserialize=function(...)calls=calls+1;return original(...)end
          Receive(A.serializer:Serialize('UNKNOWN_AUDIT_KIND',{x=1}),'WHISPER','Writer')
          assert(calls==0)
          assert(not A.CommPreflight(string.rep('x',A.CommLimits.bytes+1)))
          local t={};local p=t;for i=1,33 do p.child={};p=p.child end
          local text=A.serializer:Serialize('STATE',t);assert(not A.CommPreflight(text))
          local flat={};for i=1,12000 do flat[i]='value' end
          assert(not A.CommPreflight(A.serializer:Serialize('STATE',flat)))
          assert(calls==0);A.serializer.Deserialize=original''')
    def test_current_state_round_and_final_authority_checks_preserved(self):
        self.l.execute('''State({});assert(A.session and A.session.id=='session1')
          local revision=A.session.revision
          Receive(A.serializer:Serialize('STATE',{id='bad',revision=999,active=true}),'RAID','Reader')
          assert(A.session.id=='session1' and A.session.revision==revision)
          assert(A.CommDiagnostics.parsed>0)''')
    def test_unrelated_sender_channel_and_single_packet_size_are_rejected(self):
        self.l.execute('''local n=A.CommDiagnostics.parsed
          A.BoundedReceive('MORTGDKP2','^1^SFIND^Sx^^','WHISPER','Stranger')
          A.BoundedReceive('MORTGDKP2','^1^SFIND^Sx^^','SAY','Writer')
          A.BoundedReceive('MORTGDKP2',string.rep('x',255),'WHISPER','Writer')
          assert(A.CommDiagnostics.parsed==n and A.CommDiagnostics.rejected>=3)''')
    def test_legacy_prefix_fragments_reassemble_exactly_once(self):
        self.l.execute('''local n=0;local result
          A.RegisterBoundedComm(function(prefix,payload,channel,sender)
            n=n+1;result={prefix,payload,channel,sender}end)
          local text=A.serializer:Serialize('STATE',{padding=string.rep('p',1200)})
          Receive(text,'WHISPER','Writer')
          assert(n==1 and result[1]=='MORTGDKP2' and result[2]==text and result[3]=='WHISPER' and result[4]=='Writer')
          A.BoundedReceive('MORTGDKP2\\3','tail','WHISPER','Writer');assert(n==1)''')
    def test_restart_expiry_context_reset_and_new_stream_are_safe(self):
        self.l.execute('''local n=0;A.RegisterBoundedComm(function()n=n+1 end)
          A.BoundedReceive('MORTGDKP2\\1','old','WHISPER','Writer')
          A.BoundedReceive('MORTGDKP2\\1','^1^SFIND','WHISPER','Writer')
          A.BoundedReceive('MORTGDKP2\\3','^Sx^^','WHISPER','Writer');assert(n==1)
          A.BoundedReceive('MORTGDKP2\\1','^1^SFIND','WHISPER','Writer')
          Now=Now+A.CommLimits.ttl
          A.BoundedReceive('MORTGDKP2\\3','^Sx^^','WHISPER','Writer');assert(n==1)
          A.BoundedReceive('MORTGDKP2\\1','^1^SFIND','WHISPER','Writer')
          Event('PLAYER_ENTERING_WORLD')
          A.BoundedReceive('MORTGDKP2\\3','^Sx^^','WHISPER','Writer');assert(n==1)''')
    def test_large_messages_queue_one_per_frame_and_stop_when_idle(self):
        self.l.execute('''local n=0;A.RegisterBoundedComm(function()n=n+1 end)
          -- Inject legal native chunks with time advancing as CTL would throttle them.
          local text=A.serializer:Serialize('STATE',{padding=string.rep('p',17000)})
          local function packet()
            local size=243;local pos=1
            A.BoundedReceive('MORTGDKP2\\1',text:sub(1,size),'WHISPER','Writer');pos=pos+size
            while pos+size<=#text do Now=Now+.03;A.BoundedReceive('MORTGDKP2\\2',text:sub(pos,pos+size-1),'WHISPER','Writer');pos=pos+size end
            A.BoundedReceive('MORTGDKP2\\3',text:sub(pos),'WHISPER','Writer')
          end
          packet();packet();assert(n==0)
          local f=A.commGuardFrame;f.scripts.OnUpdate(f,.016);assert(n==1)
          f.scripts.OnUpdate(f,.016);assert(n==2 and f.scripts.OnUpdate==nil)''')
    def test_empty_fragment_flood_is_bounded_and_aborts_stream(self):
        self.l.execute('''local n=0;A.RegisterBoundedComm(function()n=n+1 end)
          A.BoundedReceive('MORTGDKP2\\1','^1^SFIND','WHISPER','Writer')
          for i=1,1000 do A.BoundedReceive('MORTGDKP2\\2','','WHISPER','Writer')end
          A.BoundedReceive('MORTGDKP2\\3','^Sx^^','WHISPER','Writer')
          assert(n==0 and A.CommDiagnostics.rejected>0 and A.CommDiagnostics.peakBuffered<=A.CommLimits.buffered)''')
    def test_config_prefix_has_its_own_exact_buffer_limit(self):
        self.l.execute('''local n=0;local size
          A.RegisterBoundedPrefix('MORTGDKPCFG1',function(_,text)n=n+1;size=#text end,8192)
          local function packet(length)
            local text=string.rep('x',length);local prefix='MORTGDKPCFG1';local limit=254-#prefix-1
            A.BoundedReceive(prefix.."\\1",text:sub(1,limit),'WHISPER','Writer')
            local pos=limit+1
            while pos+limit<=#text do Now=Now+.03;A.BoundedReceive(prefix.."\\2",text:sub(pos,pos+limit-1),'WHISPER','Writer');pos=pos+limit end
            Now=Now+.03;A.BoundedReceive(prefix.."\\3",text:sub(pos),'WHISPER','Writer')
          end
          packet(8192);assert(n==1 and size==8192)
          packet(8193);assert(n==1 and A.CommDiagnostics.lastRejected=='buffer')''')
    def test_raid_fragments_do_not_scan_guild_roster_on_guild_event_bursts(self):
        self.l.execute('''GetGuildRosterInfo=function()error('raid path scanned guild')end
          local n=0;A.RegisterBoundedComm(function()n=n+1 end)
          local text=A.serializer:Serialize('FIND','x')
          for i=1,10 do Event('GUILD_ROSTER_UPDATE');A.BoundedReceive('MORTGDKP2',text,'RAID','Writer')end
          assert(n==10)''')
if __name__=='__main__':unittest.main(argv=[__file__],verbosity=2)
