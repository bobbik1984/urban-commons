'use strict'
// Bryant Park, WGS84. True bearing is clockwise from north, the renderer
// expects counterclockwise from +X in the rotated EPSG:32618 street grid.
const parkSun=(()=>{
 const {sin,cos,tan,atan,atan2,asin,PI}=Math,rad=PI/180
 const latitude=40.753742*rad,longitude=-73.983559
 const convergence=atan(tan((longitude+75)*rad)*sin(latitude))/rad
 const north=90+28.45+convergence
 const local=new Intl.DateTimeFormat('en-US',{timeZone:'America/New_York',hour:'numeric',hourCycle:'h23'})
 function day(date,site=null){
   const lat=site?site.latitude*rad:latitude,lon=site?site.longitude:longitude
   const clock=site?new Intl.DateTimeFormat('en-US',{timeZone:site.zone,hour:'numeric',hourCycle:'h23'}):local
   const midnight=Date.parse(date+'T00:00:00Z')
   if(!Number.isFinite(midnight)||new Date(midnight).toISOString().slice(0,10)!==date)throw RangeError('Invalid date')
   // The entire observation window is after either DST transition.
   const offset=Number(clock.format(midnight+16*3600000))-16
   const weekday=new Date(midnight).getUTCDay()
   function position(minute){
     if(!Number.isFinite(minute))throw RangeError('Invalid time')
     // Low-precision solar ephemeris, days since J2000.0. Apparent solar
     // time follows right ascension rather than the civil clock.
     const utc=minute-offset*60
     const d=midnight/86400000-10957.5+utc/1440
     const mean=((280.460+.9856474*d)%360)*rad
     const anomaly=(357.528+.9856003*d)*rad
     const lambda=mean+rad*(1.915*sin(anomaly)+.020*sin(2*anomaly))
     const tilt=(23.439-.0000004*d)*rad
     const ra=atan2(cos(tilt)*sin(lambda),cos(lambda))
     const dec=asin(sin(tilt)*sin(lambda))
     const hour=(utc/4+lon-180)*rad+mean-ra
     const east=-cos(dec)*sin(hour)
     const n=cos(lat)*sin(dec)-sin(lat)*cos(dec)*cos(hour)
     const altitude=asin(sin(lat)*sin(dec)+cos(lat)*cos(dec)*cos(hour))/rad
     const azimuth=(atan2(east,n)/rad+360)%360
     const yaw=(site?site.north:north)-azimuth
     return {azimuth,altitude,yaw}
   }
   // Anchor the illustration's evening colour and lamp cues to geometric sunset.
   let low=720,high=1440
   for(let i=0;i<12;i++){
     const m=(low+high)/2
     if(position(m).altitude>0)low=m
     else high=m
   }
   const duskShift=Math.round((low+high)/2)-1226
   return {date,offset,workday:weekday>0&&weekday<6,position,duskShift}
 }
 // Tree crowns use the same lobes as the foliage sprites. Return the number
 // of lobes hit by the seat-to-sun ray, independent of camera and layer UI.
 function shade(crowns,light){
   const a=light.yaw*rad,e=light.altitude*rad
   const dx=cos(a)*cos(e),dy=sin(a)*cos(e),dz=sin(e)
   return (x,y,z=.45)=>{
     if(dz<=0)return 0
     let hits=0
     for(const [u,v,h,r] of crowns){
       const X=u-x,Y=v-y,Z=h-z,t=dx*X+dy*Y+dz*Z
       if(t>0&&X*X+Y*Y+Z*Z-t*t<r*r)hits++
     }
     return hits
   }
 }
 return {day,north,shade,summer:day('2026-06-22')}
})()
if(typeof module!=='undefined')module.exports=parkSun
