extends RefCounted
# Completed offline rounds only. Rewards never change the match ratings.
const LEVEL=[0,500,1400,2750,4700,7500,11000]
const NAME=["Recruit","Regular","Scout","Specialist","Veteran","Sentinel","Marshal"]
const CHOICE={"outfit":["Ivory Oxford","Blue Oxford","Olive canvas","Night watch","Sienna"],"band":["Brown leather","Brushed steel","Bronze","Signal red","Gold"]}
const UNLOCK={"outfit":[0,0,1,3,5],"band":[0,0,2,4,6]}
const REWARD=["Standard issue","Olive canvas","Bronze","Night watch","Signal red","Sienna","Gold"]

static func rank_of(points):
	var rank=0
	while rank+1<LEVEL.size() and points>=LEVEL[rank+1]: rank+=1
	return rank

static func available(data,key):
	var rank=rank_of(data.xp)
	var count=0
	for req in UNLOCK[key]:
		if rank>=req: count+=1
	return count

static func credit(data,p,win):
	var rank=rank_of(data.xp)
	var earned=150+p.kills*100+p.assists*50+int(win)*200
	data.xp+=earned
	data.played+=1
	data.wins+=int(win)
	data.elims+=p.kills
	data.support+=p.assists
	data.record=maxi(data.record,p.best)
	return {"points":earned,"before":rank,"after":rank_of(data.xp)}
