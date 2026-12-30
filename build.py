#!/usr/bin/env python3
'''Build the qualified lower-half-only V8.0 RC9 from user-owned V7 and OS2.x pointer data, with Python only.'''
from pathlib import Path
from collections import defaultdict
import hashlib, sys, os, argparse
from payloads import BOOTSTRAP, MENU_TEMPLATE, RESTORE

ROM=0xf80000; CHIP=0x60000; START=0x4800; END=0x7f70
BASE_SHA1='41f518cb41c1dc1fcc63638320676af54969010c'
CODE_SHA256='601fa35869ac5fe8e16a0aa702f5f090e601b3f2750d905eb37738e47380c814'

def encode(b):
    # Dynamic shortest representation: literals; 8-bit and 12-bit distances
    # in 2B tokens; 16-bit in 3B. Length 3 matches are legal.
    n=len(b);history=defaultdict(list);matches=[]
    classes=[(256,34,2),(4096,6,2),(65536,34,3)]
    for i in range(n):
        best=[(0,0)]*3
        limit=min(34,n-i)
        if limit>=3:
            for j in reversed(history[b[i:i+3]]):
                distance=i-j
                targets=[k for k,(md,ml,c) in enumerate(classes) if distance<md and best[k][0]<min(ml,limit)]
                if not targets:continue
                k=3
                while k<limit and b[j+k]==b[i+k]:k+=1
                for x in targets:
                    l=min(k,classes[x][1])
                    if l>best[x][0]:best[x]=(l,distance)
        matches.append(best);history[b[i:i+3]].append(i)
    cost=[0]*(n+1);choice=[None]*n;cost[n]=1
    for i in range(n-1,-1,-1):
        options=[(1+l+cost[i+l],l,0,-1) for l in range(1,min(127,n-i)+1)]
        for ix,(m,distance) in enumerate(matches[i]):
            options.extend((classes[ix][2]+cost[i+l],l,distance,ix) for l in range(3,m+1))
        v,l,distance,ix=min(options,key=lambda x:(x[0],-x[1],x[2]==0))
        cost[i]=v;choice[i]=(l,distance,ix)
    out=bytearray();i=0
    while i<n:
        l,distance,ix=choice[i]
        if ix==0:out.extend((0x80+l-3,distance))
        elif ix==1:out.extend((0xa0+((distance>>8)<<2)+l-3,distance&255))
        elif ix==2:out.append(0xe0+l-3);out.extend(distance.to_bytes(2,'big'))
        else:out.append(l);out.extend(b[i:i+l])
        i+=l
    out.append(0);assert len(out)==cost[0];return bytes(out)

def decode(src,expected):
    a=bytearray();i=0
    while i<len(src):
        t=src[i];i+=1
        if not t:
            if i!=len(src) or len(a)!=expected:raise ValueError('bad end')
            return bytes(a)
        if t<0x80:
            if i+t>len(src) or len(a)+t>expected:raise ValueError('literal bounds')
            a+=src[i:i+t];i+=t
        else:
            if t<0xa0:n=t-0x80+3;sz=1;high=0
            elif t<0xe0:n=((t-0xa0)&3)+3;sz=1;high=((t-0xa0)>>2)<<8
            else:n=t-0xe0+3;sz=2;high=0
            if i+sz>len(src) or len(a)+n>expected:raise ValueError('match bounds')
            off=high+int.from_bytes(src[i:i+sz],'big');i+=sz
            if not 0<off<=len(a):raise ValueError('match offset')
            for _ in range(n):a.append(a[-off])
    raise ValueError('no terminator')


def sha(b):return hashlib.sha256(b).hexdigest()

def build(orig,out,pointer):
    if not __debug__: raise RuntimeError("Run without -O: assertions enforce ROM safety.")
    assert len(orig)==65536 and hashlib.sha1(orig).hexdigest()==BASE_SHA1
    assert orig[END:]==b'\xff'*(65536-END)
    assert orig[0x11e:0x124]==bytes.fromhex('207c01000000')
    assert orig[0xc6:0xce]==bytes.fromhex('4efb0170000000be')
    assert orig[0x1f4:0x1fc]==bytes.fromhex('207c000601fc4ed0')
    assert orig[0x266:0x26c]==bytes.fromhex('22390000ffff')
    # Keep physical delays original V7; retain old version header in packed data unless it is intentionally changed.
    tail=bytearray(orig[START:END]);assert tail[0x746c-START:0x747c-START]==b'07/15/91 14:41\n\0'
    tail[0x746c-START:0x747c-START]=b'V8.0 RC9\n\0'+b'\0'*6
    # Exact original menus-only code/data reclaim, tied to pinned V7 SHA.
    assert orig[0x5992:0x5996]==bytes.fromhex('4e560000')
    assert orig[0x59ee:0x59f2]==bytes.fromhex('4e560000')
    assert orig[0x5a58:0x5a5c]==bytes.fromhex('4e560000')
    assert orig[0x5834:0x583a]==bytes.fromhex('4eb9000659ee')
    assert orig[0x5846:0x584c]==bytes.fromhex('4eb900065a58')
    assert orig[0x585e:0x5864]==bytes.fromhex('4eb900065aa8')
    assert orig[0x56fc:0x5702]==bytes.fromhex('0c86000000bf')
    assert orig[0x5706:0x570c]==bytes.fromhex('0c86000000ef')
    def patch(off,b):tail[off-START:off-START+len(b)]=b
    patch(0x5992,bytes(0x5aa8-0x5992))
    for off in (0x5992,0x59ee,0x5a58):patch(off,bytes.fromhex('4e75'))
    patch(0x7b90,bytes(864)) # reclaimed bitmap region, writable UI_MODE at first word
    assert orig[0x559e:0x55a4]==bytes.fromhex('4eb9000659ee')
    patch(0x559e,bytes.fromhex('4eb900065992')) # initial old image calls are inert
    assert orig[0x58b8:0x58c0]==bytes.fromhex('4e56000048e73800')
    patch(0x5700,bytes.fromhex('009f'));patch(0x570a,bytes.fromhex('01df'))
    assert orig[0x5712:0x5716]==bytes.fromhex('43f2aa00')
    assert orig[0x5712:0x571c]==bytes.fromhex('43f2aa0020092200e981')
    patch(0x5712,bytes.fromhex('220ac2fc00194e714e71')) # index*25 pixel pitch
    assert orig[0x5726:0x5728]==bytes.fromhex('7058')
    patch(0x5726,bytes.fromhex('7054')) # y upper exclusive 84
    assert orig[0x577c:0x5782]==bytes.fromhex('4a8b660000de')
    packed=encode(bytes(tail));assert decode(packed,len(tail))==tail
    expected_sum=sum(int.from_bytes(tail[i:i+2],'big') for i in range(0,len(tail),2))&65535
    code=BOOTSTRAP;assert len(code)==1688 and sha(code)==CODE_SHA256
    vo=(START+len(packed)+1)&~1
    assert len(MENU_TEMPLATE)==3332 and MENU_TEMPLATE[0xc42:0xc82]==bytes(64)
    diag=MENU_TEMPLATE[:0xc42]+pointer+MENU_TEMPLATE[0xc82:];assert len(diag)==3332 and sha(diag)=='71b61e8bdf59190df8aceaf4aad7fbb4d91900f5a0aa70abc101645bbeedc12c'
    do=(vo+len(code)+1)&~1
    ro=(do+len(diag)+1)&~1
    out=Path(out).resolve();out.mkdir(parents=True,exist_ok=True)
    (out/'packed-layout.inc').write_text(f'.equ PACKED_START, 0x{ROM+START:x}\n.equ PACKED_END, 0x{ROM+START+len(packed):x}\n.equ DEST_START, 0x{CHIP+START:x}\n.equ DEST_END, 0x{CHIP+END:x}\n.equ RESTORE_SUM, 0x{expected_sum:x}\n.equ MENU_HIGH_ADDR, 0x{ROM+do+0x55a:x}\n.equ MENU_POST_ADDR, 0x{ROM+do+0x4e8:x}\n.equ MENU_INFO_ADDR, 0x{ROM+do:x}\n.equ UI_NORMAL_ADDR, 0x{ROM+do+0x868:x}\n.equ UI_PRESSED_ADDR, 0x{ROM+do+0x86c:x}\n.equ UI_CLEANUP_ADDR, 0x{ROM+do+0xb56:x}\n.equ UI_CURSOR_ADDR, 0x{ROM+do+0xbdc:x}\n.equ UI_RELEASE_ADDR, 0x{ROM+do+0x932:x}\n')
    assert (vo,do,ro,expected_sum)==(0x6a8a,0x7122,0x7e26,0xdb8e)
    restore=RESTORE;assert len(restore)==440 and sha(restore)=='b38c3a11ca571980d59f58b80bea6702db2a0bc98a353d444ec2ccccdfb3fa27'
    assert ro+len(restore)<=0x8000
    rom=bytearray(orig);rom[START:0x8000]=b'\xff'*(0x8000-START)
    rom[START:START+len(packed)]=packed;rom[vo:vo+len(code)]=code;rom[do:do+len(diag)]=diag;rom[ro:ro+len(restore)]=restore
    rom[0x11e:0x124]=bytes.fromhex('4ef9')+(ROM+vo).to_bytes(4,'big')
    assert rom[0xc6:0xce]==orig[0xc6:0xce] and rom[0x124:0x138]==orig[0x124:0x138]
    assert orig[0x561a:0x5620]==bytes.fromhex('97cb42aeffec')
    menu_patch=bytes.fromhex('4eb9')+(ROM+do).to_bytes(4,'big')
    assert orig[0x19e:0x1a4]==bytes.fromhex('0c8700000002') and orig[0x1b2:0x1b8]==bytes.fromhex('207c00f80000')
    assert orig[0x66f2:0x66f8]==bytes.fromhex('4eb90006683a')
    rom[0x19e:0x1a4]=bytes.fromhex('4ef9')+(ROM+do+0x4c2).to_bytes(4,'big')
    assert orig[0x6060:0x6066]==bytes.fromhex('4eb9000663f4')
    # JMP decoder replacing MOVEA.L; original final JMP unused.
    rom[0x1f4:0x1fa]=bytes.fromhex('4ef9')+(ROM+ro).to_bytes(4,'big')
    assert rom[0x8000:]==b'\xff'*32768
    assert rom[0x266:0x26c]==orig[0x266:0x26c]
    assert all(START<=i<0x8000 or 0x11e<=i<0x124 or 0x1f4<=i<0x1fa or 0x561a<=i<0x5620 or 0x19e<=i<0x1a4  for i in range(65536) if orig[i]!=rom[i])
    assert len(rom)==65536 and sha(rom)=="08881b696e3926a47ef43c938cbcdc090e67d32034f88e0d593e5a9a9b25dd08"
    # Simulate V7 original ROM copy to CHIP and decompression from ROM,
    # including no overlap even though low CHIP initially holds packed bytes.
    chip=bytearray(0x80000);chip[CHIP:CHIP+END]=rom[:END]
    chip[CHIP+START:CHIP+END]=decode(bytes(rom[START:START+len(packed)]),END-START)
    chip[CHIP+0x11e:CHIP+0x124]=orig[0x11e:0x124];chip[CHIP+0x1f4:CHIP+0x1fa]=orig[0x1f4:0x1fa]
    expected=bytearray(orig[:END]);expected[START:END]=tail;expected[0x561a:0x5620]=menu_patch;chip[CHIP+0x561a:CHIP+0x5620]=menu_patch
    for lo,hi in ((0x19e,0x1a4),):chip[CHIP+lo:CHIP+hi]=orig[lo:hi]
    high_patch=bytes.fromhex('4eb9')+(ROM+do+0x55a).to_bytes(4,'big')
    chip[CHIP+0x66f2:CHIP+0x66f8]=high_patch;expected[0x66f2:0x66f8]=high_patch
    post_patch=bytes.fromhex('4eb9')+(ROM+do+0x4e8).to_bytes(4,'big')
    chip[CHIP+0x6060:CHIP+0x6066]=post_patch;expected[0x6060:0x6066]=post_patch
    for off,sym,opc in [(0x59ee,0x868,'4ef9'),(0x5a58,0x86c,'4ef9'),(0x585e,0xb56,'4eb9'),(0x58b8,0xbdc,'4ef9'),(0x577c,0x932,'4ef9')]:
        data=bytes.fromhex(opc)+(ROM+do+sym).to_bytes(4,'big');chip[CHIP+off:CHIP+off+6]=data;expected[off:off+6]=data
    assert chip[CHIP:CHIP+END]==expected
    (out/'patched-monitor.bin').write_bytes(expected)
    (out/'menu_patch.bin').write_bytes(menu_patch)
    # Packed and original region strictly in lower half; no encoded stream overlaps bootstrap.
    assert START+len(packed)<=vo and vo+len(code)<=do and do+len(diag)<=ro and ro+len(restore)<=0x8000
    files={'A2620-V8.0-RC9-Combined.rom':rom,'A2620-V8.0-RC9-U4-390282-08-ODD.bin':rom[1::2],'A2620-V8.0-RC9-U5-390283-08-EVEN.bin':rom[::2]}
    check=bytearray(65536);check[1::2]=files['A2620-V8.0-RC9-U4-390282-08-ODD.bin'];check[::2]=files['A2620-V8.0-RC9-U5-390283-08-EVEN.bin'];assert check==rom
    for n,b in files.items():(out/n).write_bytes(b)
    (out/'SHA256SUMS.txt').write_text(''.join(f'{sha(b)}  {n}\n' for n,b in files.items()))
    (out/'restored-tail.bin').write_bytes(tail)
    (out/'packed-tail.bin').write_bytes(packed)
    print(f'V7 tail $%04X-$%04X: %d bytes -> %d bytes; word sum $%04X' %(START,END-1,len(tail),len(packed),expected_sum))
    print(f'Packed data $%04X-$%04X, V8 bootstrap $%04X-$%04X, restore $%04X-$%04X ({len(restore)} B), free %d B' %(START,START+len(packed)-1,vo,vo+len(code)-1,ro,ro+len(restore)-1,0x8000-ro-len(restore)))
    print('Exact patched monitor tail restoration; only pinned menu functions, bitmaps, hitbox, version modified; all upper bytes FF.')
    print((out/'SHA256SUMS.txt').read_text(),end='')

def read_pointer(path):
    raw=Path(path).read_bytes()
    if len(raw)==64:
        data=raw
    else:
        text=raw.decode('ascii').replace('\r','')
        lines=text.splitlines()
        assert 'OFFSET FFFE FFFF' in lines and 'COLORS 0E44 0000 0EEA' in lines, 'Expected standard OS 2.x hotspot and colors'
        start=lines.index('SPRITE')+1
        words=[int(w,16) for line in lines[start:] for w in line.split()]
        assert len(words)==36, 'Unexpected PointerMatrix length'
        data=b''.join(w.to_bytes(2,'big') for w in words[2:34])
    assert len(data)==64 and sha(data)=='e31b9a3113be4e63ca6e9ff2e263b38d8f7d3faa699eac9281c215fe56e93c35', 'Pointer asset differs from the qualified OS 2.x default'
    return data

if __name__=='__main__':
    ap=argparse.ArgumentParser(description='Build A2620 V8 from your authorized Commodore V7 and local OS 2.x pointer data.')
    inp=ap.add_mutually_exclusive_group(required=True)
    inp.add_argument('--v7',type=Path,help='Combined V7 65536-byte ROM')
    inp.add_argument('--odd',type=Path,help='U4 390282-07 odd EPROM dump (requires --even)')
    ap.add_argument('--even',type=Path,help='U5 390283-07 even EPROM dump')
    ap.add_argument('--pointer',type=Path,required=True,help='Output from PointerDump or 64-byte sprite matrix')
    ap.add_argument('--output',type=Path,default=Path('output'))
    args=ap.parse_args()
    if args.v7:
        if args.even:ap.error('--even requires --odd')
        orig=args.v7.read_bytes()
    else:
        if not args.even:ap.error('--odd requires --even')
        odd,even=args.odd.read_bytes(),args.even.read_bytes()
        assert len(odd)==len(even)==32768
        orig=bytearray(65536);orig[1::2]=odd;orig[::2]=even;orig=bytes(orig)
    build(orig,args.output,read_pointer(args.pointer))
