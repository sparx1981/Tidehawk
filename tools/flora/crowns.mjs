// Run in ProcThreeTree v2.31.0 with three 0.187.0 installed.
import {grow} from './src/grow.js'
import {writeFileSync} from 'node:fs'
import {execFileSync} from 'node:child_process'
const species=['Moreton Bay Fig','Coconut Palm','Norfolk Island Pine','Rainbow Eucalyptus','Flat-top Acacia','Kapok']
for(const [id,name] of species.entries()){
 const {wood,foliage}=grow({species:name,seed:995+id*71})
 const data=[]
 for (const g of [wood,foliage]){
  const {position,normal,color}=g.attributes
  for(const a of [new Uint32Array([position.count,g.index.count]),position.array,normal.array,color.array,new Uint32Array(g.index.array)])
   data.push(Buffer.from(a.buffer,a.byteOffset,a.byteLength))
 }
 writeFileSync('/tmp/crown.bin',Buffer.concat(data))
 console.log(name,foliage.index.count)
 execFileSync('python',['tools/flora/crowns.py',String(id)],{stdio:'inherit'})
}
