'use strict'
// One-time summer geometry. Distinct batches keep rigging, fittings and
// audience reversible when the viewer scrubs across an event boundary.
function festival({quad,limb,oval,flush}){
 const tau=Math.PI*2
 let seed=220831
 const rand=()=>((seed=Math.imul(1664525,seed)+1013904223)>>>0)/4294967296
 const pick=list=>list[Math.floor(list.length*rand())]
 const black=0x23343c,steel=0x687779,cream=0xffedcf,amber=0xffb841
 function box(x,y,z,w,d,h,color,tag=20){
   const p=[]
   for(const k of [0,h])for(const [u,v] of [[-1,-1],[1,-1],[1,1],[-1,1]])
     p.push([x+u*w/2,y+v*d/2,z+k])
   for(const face of [[0,1,2,3],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]])
     quad(face.map(i=>p[i]),color,tag)
 }
 const tube=(a,b,r=.065,c=steel)=>limb(a,b,r,r,c,6)
 box(-31,0,.07,7.4,19,.98,black)
 for(let i=0;i<19;i++)box(-31,i-9,1.05,7.41,.99,.07,0x946d4d)
 for(let k=0;k<4;k++)box(-27+k*.42,-7,.07,.42,2,1.05-.245*k,steel)
 for(const y of [-11.8,11.8]){
   box(-31,y,.07,2.4,1.7,1.3,steel)
   box(-28,y,.07,1.9,1.7,.84,black)
   for(const x of [-31.95,-30.05,-28.66,-27.34])box(x,y,.07,.08,1.74,x<-29?1.31:.85,cream)
 }
 flush('Podium')
 for(const y of [-8.6,8.6])for(const x of [-33.8,-28.3]){
   for(const k of [-.24,.24])tube([x,y+k,1.12],[x,y+k,10.12],.086)
   for(let i=0;i<12;i++){
     const d=i%2?.24:-.24
     tube([x,y+d,1.12+i*.75],[x,y-d,1.87+i*.75],.047)
   }
 }
 for(const x of [-28.3,-33.8]){
   for(const z of [9.57,10.12])tube([x,-8.84,z],[x,8.84,z],.09)
   for(let i=0;i<26;i++)tube([x,-8.84+.68*i,i%2?9.57:10.12],[x,-8.16+.68*i,i%2?10.12:9.57],.052)
 }
 flush('Truss')
 for(const y of [-7.93,7.93]){
   for(let i=0;i<3;i++){
     box(-28.35,y,1.12+1.16*i,1.2,1.16,1.15,black)
     oval([-27.74,y,1.67+1.16*i],.06,.41,.41,0x182227)
   }
 }
 flush('Sound')
 box(-32,0,1.12,.28,16.9,8.42,black)
 quad([[-31.84,-7.35,1.85],[-31.84,7.35,1.85],[-31.84,7.35,9.08],[-31.84,-7.35,9.08]],cream,21)
 flush('Screen')
 box(-31,0,10.12,7.3,19.1,.21,black)
 for(let i=-12;i<=12;i++){
   box(-33.45,i*.64,1.12,.32,.65,8.5,i%2?0x6d2740:0x983452)
   if(i%2===0)box(-33.23,i*.64,1.14,.1,.06,7.9,amber,22)
 }
 for(let i=-6;i<=6;i++){
   tube([-28.32,i*1.17,9.6],[-28.32,i*1.17,9.08],.08,black)
   oval([-28.32,i*1.17,9],.23,.24,.25,black)
   box(-28.15,i*1.17,8.85,.12,.31,.28,i%3?amber:0x83eaf1,22)
 }
 flush('Canopy')
 const skin=[0x955739,0xd3996c,0xf7c9a6,0x774530,0xe0a979]
 const clothes=[0x417592,0xffd08f,0xe86a43,0xffefcd,0x459d92,0x783854,0x363f54]
 function guest(x,y,z,standing){
   const sign=standing?1:-1,hip=z+(standing?.89:.135)
   const h=hip+.43+rand()*.095,face=pick(skin),coat=pick(clothes)
   limb([x,y,hip],[x,y,h],.17,.201,coat)
   oval([x,y,h+.137],.15,.151,.174,face)
   oval([x-.034*sign,y,h+.21],.165,.16,.136,pick([0x593528,0x201d25,0xce864b]))
   for(const j of [-1,1]){
     const knee=[x+(standing?.03:-.35),y+.13*j,z+(standing?.45:.23)]
     const foot=[x+(standing?.065:-.67),y+.16*j,z+.071]
     tube([x,y+.09*j,hip],knee,.091,black)
     tube(knee,foot,.076,black)
     oval(foot,.108,.075,.067,cream)
     const elbow=[x+.1*sign,y+.21*j,h-.28]
     tube([x,y+.16*j,h-.05],elbow,.078,coat)
     tube(elbow,[x+.3*sign,y+.16*j,h-(standing?.12:.38)],.054,face)
   }
 }
 for(let j=-4;j<=4;j++){
   guest(-30+.25*(j%2),j*1.41,1.12,true)
   tube([-29.38,j*1.41,1.12],[-29.38,j*1.41,2.55],.022,black)
   tube([-29.38,j*1.41,2.55],[-29.68,j*1.41,2.6],.04,black)
 }
 flush('Performers')
 // Paired viewers leave a centre aisle and two cross paths.
 for(let row=0;row<10;row++){
   for(let col=-6;col<=6;col++){
     if(col===0||rand()<.18)continue
     const x=-20+row*3.3+rand()*.92+(row>4?1.6:0),y=col*2.81+rand()*.65
     const color=pick([0xa85548,0x426b85,0xffdeb0,0x8e8196,0xd79042,0x429683])
     box(x,y,.071,2.35,2.22,.015,color)
     for(const side of [-1,1])box(x+.99*side,y,.086,.05,2.22,.004,cream)
     guest(x+.37,y-.47,.086,false)
     if(rand()>.16)guest(x+.35,y+.41,.086,false)
     oval([x-.41,y+.81,.173],.15,.14,.09,0xa57242)
   }
   flush('Row'+row)
 }
 // A thin carpet of windblown leaves near the north walk.
 for(let i=0;i<560;i++){
   const x=5+rand()*20,y=36.5+rand()*4.1,a=rand()*tau
   const p=(u,v,z)=>[x+u*Math.cos(a)-v*Math.sin(a),y+u*Math.sin(a)+v*Math.cos(a),z]
   quad([p(-.068,0,.016),p(0,-.044,.015),p(.083,0,.025),p(.014,.042,.018)],
      pick([0xb6652d,0xe6aa32,0xc88b35,0xb15421,0xe9c062]),20)
 }
 flush('Fallen')
}
