// Run from ProcThreeTree v2.31.0 with meshoptimizer 0.25.0.
import {grow} from './src/grow.js'
import {MeshoptSimplifier as opt} from 'meshoptimizer'
import {writeFileSync} from 'node:fs'
await opt.ready
const names=['Moreton Bay Fig','Coconut Palm','Norfolk Island Pine','Rainbow Eucalyptus','Flat-top Acacia','Kapok']
const hues=[[.065,.127,.033],[.107,.156,.035],[.027,.088,.038],[.062,.125,.081],[.128,.154,.038],[.059,.119,.029]]
for(const [id,species] of names.entries()){
 const {wood,foliage}=grow({species,seed:995+id*71})
 const top=Math.max(...[wood,foliage].map(g=>{g.computeBoundingBox();return g.boundingBox.max.y}))
 const scale=[9.57,11.65,15.23,14.28,7.1,14.31][id]/top
 const leaf=foliage.attributes.position.array
 const count=leaf.length/18
 if(!Number.isInteger(count)||foliage.index.count!==count*12) throw Error('Expected six vertices per folded leaf')
 for(const tier of [0,1]){
  const pos=[],norm=[],rgb=[],uv=[],ix=[]
  const w=wood.attributes.position.array
  const [indices]=opt.simplify(new Uint32Array(wood.index.array),w,3,3*(tier?640:3400),.05,['Prune'])
  const map=new Map()
  for(const j of indices){
   if(!map.has(j)){
    map.set(j,pos.length/3)
    const k=j*3
    pos.push(w[k]*scale,w[k+1]*scale,w[k+2]*scale)
    norm.push(...wood.attributes.normal.array.subarray(k,k+3))
    const b=.62+wood.attributes.color.array[k]*.75
    rgb.push(.105*b,.069*b,.039*b)
    uv.push(0,-1)
   }
   ix.push(map.get(j))
  }
  const n=Math.min(count,tier?520:4400)
  const growth=Math.sqrt(count/n)
  // Stratify across the branch order. Keep both sides of each folded leaf.
  for(let i=0;i<n;i++){
   const index=Math.floor((i+.5)*count/n)
   const k=index*18
   const base=pos.length/3
   const shade=(.8+.42*((index*43)%79)/79)*(.48+.64*leaf[k+1]/top)
   const width=growth*(id===1?1.2:.96)
   const length=id===1?1:Math.pow(growth,.87)
   for(let v=0;v<6;v++){
    const offset=k+v*3
    for(let a=0;a<3;a++){
     const mid=k+(v<3?3:12)+a
     const anchor=leaf[k+3+a]
     const axis=leaf[mid]-anchor
     const across=leaf[offset+a]-leaf[mid]
     pos.push((anchor+axis*length+across*width)*scale)
     norm.push(foliage.attributes.normal.array[offset+a])
     rgb.push(hues[id][a]*shade*(v<3?.86:1.14))
    }
    uv.push(v%3-1,v<3?0:1)
   }
   for(const j of [0,1,4,0,4,3,1,2,5,1,5,4]) ix.push(base+j)
  }
  // TreeGen Godot native mesh stream with bark and leaf vertices in a single surface.
  const stream=[new Uint32Array([pos.length/3,ix.length]),...[pos,norm,rgb,uv].map(a=>new Float32Array(a)),new Uint32Array(pos.length/3),new Uint32Array(ix)]
  writeFileSync('/tmp/bough'+id+tier,Buffer.concat(stream.map(a=>Buffer.from(a.buffer))))
  console.log(species,tier,ix.length/3)
 }
}
