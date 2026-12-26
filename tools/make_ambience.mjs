import {writeFileSync} from 'node:fs';
const rate=22050, tau=2*Math.PI;
function save(name,x){
 const b=Buffer.alloc(44+x.length*2);
 b.write('RIFF');b.writeUInt32LE(b.length-8,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);
 b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(rate,24);b.writeUInt32LE(rate*2,28);
 b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(x.length*2,40);
 for(let i=0;i<x.length;i++)b.writeInt16LE(Math.round(Math.max(-1,Math.min(1,x[i]))*32767),44+i*2);
 writeFileSync('assets/audio/'+name+'.wav',b);
}
function tone(name,d,fn){let a=new Float32Array(Math.round(rate*d));for(let i=0;i<a.length;i++)a[i]=fn(i/rate);save(name,a)}
tone('room',4,t=>0.009*Math.sin(tau*120*t)+0.003*Math.sin(tau*240*t)+0.0015*Math.sin(tau*360*t));
let seed=2378;function rand(){seed^=seed<<13;seed^=seed>>>17;seed^=seed<<5;return (seed>>>0)/2147483648-1}
for(const [name,cut,slow,amp] of [['rain',0.18,0.018,0.045],['wind',0.025,0.004,0.04]]){
 const n=rate*8, noise=Float32Array.from({length:n},rand), a=new Float32Array(n);
 let f=0,g=0;
 for(let i=0;i<n*2;i++){
  const j=i%n;f+=(noise[j]-f)*cut;g+=(noise[j]-g)*slow;
  if(i>=n)a[j]=(f-g)*(0.8+0.2*Math.cos(tau*j/n));
 }
 let peak=0;for(const v of a)peak=Math.max(peak,Math.abs(v));
 for(let i=0;i<n;i++)a[i]*=amp/peak;save(name,a);
}
for(const [name,notes] of [['radio_key',[720,920]],['radio_open',[660,880,990]],['radio_roger',[880,660]]]){
 const step=0.13;
 tone(name,notes.length*step+0.08,t=>{
  let j=Math.floor(t/step);if(j>=notes.length)return 0;
  let u=t-j*step, env=Math.min(1,u*80,(step-u)*60);
  return 0.075*Math.max(0,env)*Math.sin(tau*notes[j]*u);
 });
}
