let a:AudioContext,out:GainNode,buf:AudioBuffer,water:GainNode,beat=0,on=true,zone='palace',note=4,key=1,damp=0
const live=()=>a&&a.state==='running'&&on
function tone(f:number,d:number,v=.08,t=0,type:OscillatorType='triangle',to=f){if(!a)return
  const o=a.createOscillator(),g=a.createGain(),s=a.currentTime+t
  o.type=type;o.frequency.setValueAtTime(f,s);o.frequency.exponentialRampToValueAtTime(to,s+d);g.gain.setValueAtTime(0,s);g.gain.linearRampToValueAtTime(v,s+Math.min(.5,d/4));g.gain.exponentialRampToValueAtTime(.001,s+d)
  o.connect(g).connect(out);o.start(s);o.stop(s+d)}
function noise(f:number,type:BiquadFilterType,v:number){const n=a.createBufferSource(),q=a.createBiquadFilter(),g=a.createGain();n.buffer=buf;n.loop=true;q.type=type;q.frequency.value=f;g.gain.value=v;n.connect(q).connect(g).connect(out);return {n,g}}
function hiss(f:number,d:number,v:number,t=0,type:BiquadFilterType='bandpass'){if(!a)return;const {n,g}=noise(f,type,0),s=a.currentTime+t;g.gain.setValueAtTime(v,s);g.gain.exponentialRampToValueAtTime(.001,s+d);n.start(s);n.stop(s+d)}
function music(){if(!live())return
  const ch=[[110,165,262],[87,175,220],[131,196,330],[98,147,247],[110,220,262],[73,147,220],[87,131,262],[82,165,247]][beat++%8].map(f=>f*key),scale=[440,494,523,587,659,784,880,988]
  ch.forEach(f=>tone(f,5.6,.03,0,'sine'));tone(ch[0]/2,4,.04,0,'sine')
  for(let i=0;i<6;i++){tone(ch[i%3]*2,1,.012,i*.8);if(beat%4>1&&Math.random()<.5){note=Math.max(0,Math.min(7,note+(Math.random()*5|0)-2));tone(scale[note],1.6,.022,i*.8,'sine')}}}
function ambient(){if(!live())return;const r=Math.random(),q=Math.random()
  if(q<.008){tone(340,.4,.028,0,'sine',300);tone(300,.9,.028,.55,'sine',255)}else if(q<.02)[1568,2093,2637].forEach((f,i)=>tone(f,1.8,.008,i*.19,'sine'))
  if(damp>.45&&q>.93)for(let i=0;i<3;i++)tone(170+q*60,.09,.018,i*.13,'square',120)
  if(zone==='market'&&q>.9){tone(2450,.16,.02,0,'square');tone(2440,.3,.018,.28,'square')}
  if((zone==='forest'||zone==='garden')&&q>.85)for(let i=0;i<3;i++)tone(3100-i*260,.16,.012,i*.2,'sine',2500-i*200)
  if((zone==='forest'||zone==='garden')&&r<.5){const f=2200+Math.random()*1600;for(let i=0;i<1+r*6;i++)tone(f,.09,.014,i*.12,'sine',f*1.35)}
  else if(zone==='market'){hiss(350+r*500,.5,.035);if(r<.12)tone(1320,1.4,.025,0,'sine')}
  else if(zone==='cave'&&r<.5)tone(900+r*900,.25,.035,0,'sine',500)
  else if(zone==='ruin'&&r<.25)tone(300,1.8,.018,0,'sine',260)
  else if(zone==='palace'&&r<.07){tone(392,3.5,.035,0,'sine');tone(784,2.5,.012,0,'sine')}
  else if(zone==='field'&&r<.3)for(let i=0;i<4;i++)tone(4200,.04,.006,i*.07,'square')
  if(r>.93)hiss(400,2.5,.018,0,'lowpass')}
export function start(){if(!a){a=new AudioContext();out=a.createGain();out.gain.value=on?1:0;out.connect(a.destination)
    buf=a.createBuffer(1,a.sampleRate*2,a.sampleRate);const d=buf.getChannelData(0);for(let i=0;i<d.length;i++)d[i]=Math.random()*2-1
    const w=noise(800,'bandpass',0);w.n.start();water=w.g;noise(220,'lowpass',.025).n.start();a.resume().then(music);setInterval(music,4800);setInterval(ambient,650)}if(!held)a.resume()}
let held=false
export const hold=(p:boolean)=>{held=p;if(a)p?a.suspend():a.resume()}
export const ambience=(z:string,wet:number)=>{zone=z;damp=wet;water?.gain.setTargetAtTime(wet*.11,a.currentTime,.4)}
export const mute=()=>{on=!on;if(out){out.gain.cancelScheduledValues(0);out.gain.value=on?1:0}return on}
export const prefs={ui:true,buzz:true}
try{prefs.ui=localStorage.getItem('ilya-ui')!=='0';prefs.buzz=localStorage.getItem('ilya-buzz')!=='0'}catch{}
export const setPref=(k:'ui'|'buzz',v:boolean)=>{prefs[k]=v;try{localStorage.setItem('ilya-'+k,v?'1':'0')}catch{}}
const buzz=(p:number|number[])=>{if(prefs.buzz)navigator.vibrate?.(p)}
// Interface sounds use their own context so they still play while the pause menu suspends the game audio.
let ux:AudioContext
function blip(f:number,d:number,v:number,t=0,to=f){if(!on||!prefs.ui)return;ux??=new AudioContext();ux.resume()
  const o=ux.createOscillator(),g=ux.createGain(),s=ux.currentTime+t
  o.frequency.setValueAtTime(f,s);o.frequency.exponentialRampToValueAtTime(to,s+d);g.gain.setValueAtTime(0,s);g.gain.linearRampToValueAtTime(v,s+.006);g.gain.exponentialRampToValueAtTime(.001,s+d)
  o.connect(g).connect(ux.destination);o.start(s);o.stop(s+d)}
export const sfx={ui:()=>{buzz(12);blip(196,.09,.12,0,130);blip(784,.22,.04,.008);blip(1175,.3,.022,.035)},back:()=>{buzz(8);blip(587,.14,.045,0,523);blip(392,.22,.045,.06)},hover:()=>blip(1568,.05,.012),type:(who='')=>tone((({paedyn:720,kai:290,kitt:390,adena:880,elara:810,voss:190,guard:250,shop:310} as any)[who]??1100)*(.94+Math.random()*.12),.04,.012),connect:()=>{[392,494,587,784,988].forEach((f,i)=>tone(f,1.1,.06,i*.07));hiss(5000,.5,.025,.2,'highpass')},
  step:(s:string)=>s==='wood'?tone(130,.09,.1,0,'square',80):hiss((s==='stone'?1900:700)*(.7+Math.random()*.6),.07,s==='stone'?.09:.07),
  page:()=>{if(!prefs.ui)return;hiss(3000,.18,.05,0,'highpass');hiss(2200,.12,.04,.1,'highpass')},map:()=>{if(!prefs.ui)return;hiss(1200,.35,.08);tone(330,.3,.04,.1)},
  clue:()=>{buzz([20,40,20]);const v=[[523,659,784,1047],[587,740,880,1175],[494,622,740,988]][Math.random()*3|0];v.forEach((f,i)=>{tone(f,.7,.08,i*.1);tone(f*2,.5,.015,i*.1+.05,'sine')})},bad:()=>{buzz([60,40,60]);tone(150,.25,.08,0,'sawtooth');tone(110,.35,.08,.12,'sawtooth')},
  chapter:()=>{hiss(200,1.8,.12,0,'lowpass');[196,247,294,392].forEach((f,i)=>tone(f,2.4,.09,i*.22))}}
export const setKey=(c:number)=>{key=[1,.944,1.06,.891,1.122][c]}
export const duck=(d:boolean)=>{if(a&&on)out.gain.setTargetAtTime(d?.4:1,a.currentTime,.2)}
