extends SceneTree

const Comfort:=preload("res://city/comfort.gd")
const Season:=preload("res://city/season.gd")
const Places:=preload("res://city/places.gd")
const Intent:=preload("res://city/intent.gd")

func check_rules():
	# Synthetic third site with a different time window, no scene or assets.
	var samples:=[[35,0],[65,0],[65,0],[65,0],[65,0]]
	var thresholds:=Vector2(40,60)
	var window:=Vector4(360,375,390,420)
	assert(Comfort.pressure(samples,375,thresholds,window,false)==1)
	assert(Comfort.pressure(samples,405,thresholds,window,false)==0.5)
	assert(Comfort.pressure(samples,420,thresholds,window,false)==0)
	assert(Comfort.pressure(samples,375,thresholds,window,true)==0)
	assert(Comfort.pressure([],375,thresholds,window,false)==0)
	assert(Comfort.pressure(samples,375,Vector2(50,40),window,false)==0)
	assert(Comfort.pressure(samples,375,thresholds,Vector4.ZERO,false)==0)
	assert(Comfort.sun_direction([[-3,0]],360)==Vector3.ZERO)
	assert(not Comfort.solar_position([],420).is_finite())
	assert(not Comfort.solar_position([[30]],360).is_finite())
	var seam:=Comfort.solar_position([[25,179],[35,-179]],367.5)
	assert(is_equal_approx(seam.x,30.0) and is_equal_approx(absf(seam.y),PI))
	assert(Comfort.avoidance(0.8,1)>Comfort.avoidance(0.8,0.5))
	assert(Comfort.avoidance(0.8,0)==0)
	assert(Comfort.seat_score(1,0,1,1,1)>Comfort.seat_score(1,0,1,0,1))
	assert(Comfort.seat_score(1,0,0,0,1)==Comfort.seat_score(1,0,1,1,0))
	# Endpoints touch on a round table but not a straight bench.
	assert(Comfort.party_fit(4,2,9,15,15,true).slots==[3,0])
	assert(Comfort.party_fit(4,2,9,15,15,false).is_empty())
	assert(Comfort.party_fit(4,2,15,15,6,false).slots==[1,2])
	assert(Comfort.party_fit(4,2,15,1,15,true).is_empty())
	assert(Comfort.party_fit(4,2,0,15,15,true).is_empty())
	assert(Comfort.party_fit(4,5,15,15,15,true).is_empty())
	assert(Comfort.party_fit(4,0,15,15,15,true).is_empty())
	var person:={"cash":3,"by":750,"visits":[]}
	var offer:={"key":"seat","walk":4,"back":6,"stay":20,"price":3,"slots":1,"close":744}
	assert(Intent.feasible(person,offer,720))
	for invalid in [{"slots":0},{"price":4},{"back":7},{"close":743},{"stay":0}]:
		var changed:=offer.duplicate()
		changed.merge(invalid,true)
		assert(not Intent.feasible(person,changed,720))

func outdoor_weight(source,minute:int)->float:
	# Compare the same offer before other parties reserve any places.
	var d:=Season.Day.new()
	d.day=source.day
	d.date=source.date
	d.site=source.site
	d.policy=source.policy
	d.free=source.free
	d.moves=source.moves
	d.seat_points=source.seat_points
	var person:Dictionary=Intent.make(900,1,d.day,minute,"west","south",{})
	person.here="west"
	person.pos=d.site.nodes.west
	person.friends=[]
	for option in d.offers(person,minute):
		if option.key=="lawn":return option.interest
	return 0.0

func check_sites():
	var calendar:Array=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/city.json")).calendar
	var ny:=Places.new()
	var uk:=Places.new(true)
	var date:Dictionary=calendar[21]
	assert(ny.sunlight(date)==date.light and uk.sunlight(date)==date.uk)
	assert(uk.sunlight({"light":date.light}).is_empty())
	assert(uk.exposure({"light":date.light},720,false)==0)
	assert(ny.exposure(date,720,false)>0 and uk.exposure(date,720,false)>0)
	assert(ny.exposure(date,720,true)==0 and uk.exposure(date,720,true)==0)
	assert(ny.usage.movable and not uk.usage.movable)
	var sim=Season.new(calendar,true)
	var d=sim.today
	assert(not d.guests.has("grove") and not d.guests.has("edge") and d.rugs.is_empty())
	assert(d.free==8 and d.guests.has("rent") and d.guests.has("chairs"))
	for moves in d.moves:assert(moves.is_empty())
	var uk_weight:=outdoor_weight(d,732)
	assert(uk_weight>0 and uk_weight<outdoor_weight(d,920))
	var masks:=[]
	for minute in [720,750,780,810,840]:
		var mask:int=d.site.seat_mask(date,d.seat_points,false,minute)
		assert(mask==Places.GreenPark.bench_mask(d.seat_points,Comfort.sun_direction(date.uk,minute),date.leaves))
		masks.append(mask)
	# No bench is assumed to be shaded just because it belongs to a park.
	var tree:Dictionary=Places.GreenPark.layout()[0]
	var c:Vector3=tree.crowns[0]
	var points:=[Vector2(c.x,-c.z),Vector2(500,500)]
	assert(Places.GreenPark.bench_mask(points,Vector3.UP,1)==1)
	assert(Places.GreenPark.bench_mask(points,Vector3.UP,0)==0)
	var visits=d.reservations.chairs.duplicate(true)
	sim.replan()
	assert(visits==sim.today.reservations.chairs)
	print("Green Park noon masks ",masks," daily bench visits ",visits.size()," paid visits ",d.reservations.rent.size())
	sim.reset(false)
	assert(d.guests.has("grove") and not d.guests.has("rent"))
	var ny_weight:=outdoor_weight(d,732)
	assert(ny_weight>0 and ny_weight<uk_weight)
	assert(ny_weight<outdoor_weight(d,920))
	print("Exposed stop weights at 12:12 ",ny_weight," / ",uk_weight)
	print("Bryant Park noon ",d.activity_counts(720)," afternoon ",d.activity_counts(842))
	sim.reset(true)
	assert(visits==sim.today.reservations.chairs and not d.guests.has("grove"))

func _initialize():
	check_rules()
	check_sites()
	print("COMFORT PASS")
	quit()
