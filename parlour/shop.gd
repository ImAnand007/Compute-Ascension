extends RefCounted

const NAMES = ["Gaming PC","Console","Arcade","Racing","VR arena","Pool","Air hockey","Dance","Pinball"]
const COST = [180,165,120,270,360,145,195,240,160]
const FARE = [30,27,22,43,53,26,34,38,28]
const LENGTH = [15,14,10,17,18,14,12,13,11]
const GAMES = ["Target Blitz","Sky Sprint","Star Patrol","Rush Lane","Echo Grid","Pocket Trio","Ice Duel","Beat Steps","Orbit Pop"]
const FOOD = ["Coffee","Soda","Pizza"]
const WHOLE = [12,8,20]
const RETAIL = [9,7,14]
const EVENTS = ["Grand opening","Retro rush","Track night","Pool league","VR launch","Dance party","City Cup"]
const TREND = [0,2,3,5,4,7,0]
const PERSON = ["Riya","Kai","Zee","Mo","Bea"]
const WAGES = [32,42,55]
const STAFF = ["Cleaner","Technician","Floor host"]
const PRICES = [180,140,220]
const PARTIES = [[0,1,2],[3,4,5],[0,0,7]]
const PARTY_NAMES = ["Birthday bash","Sim club","Campus league"]
const RISK = [30,50,80]
const REWARD = [100,175,270]
const START = [0,1,2,3,5,-1,-1,-1,-2,-2]
const HOURS = 84.0
const LEAGUES = [
	{"name":"City Cup","types":7,"pros":2,"fans":60,"served":16,"lost":3,"prize":400},
	{"name":"Regional Cup","types":8,"pros":5,"fans":75,"served":20,"lost":2,"prize":850},
	{"name":"Grand Finals","types":9,"pros":7,"fans":90,"served":23,"lost":1,"prize":1500}
]
var s = {
	"day":1,"cash":240,"fans":0,"phase":"prep","time":0.0,"next":0.0,
	"stock":[3,4,2],"team":[false,false,false],"perks":[false,false,false],
	"price":1,"places":[],"queue":[],"pick":0,"serial":0,"walked":0,
	"served":0,"tickets":0,"sales":0,"tips":0,"bonus":0,"bills":0,"orders":0,
	"expenses":0,"opening":240,"ads":false,"promo":false,"cup":false,
	"won":false,"tier":0,"total":0,"streak":0,"best":[0,0,0,0,0,0,0,0,0],
	"regulars":[0,0,0,0,0],"seed":1,"target":5,"earned":false,"cup_win":false,
	"booking":-1,"party_count":0,"party_status":"none","party_success":0
}
var events = []

func _init():
	s.seed = randi_range(1,1000000)
	for kind in START:
		s.places.append(machine(kind))

func machine(kind):
	return {"kind":kind,"level":1,"uses":0,"left":0.0,"span":0.0,"status":"","guest":-1,"pay":0,"service":0.0,"food":-1}

func roll(n):
	s.seed = int(s.seed * 48271) % 2147483647
	return int(s.seed) % n

func event():
	return int(s.day-1)%7

func trend():
	return TREND[event()]

func kinds():
	var found=[]
	for p in s.places:
		if p.kind>=0 and not p.kind in found:
			found.append(p.kind)
	return found

func pros():
	var n=0
	for p in s.places:
		if p.kind>=0 and p.level>1:
			n+=1
	return n

func league():
	return LEAGUES[s.tier]

func qualified():
	var cup=league()
	return kinds().size()>=cup.types and s.fans>=cup.fans and pros()>=cup.pros

func target():
	return league().served if event()==6 and qualified() else mini(15,5+int(s.day-1)*2)+s.tier*2

func fees():
	var total=40+mini(60,int(s.day-1)*6)
	for p in s.places:
		if p.kind>=0:
			total+=3+p.level*2
	if s.places[8].kind!=-2:
		total+=15
	for j in 3:
		if s.team[j]:
			total+=WAGES[j]
	return total

func spend(n):
	if n>s.cash:
		return false
	s.cash-=n
	s.expenses+=n
	return true

func fee(p):
	return roundi((FARE[p.kind]+(p.level-1)*12)*[0.8,1.0,1.35][int(s.price)])

func buy(slot,kind):
	if s.places[slot].kind!=-1 or kind<0 or kind>=9 or not spend(COST[kind]):
		return false
	s.places[slot]=machine(kind)
	return true

func upgrade_cost(p):
	return int(COST[p.kind]*0.6)+50*(p.level-1)

func upgrade(slot):
	var p=s.places[slot]
	if p.kind<0 or p.level>=3 or p.left>0 or not spend(upgrade_cost(p)):
		return false
	p.level+=1
	p.uses=0
	p.status=""
	return true

func sell_value(p):
	return int(COST[p.kind]*0.55)+30*(p.level-1)

func sell(slot):
	var p=s.places[slot]
	if p.kind<0 or p.left>0 or s.places.filter(func(a):return a.kind>=0).size()==1 or (s.day==1 and s.serial==1 and not s.queue.is_empty() and p.kind==s.queue[0].kind):
		return false
	var amount=sell_value(p)
	s.cash+=amount
	s.expenses-=amount
	s.places[slot]=machine(-1)
	return true

func expand():
	if s.places[8].kind!=-2 or not spend(320):
		return false
	for j in [8,9]:
		s.places[j]=machine(-1)
	return true

func restock(i):
	if s.stock[i]>16 or not spend(WHOLE[i]):
		return false
	s.stock[i]+=4
	return true

func invest(i):
	if s.perks[i] or not spend(PRICES[i]):
		return false
	s.perks[i]=true
	return true

func service(i):
	var p=s.places[i]
	if p.status=="" or p.left>0:
		return false
	p.status=""
	p.service=0.0
	return true

func open():
	if s.phase!="prep":
		return
	s.phase="open"
	s.cup=event()==6 and qualified()
	s.target=target()
	spawn()
	s.next=interval()

func interval():
	return maxf(2.6,7.0-minf(s.day-1,6)*0.64-(0.65 if s.ads else 0.0)-s.fans*0.004)+roll(9)*0.12

func book(i):
	if s.phase!="prep" or s.booking!=-1 or s.day<2 or not spend(RISK[i]):
		return false
	s.booking=i
	s.party_status="booked"
	return true

func arrive_party():
	s.party_status="here"
	for j in 3:
		if s.queue.size()>=4:
			miss(0)
		s.queue.append({"id":s.serial,"who":j,"kind":PARTIES[s.booking][j],
			"food":j,"left":12.0,"limit":12.0,"vip":true,"party":true})
		s.serial+=1
	s.pick=s.serial-3
	s.next=maxf(s.next,s.time+6.)
	events.append([-1,"Party here! Seat all three VIPs in 12s"])

func spawn():
	var choices=kinds()
	var kind=choices[roll(choices.size())]
	if s.serial==0:
		kind=0 if choices.has(0) else choices[0]
	elif s.day==1 and s.serial<5:
		kind=choices[int(s.serial)%choices.size()]
	elif roll(100)<30 and (choices.has(trend()) or s.day>=3):
		kind=trend()
	var patience=maxf(9.,19.-s.day*1.5)+[4.,0.,-3.][int(s.price)]
	if s.team[2]:
		patience+=6
	if s.perks[1]:
		patience+=3
	var person=roll(5)
	if s.serial==0:
		person=0
	var order=roll(3) if roll(10)<7 else -1
	if s.serial==0:
		order=1
	var guest={"id":s.serial,"who":person,"kind":kind,"limit":patience,"left":patience,
		"food":order,"vip":s.day>=3 and roll(6)==0}
	if s.queue.size()>=4:
		miss(0)
	s.queue.append(guest)
	if s.queue.size()==1:
		s.pick=guest.id
	s.serial+=1
	events.append([-1,"arrival"])

func guest():
	for g in s.queue:
		if g.id==s.pick:
			return g
	if not s.queue.is_empty():
		return s.queue[0]
	return null

func miss(i):
	if s.queue[i].get("party",false) and s.party_status=="here":
		s.party_status="lost"
		events.append([-1,"Booking missed! Deposit lost"])
	s.queue.remove_at(i)
	s.walked+=1
	s.streak=0
	s.fans=maxi(0,s.fans-3)
	if s.party_status!="lost" or not s.queue.any(func(q):return q.get("party",false)):
		events.append([-1,"Guest left   -3 fans"])

func seat(i,alternate=false,serve_order=true):
	var g=guest()
	var p=s.places[i]
	if g==null or p.kind<0 or p.left>0 or p.status!="":
		return false
	var exact=p.kind==g.kind
	if not exact and (not alternate or g.vip):
		return false
	p.span=maxf(7.,LENGTH[p.kind]-(p.level-1)*1.5-(2 if s.perks[0] and p.kind in [0,1,3,4] else 0))
	p.left=p.span
	p.guest=g.who
	p.visitor=g.id
	p.pay=fee(p)*(2 if g.vip else 1) if exact else int(mini(FARE[g.kind],fee(p))*0.5)
	p.food=-1
	p.food_request=g.food
	p.requested_kind=g.kind
	p.result={}
	if serve_order:
		serve_food(i)
	if exact:
		s.streak+=1
		s.regulars[g.who]+=1
		s.fans=mini(100,s.fans+2+(1 if s.price==0 else 0)+(1 if p.food>=0 else 0))
		if s.streak>=3:
			s.tips+=5
			s.cash+=5
		if int(s.regulars[g.who])%5==0:
			s.tips+=20
			s.cash+=20
			events.append([i,"Regular! +$20"])
	else:
		s.streak=0
	if g.get("party",false):
		s.party_count+=1
		if s.party_count==3:
			s.party_status="won"
			s.party_success+=1
			var reward=REWARD[s.booking]
			s.cash+=reward
			s.bonus+=reward
			events.append([-1,"Party seated!  +$"+str(reward)])
	s.queue.erase(g)
	if s.party_status=="here":
		for q in s.queue:
			if q.get("party",false):
				s.pick=q.id
				break
	return true

func serve_food(i):
	var p=s.places[i]
	var food=p.get("food_request",-1)
	if p.left<=0 or p.food>=0 or food<0 or s.stock[food]<=0:
		return false
	s.stock[food]-=1
	p.food=food
	return true

func snack_price(food):
	return RETAIL[food]+(4 if s.perks[2] else 0)

func finish(i):
	var p=s.places[i]
	s.tickets+=p.pay
	var snack=0
	if p.food>=0:
		snack=snack_price(p.food)
		s.orders+=1
		s.sales+=snack
	s.cash+=p.pay+snack
	s.served+=1
	s.total+=1
	events.append([i,"+$"+str(p.pay+snack)])
	p.guest=-1
	p.left=0.
	p.uses+=1
	p.service=0.
	if int(p.uses)%6==0:
		p.status="Repair"
	elif int(p.uses)%2==0:
		p.status="Clean"

func tick(dt):
	if s.phase!="open":
		return
	# Wait for the player's first successful seat before starting the clock.
	if s.day==1 and s.serial==1 and not s.queue.is_empty():
		return
	s.time+=dt
	for i in s.places.size():
		var p=s.places[i]
		if p.left>0:
			p.left-=dt
			if p.left<=0:
				finish(i)
		elif p.status!="" and s.team[0 if p.status=="Clean" else 1]:
			p.service+=dt
			if p.service>=1.6:
				service(i)
	for j in range(s.queue.size()-1,-1,-1):
		s.queue[j].left-=dt
		if s.queue[j].left<=0:
			miss(j)
	if s.time>=HOURS*.5 and s.party_status=="booked":
		arrive_party()
	if s.time>=s.next and s.time<HOURS:
		spawn()
		s.next=s.time+interval()
	if s.time>=HOURS and s.queue.is_empty() and s.places.all(func(p):return p.left<=0):
		close()

func close():
	s.phase="report"
	s.bills=fees()
	s.earned=s.served>=s.target and (not s.cup or s.walked<=league().lost)
	if s.earned:
		var award=league().prize if s.cup else 60
		s.bonus+=award
		s.cash+=award
	s.cash-=s.bills
	s.cup_win=s.cup and s.earned and s.cash>=0
	if s.cup_win and s.tier==LEAGUES.size()-1:
		s.won=true

func tomorrow():
	if s.phase!="report":
		return
	s.phase="prep"
	if s.cup_win:
		s.tier=mini(s.tier+1,LEAGUES.size()-1)
	s.day+=1
	s.opening=s.cash
	for key in ["tickets","served","walked","bonus","sales","tips","expenses","bills","orders","streak"]:
		s[key]=0
	s.time=0.
	s.ads=false
	s.promo=false
	s.cup=false
	s.cup_win=false
	s.booking=-1
	s.party_count=0
	s.party_status="none"
	s.earned=false
	s.target=target()

func record(k,score,goal):
	s.best[k]=maxi(s.best[k],score)
	if score>=goal and not s.promo and s.phase!="report":
		s.promo=true
		s.cash+=40
		s.bonus+=40
		s.fans=mini(100,s.fans+4)
		return true
	return false
