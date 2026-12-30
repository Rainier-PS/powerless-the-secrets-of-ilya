import {test} from 'vitest'
import {writeFileSync} from 'fs'
import {chapters,clues} from '../src/story'
import {talk,open,shut,prologue,endings} from '../src/lines'
import {key} from '../src/voice'
test.skipIf(!process.env.DUMP)('dump spoken lines',()=>{
  const out:Record<string,[string,string]>={},add=(w:string,t:string)=>{out[key(w,t)]=[w,t]}
  for(const l of Object.values(talk).flat()){const [w,t]=l.split('|');for(const id of w==='H'||w==='O'?['paedyn','kai']:[w||'narrator'])add(id,t)}
  for(const c of chapters)for(const p of c.spots)add(p.id==='s'||p.id==='w'?'narrator':p.who??'narrator',p.text+(p.puzzle?' '+p.puzzle.q:''))
  for(const t of [...Object.values(clues).map(c=>'Evidence recorded. '+c),'The court has heard you.','You agree on a course, for now.','That does not fit. Read the clue again.',...open,...shut,...prologue.split('|'),...Object.values(endings)])add('narrator',t)
  writeFileSync('scripts/lines.json',JSON.stringify(out))})
