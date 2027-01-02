'use strict'
// New York civil calendar, June 2026 through May 2027. UTC indexes local
// date labels only. All intervals include the start and exclude the end.
const parkYear=(()=>{
 const epoch=Date.UTC(2026,5,1),ms=86400000,days=365
 const date=i=>new Date(epoch+i*ms).toISOString().slice(0,10)
 function index(s){
   const i=(Date.parse(s+'T00:00:00Z')-epoch)/ms
   if(!Number.isInteger(i)||i<0||i>=days||date(i)!==s)throw RangeError('Outside review calendar')
   return i
 }
 const span=(...dates)=>dates.map(index)
 // Start of installation, public opening, first closed day, removal complete.
 const rink=span('2026-10-01','2026-10-28','2027-03-01','2027-03-12')
 const market=span('2026-10-12','2026-10-28','2027-01-04','2027-01-13')
 const grassReady=index('2027-04-20')
 const shows=new Map([
   [index('2026-08-21'),['concert',720,1020,1140,1260,1380]],
   [index('2026-08-31'),['movie',840,1020,1200,1320,1410]]
 ])
 const clamp=x=>Math.max(0,Math.min(1,x))
 function smooth(t){t=clamp(t);return t*t*(3-2*t)}
 function facility(d,[start,open,close,end]){
   if(d<start||d>=end)return {phase:'off',built:0}
   if(d<open)return {phase:'setup',built:(d-start)/(open-start)}
   if(d<close)return {phase:'open',built:1}
   return {phase:'remove',built:(end-d)/(end-close)}
 }
 function session(i,m){
   const slot=shows.get(i)
   if(!slot||m<slot[1]||m>=slot[5])return null
   const [kind,start,doors,show,finish,end]=slot
   const phase=m<doors?'setup':m<show?'admit':m<finish?'live':m<finish+30?'exit':'remove'
   const built=Math.min(1,(m-start)/(doors-start),(end-m)/(end-finish-30))
   const audience=smooth((m-doors)/(show-doors))*smooth((finish+30-m)/30)
   return {kind,phase,built,audience,doors,show,finish}
 }
 function at(i,m){
   if(!Number.isInteger(i)||i<0||i>=days||!Number.isFinite(m)||m<0||m>=1440)
     throw RangeError('Invalid local calendar position')
   const d=i+m/1440
   const ice=facility(d,rink),shops=facility(d,market)
   const active=ice.phase!=='off',recover=d>=rink[3]&&d<grassReady
   const event=active||recover?null:session(i,m)
   const fall=smooth((d-104)/50),drop=smooth((d-133)/55),bud=smooth((d-295)/60)
   const leaves=1-drop+bud
   const lawn=active?'deck':recover?'restore':event?'reserved':'free'
   return {ice,shops,event,lawn,leaves,gold:fall*(1-smooth((d-200)/40)),buds:bud*(1-bud)*4,
     litter:drop*(1-smooth((d-164)/36)),grass:recover?(d-rink[3])/(grassReady-rink[3]):1,
     stalls:Math.floor(36*shops.built),skating:ice.phase==='open'&&m<1320,
     trading:shops.phase==='open'&&m<1200,office:i<92, picnic:lawn==='free'&&(i<115||i>=grassReady)}
 }
 // These are bookmarks in the same model, not alternative scene definitions.
 const examples=[
   ['setupDay','2026-08-21',870],['concert','2026-08-21',1160],
   ['admit','2026-08-31',1100],['movie','2026-08-31',1220],['exit','2026-08-31',1334],
   ['autumn','2026-10-22',847],['build','2026-10-22',847],['open','2026-11-09',847],
   ['market','2026-12-12',965],['rink','2027-01-19',845],['glide','2027-01-19',845],
   ['restoreLawn','2027-03-30',880],['spring','2027-05-03',866]
 ]
 return {at,index,date,days,examples}
})()
if(typeof module!=='undefined')module.exports=parkYear
