"""Provider behavior with native effects recorded in isolated Lua 5.1."""
import os
from pathlib import Path
import unittest
import zipfile
from lupa.lua51 import LuaRuntime
ROOT=Path(__file__).resolve().parents[1]
ADDON='ElvUI_GuildDKP'
def source(name):
    archive=os.environ.get('WHISPER_TEST_ARCHIVE')
    if archive:
        with zipfile.ZipFile(archive)as z:return z.read(ADDON+'/'+name).decode('utf-8-sig')
    return (ROOT/'Source'/ADDON/name).read_text('utf-8-sig')
def runtime():
    v=LuaRuntime(unpack_returned_tuples=True)
    v.execute((ROOT/'Development/IntegrationFixtures/integration_whisper335.lua').read_text('utf-8'))
    v.execute((ROOT/'Development/IntegrationFixtures/integration_libstub.lua').read_text('utf-8'))
    v.execute(source('Queries.lua'),ADDON,v.globals().A)
    v.execute(source('Libs/LibMortoizeWhisper-1.0/LibMortoizeWhisper-1.0.lua'))
    v.execute(source('WhisperProvider.lua'),ADDON,v.globals().A)
    v.execute("W=LibStub('LibMortoizeWhisper-1.0');W.settings.language='huHU';W.ready=true")
    return v
class WhisperOutcomeTests(unittest.TestCase):
    def test_outcome_burst_is_sent_before_notified(self):
        v=runtime();v.execute("W.nextSend=Now+1;requests={};for i=1,20 do local r={whisperNotify='User'..string.char(64+i)};requests[i]=r;A.WhisperMainOutcome(r,true);assert(not r.whisperNotified)end;Drain();for _,r in ipairs(requests)do assert(r.whisperNotified)end")
        self.assertEqual(20,len(v.globals().Sent))
    def test_failed_send_never_marks_notified_and_can_be_retried(self):
        v=runtime();v.execute("nativeSend=SendChatMessage;function SendChatMessage()return false end;r={whisperNotify='Hunter'};A.WhisperMainOutcome(r,true);Drain();assert(not r.whisperNotified);SendChatMessage=nativeSend;A.WhisperMainOutcome(r,true);Drain()")
        self.assertTrue(v.eval('r.whisperNotified'));self.assertEqual(1,len(v.globals().Sent))
    def test_duplicate_completion_while_queued_sends_once(self):
        v=runtime();v.execute("W.nextSend=Now+1;r={whisperNotify='Hunter'};A.WhisperMainOutcome(r,true);A.WhisperMainOutcome(r,true);Drain();A.WhisperMainOutcome(r,true);Drain()")
        self.assertTrue(v.eval('r.whisperNotified'));self.assertEqual(1,len(v.globals().Sent))
    def test_full_outcome_queue_rejects_without_false_notification(self):
        v=runtime();v.execute("W.nextSend=Now+1;for i=1,32 do assert(W:Outcome('User'..string.char(64+i),'done'))end;r={whisperNotify='Hunter'};A.WhisperMainOutcome(r,true)")
        self.assertFalse(v.eval('r.whisperNotified==true'));self.assertEqual(32,v.eval('#W.queue'))
    def test_dkp_help_and_balance_keep_native_owner(self):
        v=runtime();text=v.eval("W:Catalogue('dkp','huHU')")
        self.assertIn('Officer Note',text);self.assertIn('nettó',text);self.assertEqual(0,v.eval('Count(Book.linkRequests)'))
        v.execute("Event('CHAT_MSG_WHISPER','?dkp','Requester')")
        self.assertEqual('Main/DKP bank: Mortoize, Nettó: 120, Bruttó: 450',v.globals().Sent[1].text)
if __name__=='__main__':unittest.main(verbosity=2)
