'use strict'
// Only for Bryant Park v01 metre buffers. Source geometry and rig indices
// stay intact. The summer copy uses the park's rental dimensions as a study.
const northWalk=(()=>{
 const inch=.0254
 const size={width:16.5*inch,depth:12*inch,height:18*inch,back:32.5*inch,
   table:28*inch,radius:23.75*inch/2}
 const inPlot=(x,y)=>Math.abs(x-15)<=10.0001&&Math.abs(y-38.5)<=10.0001
 function center(v,start,n){
   const p=[0,0,0]
   for(let i=start;i<start+n;i++)for(let k=0;k<3;k++)p[k]+=v[i*4+k]/n
   return p
 }
 function anchor(v,id){
   const i=id*96
   const [x,y,z]=center(v,i+48,32),[bx,by]=center(v,i+80,16)
   const angle=Math.atan2(bx-x,y-by)
   if(!Number.isFinite(angle)||Math.abs(Math.hypot(x-bx,y-by)-.238)>.001)
     throw Error('Unknown Bryant Park seat layout')
   return {id,x:x-.006*Math.sin(angle),y:y+.006*Math.cos(angle),z:z-.441,angle}
 }
 // Frame and boards use independent finishes. Tag 18 is painted steel,
 // 19 is green-painted timber. Local coordinates stay attached in motion.
 function pivot(){
   // Intersection of the two inclined chair rails in local depth / Z.
   const front=.337/(.424-.011),back=.452/(size.back-.009-.011)
   const rise=.410/(front+back)
   return [-.205+front*rise,.011+rise]
 }
 function chairs(source,detail){
   if(source.length%384)throw Error('Invalid Seats buffer')
   const v=source.slice(),rgba=new Uint8Array(v.buffer)
   const anchors=[]
   for(let id=0;id<v.length/384;id++){
     const seat=anchor(source,id)
     const {x,y,z,angle}=seat
     anchors.push(seat)
     // Include complete three-chair groups at either boundary.
     if(!inPlot(x,y)&&!(Math.abs(y-30.85)<.82&&Math.abs(x-5)<.82))continue
     const c=Math.cos(angle),s=Math.sin(angle)
     const f=(u,t,h)=>[x+c*u-s*t,y+s*u+c*t,z+h]
     for(let j=0;j<96;j++){
       const k=id*384+j*4,dx=v[k]-x,dy=v[k+1]-y
       let u=c*dx+s*dy,t=c*dy-s*dx,h=v[k+2]-z
       if(j<48){
         // A narrow crossed frame with the front rail below the boards.
         const leg=j%24<12
         const top=j%12>=6
         const side=j<24?-1:1
         u=side*.181+(u-side*.196)*.48
         const end=leg?(top?.197:-.205):(top?-.247:.205)
         t=(t-end)*.65+(leg?(top?.132:-.205):end)
         h=top?(leg?.424+(h-.47)*.6:size.back-.009+(h-.854)*.6):.011+h*.55
       }else if(j<80){
         u*=size.width/.45
         t=(t+.006)*size.depth/.409
         h=size.height+(h-.455)*.74
       }else{
         u*=size.width/.44
         const upper=j>=88
         t=(t+.244)*.68+(upper?-.244:-.191)
         h=size.back+(h-.857)*.91
       }
       v.set(f(u,t,h),k)
       rgba.set(j<48?[40,91,71,18]:[52,109,82,19],k*4+12)
     }
     detail(seat,f)
   }
   return {v,anchors}
 }
 function tables(source,detail){
   const v=source.slice(),rgba=new Uint8Array(v.buffer)
   let i=0
   while(i<v.length/4){
     // Two 12-sided cylinders, 16-sided top and optional cup & book.
     const [x,y,z]=center(source,i,12)
     const base=i*4,top=base+64*4
     if(top+63>=source.length||!Number.isFinite(z)||Math.abs(source[top+2]-z-.775)>.001||
         Math.abs(Math.hypot(source[top]-x,source[top+1]-y)-.43)>.001)
       throw Error('Unknown Bryant Park table layout')
     const props=Math.abs(source[base+80*4+2]-z-.775)<.001
     const count=props?128:80
     if(base+count*4>source.length)throw Error('Truncated table layout')
     if(inPlot(x,y)){
       for(let j=0;j<count;j++){
         const k=base+j*4
         if(j>=48&&j<80){
           v[k]=x+(v[k]-x)*size.radius/.43
           v[k+1]=y+(v[k+1]-y)*size.radius/.43
         }
         if(j>=112){v[k]+=.08;v[k+1]-=.072}
         if(j>=36)v[k+2]+=size.table-.775
         if(j<80)rgba.set([44,100,74,18],k*4+12)
       }
       detail(x,y,z,props)
     }
     i+=count
   }
   return v
 }
 return {size,inPlot,pivot,anchor,chairs,tables}
})()
if(typeof module!=='undefined')module.exports=northWalk
