extends SceneTree
# Counterfactuals all start from the same June morning, without posting to a save.
func _initialize():
	var calendar = JSON.parse_string(FileAccess.get_file_as_string("res://runtime/city.json")).calendar
	var s = preload("res://city/season.gd").new(calendar)
	var results := []
	for chairs in [3,8,12]:
		for dining in range(3):
			for event in [0,1]:
				for weather in [0,1]:
					s.settings.merge({"chairs":chairs,"dining":dining,"event":event,"weather":weather},true)
					s.replan()
					var m: Dictionary=s.today.metrics
					results.append([chairs,dining,event,weather,m.free,m.lost,m.trips,m.income,m.cost,m.meet])
	assert(s.book.balance==500 and s.book.day==21)
	var out=FileAccess.open("res://.local/trials.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(results))
	print("Trials ",results.size())
	quit()
