// Run from a ProcThreeTree v2.31.0 checkout. Emit the native importer mesh stream.
import {grow} from './src/grow.js'
import {writeFileSync} from 'node:fs'
for(const [id,species] of ['Moreton Bay Fig','Coconut Palm','Common Box','Boston Fern','Kangaroo Grass'].entries()){
 const recipe={species,seed:995,...(id>=3?{detail:'closeup'}:{})}
 const {wood,foliage}=grow(recipe)
 const top=Math.max(...[wood,foliage].map(g=>{g.computeBoundingBox();return g.boundingBox.max.y}))
 const scale=[10,11,1.8,.9,1][id]/top
 const stream=[]
 for(const [bark,g] of [[true,wood],[false,foliage]]){
  const {position,normal,color,uv}=g.attributes
  const wind=new Uint8Array(position.count*4)
  for(let i=0;i<position.count;i++){
   const h=Math.max(0,position.getY(i)/top)
   wind[4*i]=Math.round(255*h*h*(bark?.15:1))
   wind[4*i+1]=bark?0:255
   const light=(.5+.5*h)*(.65+color.getY(i))
   const rgb=bark?[.15,.096,.05]:[[.066,.148,.044],[.115,.18,.04],[.074,.143,.044],[.083,.19,.036],[.22,.24,.07]][id]
   color.setXYZ(i,...rgb.map(c=>c*light))
  }
  g.scale(scale,scale,scale)
  for(const data of [new Uint32Array([position.count,g.index.count]),position.array,normal.array,color.array,uv.array,wind,new Uint32Array(g.index.array)])
   stream.push(Buffer.from(data.buffer,data.byteOffset,data.byteLength))
 }
 console.log(id,species,top,stream.reduce((n,v)=>n+v.length,0))
 writeFileSync('/tmp/plant'+id,Buffer.concat(stream))
}
