extends SceneTree
const Season:=preload("res://city/season.gd")
const Catalog:=preload("res://city/site_catalog.gd")

# No named city, lawn, seasonal calendar, station or office.
const SQUARE:={
	"id":"test_square","points":{"a":[-12,0],"chairs":[0,0],"b":[12,0]},
	"paths":["a chairs b"],"closures":["b chairs"],"flows":[["a","b"],["b","a"]],
	"uses":{"chairs":{"capacity":2,"from":600,"until":900,"anchors":[Vector2(-1,0),Vector2(1,0)]}}
}

func _initialize():
	var calendar:Array=JSON.parse_string(FileAccess.get_file_as_string("res://runtime/city.json")).calendar
	assert(Catalog.valid(Catalog.BRYANT) and Catalog.valid(Catalog.GREEN))
	var sim:=Season.new(calendar,true)
	assert(sim.switch_date(194))
	assert(calendar[194].ice=="open" and sim.today.date.ice=="off" and sim.today.stalls==0)
	var options:=sim.settings.duplicate()
	options.merge({"event":1,"dining":2,"london":false,"staff":0},true)
	var d:=Season.Day.new()
	assert(d.generate(calendar,sim.book,options,SQUARE))
	assert(d.people.size()>0 and d.metrics.completion==d.people.size())
	assert(d.free==2 and d.paid_seats(720)==0 and d.metrics.income==0 and d.metrics.cost==2)
	assert(d.activity=="" and d.stalls==0 and d.date.ice=="off" and d.capacity("lawn",720)==0)
	assert(d.capacity("chairs",599)==0 and d.capacity("chairs",600)==2 and d.capacity("chairs",900)==0)
	for person in d.people:
		assert(person.role in [1,2,3,4,5] and person.home in ["a","b"])
	assert(d.reservations.has("chairs"))
	for claim in d.reservations.chairs:
		assert(claim.start>=600 and claim.end<=900 and claim.point==SQUARE.uses.chairs.anchors[claim.slot])
	print("Square trips ",d.people.size()," seated ",d.reservations.chairs.size())
	var before:=d.metrics.duplicate()
	assert(not d.generate(calendar,sim.book,options,{}))
	for bad in [{"paths":["a missing"]},{"closures":["a b"]},{"flows":[[]]},{"commute":["a","b"]},
			{"uses":{"chairs":{"capacity":2,"anchors":[]}}},{"events":["","film"]}]:
		var invalid:=SQUARE.duplicate(true)
		invalid.merge(bad,true)
		assert(not d.generate(calendar,sim.book,options,invalid) and d.metrics==before)
	options.blocked=true
	assert(d.generate(calendar,sim.book,options,SQUARE) and d.people.is_empty())
	options.blocked=false
	var kiosk:=SQUARE.duplicate(true)
	kiosk.points.cafe=[0,2]
	kiosk.paths.append("chairs cafe")
	kiosk.uses.cafe={"capacity":4,"price":2,"income":2}
	assert(d.generate(calendar,sim.book,options,kiosk))
	assert(d.metrics.paid>0 and d.metrics.income==2*d.metrics.paid)
	kiosk.points.food=[0,-3]
	kiosk.paths.append("chairs food")
	kiosk.uses.food={"capacity":2,"from":620,"until":810,"price":3,"income":1}
	assert(d.generate(calendar,sim.book,options,kiosk))
	var vendors:=0
	for person in d.people:
		if person.role!=6:continue
		vendors+=1
		assert(person.traces[1].end==810 and person.time<=830)
	assert(vendors==2)
	var saved:=sim.snapshot()
	sim.reset(false)
	assert(not sim.restore(saved))
	sim.reset(true)
	assert(sim.restore(saved))
	print("SITES PASS")
	quit()
