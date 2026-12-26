import {writeFileSync, mkdirSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
const here=p=>fileURLToPath(new URL(p,import.meta.url));
const ppq=480;
function vlq(n){let a=[n&127];while(n>>=7)a.unshift((n&127)|128);return a}
function chunk(id,b){let h=Buffer.alloc(8);h.write(id);h.writeUInt32BE(b.length,4);return Buffer.concat([h,Buffer.from(b)])}
function write(name,bpm,parts){
 let tracks=[];
 for(let ch=0;ch<parts.length;ch++){
  const [program,notes]=parts[ch], ev=[[0,0,[0xc0|ch,program]]];
  if(ch===0){let us=Math.round(60000000/bpm);ev.push([0,-1,[255,81,3,(us>>16)&255,(us>>8)&255,us&255]])}
  for(const [beat,pitch,dur,vel] of notes){ev.push([Math.round(beat*ppq),1,[0x90|ch,pitch,vel]],[Math.round((beat+dur)*ppq),0,[0x80|ch,pitch,0]])}
  ev.sort((a,b)=>a[0]-b[0]||a[1]-b[1]);
  let last=0, data=[];for(const [t,,m] of ev){data.push(...vlq(t-last),...m);last=t}data.push(0,255,47,0);
  tracks.push(chunk('MTrk',data));
 }
 let hdr=Buffer.alloc(6);hdr.writeUInt16BE(1);hdr.writeUInt16BE(tracks.length,2);hdr.writeUInt16BE(ppq,4);
 writeFileSync(here('./scores/'+name+'.mid'),Buffer.concat([chunk('MThd',hdr),...tracks]));
}
// Original melodies and arrangements. Each score uses General MIDI instrument numbers.
const motifs=[
 [0,2,4,7,9,7,4,2,0,4,5,9,7,5,4,2],
 [0,4,7,11,12,9,7,4,5,9,7,5,4,2,0,-1],
 [0,3,7,10,12,10,7,5,3,5,7,3,2,0,-2,0],
 [0,2,5,9,7,5,2,4,5,7,9,12,11,7,4,2]
];
const configs=[
 ['stage_guitar',82,57,2,[27],0],
 ['stage_trio',96,62,0,[0,40,41],1],
 ['stage_orchestra',104,60,1,[0,40,41,42,73,68,60],3],
 ['bgm_warm',78,60,0,[0,42,68],0],
 ['bgm_strings',88,62,1,[40,41,42],1],
 ['bgm_guitar',92,55,2,[24,32,73],2],
 ['bgm_winds',84,65,3,[73,68,70,42],3]
];
for(const [name,bpm,root,mi,inst,variant] of configs){
 const parts=inst.map(p=>[p,[]]), melody=motifs[mi];
 const chords=variant===2?[[0,3,7],[5,8,12],[3,7,10],[7,10,14]]:[[0,4,7],[5,9,12],[2,5,9],[7,11,14]];
 for(let bar=0;bar<16;bar++){
  const chord=chords[bar%4], base=bar*4;
  for(let j=0;j<4;j++){
   let pitch=root+melody[(bar*4+j)%melody.length]+(bar>=8&&bar%4===2?12:0);
   parts[0][1].push([base+j+(j%2?0.025:0),pitch,0.78+(j===3?0.12:0),Math.round(71+9*Math.sin((bar*4+j)*0.7))]);
  }
  if(inst.length===1){
   for(let j=0;j<2;j++)parts[0][1].push([base+j*2,root-12+chord[j?2:0],1.55,60]);
  } else {
   for(let p=1;p<parts.length;p++){
    if(p===1)parts[p][1].push([base,root-12+chord[0],3.75,62]);
    else {
     const n=chord[(p-1)%3];let pitch=root-12+n+(p>3?12:0);
     if(p%2===0)parts[p][1].push([base+0.03*p,pitch,3.55,55+p*2]);
     else for(let j=0;j<4;j++)parts[p][1].push([base+j+0.03*p,pitch,0.75,54+p*2]);
    }
   }
  }
 }
 write(name,bpm,parts);
}
