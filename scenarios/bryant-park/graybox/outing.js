'use strict'
// Outside the Godot north walk, time is measured in local minutes on a small
// network. Durations, interests, closing times and queue estimates are assumed.
const outing=(()=>{
  function randomStream(seed){
    let state=seed>>>0
    return ()=>((state=(Math.imul(1664525,state)+1013904223)>>>0)/4294967296)
  }
  function choose(options,random){
    let r=random()*options.reduce((sum,o)=>sum+o.weight,0)
    for(const option of options)if((r-=option.weight)<0)return option
    return options.at(-1)
  }
  const employee=Object.freeze({id:3,reader:.69,cinema:.82,social:.6,office:'office',home:'subway'})
  function simulate(trace,day,{show=null,library=true,full=false,returnBy=800,homeBy=1350,person=employee}={}){
    if(!Array.isArray(trace)||trace.at(-1)?.[1]!=='done'||trace.some(e=>!Number.isFinite(e[0]))||
       !Number.isInteger(day)||day<1||!Number.isFinite(returnBy)||!Number.isFinite(homeBy)||
       (show && !(show.kind==='movie'&&show.doors<=show.show&&show.show<show.finish&&show.finish<=1440)))
      throw new RangeError('Invalid walk or session')
    const seed=Math.imul(day,333667)^Math.imul(person.id,129973)
    let random=randomStream(seed)
    const shiftEnd=1050+Math.floor(58*randomStream(seed^31579)())
    const events=[],decisions=[]
    let now=Math.ceil(trace.at(-1)[0])
    const emit=(key,minutes=0)=>events.push([now+=minutes,key])
    function decide(options){
      const selected=choose(options,random)
      decisions.push({at:now,options,selected:selected.id})
      return selected.id
    }
    // The time consumed by an actual lunch affects whether a detour is possible.
    const played=trace.some(e=>e[1]==='play')
    const free=returnBy-now-13
    const lunch=[{id:person.office,weight:1}]
    if(library&&free>=8&&trace.some(e=>e[1]==='drop'))
      lunch.push({id:'library',weight:person.reader*free/9})
    if(decide(lunch)==='library'){
      emit('library',7)
      emit('leaveLibrary',8+Math.floor(random()*(free-7)))
      emit(person.office,6)
    }else emit(person.office,5)

    // A library closure must not re-roll the shift, hunger or personal interests.
    random=randomStream(seed^98291)
    now=Math.max(now,shiftEnd)
    emit('offWork')
    emit('crossing',5)
    const seen=new Set()
    const knows=random()<person.cinema
    const hunger=.4+random()*.55
    const detour=()=>show && !full && now>=show.doors && now<show.show && show.finish+9<=homeBy
    // Decide anew at each stop. No activity may recursively trigger itself.
    while(true){
      const choices=[{id:person.home,weight:.95+(played ? .42 : 0)}]
      const wait=show?show.show-now:0
      if(detour()&&knows)choices.push({id:'stay',weight:person.cinema*4.5/(1+wait/95)})
      if(!seen.has('dinner')&&now+28<=homeBy)
        choices.push({id:'dinner',weight:hunger*1.7})
      if(!seen.has('friend')&&now+22<=homeBy&&random()<person.social)
        choices.push({id:'friend',weight:1.2})
      const pick=decide(choices)
      if(pick===person.home)break
      if(pick==='stay'){
        emit('lawn')
        if(wait>=24&&!seen.has('dinner')&&random()<hunger)emit('picnic',12)
        now=show.show
        emit('movie')
        now=show.finish
        emit('exit')
        break
      }
      seen.add(pick)
      emit(pick)
      now+=pick==='dinner'?14+Math.floor(random()*8):6+Math.floor(random()*9)
    }
    emit(person.home,9)
    return {events,decisions}
  }
  return {simulate,employee}
})()
if(typeof module!=='undefined')module.exports=outing
