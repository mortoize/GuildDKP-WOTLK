"""Reproduce the exact reviewed managed-fork extension over a locked real peer.

The original library remains a dependency. Only our additive patch text is
maintained here. Actual local/ZIP peer runs select its real file explicitly.
"""
import hashlib,os,tempfile
from pathlib import Path
import profile_fixture
BASE_SHA='d890e924468bf5b852c7991bf30c33a0e260b30dba8b58f7cf6714989f5b1ea2'
NEXT_SHA='9c9370ace2768dbf795cd744338f78789220f38b1b80c2f5fb63645e8472a13d'
EXTENSION='''-- Optional caller-owned coroutine entry (wire revision stays 1).
-- The caller owns sanitation/tokenization and must run this unprotected entry
-- through coroutine.resume. Default Deserialize above remains protected.
-- Passing the original escape helper preserves the existing string grammar;
-- callers may split its work into bounded chunks and yield between them.
function AceSerializer:DeserializeIterator(iter, decodeString)
\tlocal ctl = iter()
\tif not ctl or ctl~="^1" then
\t\treturn false, "Supplied data is not AceSerializer data (rev 1)"
\tend
\treturn true, DeserializeValue(iter,nil,nil,nil,decodeString)
end
AceSerializer.iteratorDeserializeVersion = 1
AceSerializer.iteratorDeserializeOwner = AceSerializer.Deserialize
'''
def digest(text):return hashlib.sha256(text.encode('utf-8')).hexdigest()
def original_path():return profile_fixture.h.ACE/'AceSerializer-3.0/AceSerializer-3.0.lua'
def candidate_text():
    text=original_path().read_text('utf-8-sig');assert digest(text)==BASE_SHA
    edits=[
        ('local MAJOR,MINOR = "AceSerializer-3.0", 3','local MAJOR,MINOR = "AceSerializer-3.0", 4'),
        ('local function DeserializeValue(iter,single,ctl,data)','local function DeserializeValue(iter,single,ctl,data,decodeString)'),
        ('\t\tres = gsub(data, "~.", DeserializeStringHelper)','\t\tif decodeString then\n\t\t\tres = decodeString(data, DeserializeStringHelper)\n\t\telse\n\t\t\tres = gsub(data, "~.", DeserializeStringHelper)\n\t\tend'),
        ('DeserializeValue(iter,true,ctl,data)','DeserializeValue(iter,true,ctl,data,decodeString)'),
        ('return res,DeserializeValue(iter)','return res,DeserializeValue(iter,nil,nil,nil,decodeString)'),
        ('\treturn pcall(DeserializeValue, iter)\nend\n','\treturn pcall(DeserializeValue, iter)\nend\n\n'+EXTENSION),
    ]
    for old,new in edits:assert old in text; text=text.replace(old,new)
    assert digest(text)==NEXT_SHA,'portable extension differs from actual reviewed fork'
    return text
def peer_file(directory):
    selected=os.environ.get('GDKP_TEST_SERIALIZER_SOURCE')
    if selected:
        p=Path(selected);assert p.is_file();assert digest(p.read_text('utf-8-sig'))==NEXT_SHA
        return p,'actual_peer'
    p=Path(directory)/'serializer_iterator_v1.lua';p.write_text(candidate_text(),'utf-8')
    return p,'exact_locked_peer_extension'
def client(actor='Reader',peer=None):
    previous=os.environ.get('GDKP_TEST_SERIALIZER_SOURCE')
    try:
        if peer is not None:os.environ['GDKP_TEST_SERIALIZER_SOURCE']=str(peer)
        else:os.environ.pop('GDKP_TEST_SERIALIZER_SOURCE',None)
        return profile_fixture.client(actor)
    finally:
        if previous is None:os.environ.pop('GDKP_TEST_SERIALIZER_SOURCE',None)
        else:os.environ['GDKP_TEST_SERIALIZER_SOURCE']=previous
