"""Current TOC fixtures for composed-profile scenarios. No game process."""
from pathlib import Path
import importlib.util, os

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('profile_current_toc', ROOT/'Planning/2026-11-28/audit_bidbar_scenarios.py')
h = importlib.util.module_from_spec(spec)
spec.loader.exec_module(h)

def client(actor='Writer'):
    if os.environ.get('GDKP_TEST_SOURCE'):h.SOURCE=Path(os.environ['GDKP_TEST_SOURCE'])
    lua = h.client()
    lua.globals().Me = actor
    lua.execute("Event('PLAYER_ENTERING_WORLD');A.LMItemAllowed=function()return true end;A.RaidItemIsBoE=function()return false end;checks=0;function check(v,m)checks=checks+1;assert(v,m)end")
    return lua

def flush(clients):
    for _ in range(40):
        count = 0
        for sender, lua in clients.items():
            packets = list(lua.globals().NetOut.values())
            lua.execute('NetOut={}')
            for packet in packets:
                count += 1
                for recipient, remote in clients.items():
                    if recipient != sender and (packet[4] is None or packet[4] == recipient):
                        remote.globals().Receive(packet[2], packet[3], sender)
        if not count:
            return
    raise AssertionError('Unexpected protocol loop')
