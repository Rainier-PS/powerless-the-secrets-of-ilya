# Usage: DUMP=1 npx vitest run scripts && python3 scripts/voices.py MODEL_DIR
import json,sys,os,base64,numpy as np,lameenc
from kokoro_onnx import Kokoro
V={'narrator':('bm_george',.92),'paedyn':('af_heart',1),'kai':('am_michael',1),'kitt':('bm_fable',.97),'adena':('af_bella',1.04),'elara':('bf_emma',.96),'voss':('am_onyx',.88),'guard':('am_puck',1),'shop':('bm_lewis',.95)}
k=Kokoro(sys.argv[1]+'/kokoro-v1.0.onnx',sys.argv[1]+'/voices-v1.0.bin')
os.makedirs('scripts/cache',exist_ok=True);out={}
for h,(who,text) in json.load(open('scripts/lines.json')).items():
    f=f'scripts/cache/{h}.mp3'
    if not os.path.exists(f):
        voice,speed=V[who];a,sr=k.create(text.replace('“','').replace('”',''),voice=voice,speed=speed,lang='en-gb' if voice[0]=='b' else 'en-us')
        e=lameenc.Encoder();e.set_bit_rate(24);e.set_in_sample_rate(sr);e.set_channels(1);e.silence()
        open(f,'wb').write(bytes(e.encode((np.clip(a,-1,1)*32767).astype(np.int16).tobytes())+e.flush()))
    out[h]=base64.b64encode(open(f,'rb').read()).decode()
os.makedirs('public',exist_ok=True);open('public/voice.js','w').write('window.VOICE='+json.dumps(out))
print(len(out),'lines',os.path.getsize('public/voice.js'),'bytes')
