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
// Radio TX start and end must be unmistakably different: a short key click plus
// rising high pair when opening, a lower, longer falling doublet when closing.
tone('radio_key',0.31,t=>{
 const click=t<0.035 ? Math.sin(tau*6100*t)*Math.sin(tau*3170*t)*Math.exp(-t*130)*0.32 : 0;
 const beep=(at,f,dur,amp)=>{const u=t-at;if(u<0||u>dur)return 0;const env=Math.min(1,u*100,(dur-u)*24);return amp*env*(Math.sin(tau*f*u)+0.18*Math.sin(tau*f*2.02*u));};
 return click+beep(0.045,1120,0.075,0.17)+beep(0.16,1580,0.085,0.15);
});
tone('radio_open',0.47,t=>{
 const notes=[660,880,990],step=0.13,j=Math.floor(t/step);if(j>=notes.length)return 0;
 const u=t-j*step,env=Math.min(1,u*80,(step-u)*60);
 return 0.075*Math.max(0,env)*Math.sin(tau*notes[j]*u);
});
tone('radio_roger',0.54,t=>{
 const beep=(at,f,dur,amp)=>{const u=t-at;if(u<0||u>dur)return 0;const env=Math.min(1,u*75,(dur-u)*7);return amp*env*(Math.sin(tau*f*u)+0.24*Math.sin(tau*f*2.01*u));};
 return beep(0.025,540,0.19,0.17)+beep(0.285,360,0.22,0.19);
});
