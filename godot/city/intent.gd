extends RefCounted
# Stable interests, time windows and needs are independent of the destination.
const ROLES = ["office","local","tourist","student","senior","family","vendor","keeper","artist"]
const TASTES = [
	{"chairs":6,"sport":3,"cafe":4,"library":2,"food":3},
	{"fountain":2,"lawn":4,"sport":6,"chairs":2},
	{"library":6,"fountain":6,"carousel":3,"food":3,"lawn":4},
	{"library":9,"chairs":5,"lawn":4,"sport":2},
	{"chairs":9,"fountain":4,"cafe":3,"music":5},
	{"carousel":9,"lawn":6,"fountain":4,"food":3},
	{"food":10},{"chairs":5,"fountain":4,"lawn":6},{"music":10}]
const SPEED = [78,75,59,72,46,51,58,65,61]
const VISIT = [65,80,102,120,75,80,180,120,98]
const DWELL = {"chairs":18,"sport":7,"library":20,"cafe":17,"food":6,"lawn":20,
	"fountain":6,"carousel":12,"music":9,"skate":22,"market":13,"film":30,"yoga":30,"stage":35,"rent":28}

static func make(id: int,role: int,day: int,at: int,start: String,home: String,memory: Dictionary):
	var rng := RandomNumberGenerator.new()
	rng.seed = 23419+id*48271+day*7919
	return {"id":id,"role":role,"rng":rng,"at":at,"home":home,"source":start,
		"speed":SPEED[role]*rng.randf_range(0.92,1.07),"by":at+VISIT[role]+rng.randi_range(-8,10),
		"energy":rng.randf_range(0.4,1.0),"cash":rng.randi_range(1,22),"social":(id*13%23)/22.0,
		"memory":memory.duplicate(true),"heard":{},"visits":[],"traces":[],"time":at,"done":false}

# Hard constraints apply before comfort, novelty or social appeal.
static func feasible(a:Dictionary,offer:Dictionary,minute:int)->bool:
	var leave:int=minute+offer.walk+offer.stay
	return (offer.key not in a.visits and offer.price<=a.cash and offer.slots>0
		and offer.stay>0 and leave<=offer.close and leave+offer.back<=a.by)

static func choose(a: Dictionary,offers: Array,minute: int) -> Dictionary:
	var rng: RandomNumberGenerator = a.rng
	var total := 0.0
	var roll := []
	for o in offers:
		var k: String = o.key
		if not feasible(a,o,minute):
			continue
		var score: float = TASTES[a.role].get(k,0.0)
		if k in ["film","stage","yoga","skate","market","rent","music"] and a.role<6:
			score += 3+a.social*3
		if score<=0:
			continue
		if k in ["chairs","rent","cafe"]:
			score *= 2.0-a.energy
		score *= o.interest*(1+0.26*a.memory.get(k,0))/(1+o.walk*0.15+o.queue*0.4)
		if o.friend:
			score *= 1.0+a.social*2
		total += maxf(0,score)
		roll.append([total,o])
	var weight := 0.04 if a.visits.is_empty() else pow(a.visits.size()+1,2)*0.85
	var pick := rng.randf()*(total+weight)
	for r in roll:
		if pick<r[0]:
			return r[1]
	return {}

static func remember(a: Dictionary,key: String,good: bool):
	a.memory[key] = clampi(a.memory.get(key,0)+(1 if good else -1),-3,5)
