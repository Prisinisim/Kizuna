# writes proj/blades.gd: names and verses are kept in a table here so the count can be checked
import json,os
T='''kohaku hinoko|Ember Tail|Two small fires, sharing one hearth.
kohaku kappachi|Amber Creek|The fox looks in. The river looks back.
kohaku tsuchimaru|Burrow Fang|Dig deep enough and the earth is warm.
kohaku takosuzume|Foxtail Kite|Something amber is chasing the wind.
kohaku chochinbo|Lamplighter|One flame to see by, one to come home to.
kohaku kurohebi|Dusk Truce|They circled each other all night, and then lay down.
kohaku ishikoma|Gate Fox|Two guardians, and only one of them sits still.
kohaku toribi|First Feather|It can't fly yet. Neither can the fox. They run.
kohaku namazubo|Lazy River|Nap on the bank, nap in the bank.
kohaku kamaita|Quick Paw|You'll feel the breeze. Then you'll see the tail.
kohaku tsukiusa|Harvest Night|A fox and a rabbit, and nobody running.
hinoko takosuzume|Sky Ember|Festival night. A spark rides the string.
hinoko chochinbo|Hundred Candles|Tell one story for every flame.
hinoko kurohebi|Cinder Coil|Smoke can hold its breath for a very long time.
hinoko ishikoma|Temple Brazier|The stone dog keeps its paws warm.
hinoko toribi|Twin Hearth|Each one thinks the other is the brighter.
hinoko namazubo|Low Boil|The pond is warm tonight. The catfish won't say why.
hinoko kamaita|Fire Whirl|Feed it air and stand well back.
hinoko tsukiusa|Moon Lantern|The rabbit asked for a night light.
kappachi tsuchimaru|River Mud|The best castles are made of it.
kappachi takosuzume|Rain Bringer|The kite goes up dry and comes down singing.
kappachi chochinbo|Floating Light|Set it on the water and let it find them.
kappachi kurohebi|Black Eddy|Where the river turns, something turns with it.
kappachi ishikoma|Mossy Step|A thousand years of wet paws made this hollow.
kappachi toribi|Dew Wing|At dawn the grass puts itself out.
kappachi namazubo|Twin Currents|One swims fast. One is the reason.
kappachi kamaita|Waterfall Edge|It has been cutting stone since before swords.
tsuchimaru chochinbo|Cave Lamp|The dark was only shy.
tsuchimaru kurohebi|Old Root|It was under the mountain before the mountain.
tsuchimaru ishikoma|Twin Boulders|They have been having the same talk for a hundred years.
tsuchimaru toribi|Warm Stone|An egg needs two things. Here they are.
tsuchimaru namazubo|Quake Whisker|When both of them roll over, close the cupboards.
tsuchimaru kamaita|Sandstorm|The mountain leaves, one grain at a time.
tsuchimaru tsukiusa|Rice Cake Hammer|The rabbit pounds. The tanuki eats.
takosuzume chochinbo|Night Festival|Paper loves paper.
takosuzume kurohebi|Storm Ribbon|Long, dark, and never in one place.
takosuzume ishikoma|Held String|Somebody has to hold the other end.
takosuzume toribi|Fledgling|Jump. Something will catch you.
takosuzume namazubo|Skipping Stone|Air, water, air, water, air.
takosuzume kamaita|Twin Gale|One draws the line. The other cuts along it.
chochinbo kurohebi|Eyes in the Dark|Count the lights. Two of them are not lamps.
chochinbo ishikoma|Shrine Path|Follow the light. Nod to the dog.
chochinbo toribi|Paper Phoenix|Burn it, and it only folds itself again.
chochinbo namazubo|Night Fishing|Nothing was caught. It was a lovely night.
chochinbo kamaita|Blown Flame|It goes out for a blink. That is all it needs.
chochinbo tsukiusa|New Moon Watch|On the darkest night, they take turns.
kurohebi ishikoma|Gatebreaker|The dog let the serpent in. Nobody knows why.
kurohebi toribi|Ash Shedding|Two ways to start over: burn, or wriggle out.
kurohebi namazubo|Deep Whisper|The bottom of the lake has opinions.
kurohebi kamaita|Nine Bites|You will count eight.
ishikoma toribi|Sunlit Guardian|The chick sleeps on its head. It has not moved since spring.
ishikoma namazubo|Keystone|One holds the land still. One makes it interesting.
ishikoma kamaita|Whetstone|Every sharp thing has a patient friend.
ishikoma tsukiusa|Moon Gate|It opens for anyone who knocks politely.
toribi namazubo|Sunken Sun|It sets in the lake each night, and tickles.
toribi kamaita|Red Swallow|There and back before the petal lands.
toribi tsukiusa|Eclipse|For a minute, they share the sky.
namazubo kamaita|Ripple Cut|The pond closes again as if nothing happened.
namazubo tsukiusa|Tide Dream|The moon pulls. The catfish snores. The sea decides.
kamaita tsukiusa|Silver Sickle|The moon is thin tonight, and very sharp.'''.split('\n')
O='kohaku hinoko kappachi tsuchimaru takosuzume chochinbo kurohebi ishikoma toribi namazubo kamaita tsukiusa'.split()
L=['hinoko+kappachi','tsuchimaru+takosuzume','kappachi+tsukiusa','hinoko+tsuchimaru','takosuzume+tsukiusa','kurohebi+tsukiusa']
ids=set(); rows=[]; names=set()
for t in T:
    p,n,v=t.split('|'); a,b=p.split()
    assert O.index(a)<O.index(b),p
    k=a+'+'+b; assert k not in ids and k not in L; ids.add(k); assert n not in names; names.add(n)
    rows.append('\t%s: [%s, %s],'%(json.dumps(k),json.dumps(n),json.dumps(v)))
want={a+'+'+b for i,a in enumerate(O) for b in O[i+1:]}-set(L)
assert ids==want,(want-ids,ids-want)
print(len(ids),'ordinary')
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'blades_src.gd')).read().replace('@@PAIRS@@','\n'.join(rows))
open(os.path.expanduser('~/w/k2/proj/blades.gd'),'w').write(src)
