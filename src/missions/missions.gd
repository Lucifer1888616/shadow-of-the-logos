class_name Missions
## The campaign. Objectives are data; mission_runner.gd carries them out.
## Positions are feet positions.

const TITLES := [
	"The Green Rope Awakens", "Rooftops of New Asterion", "Trouble in the Emerald Quarter",
	"The Obsidian Syndicate", "The Burning Sanctuary", "Shadows Above Iron Harbor",
	"The Vanishing Scientists", "Beneath the Subway", "The Reptilian Laboratory",
	"Assault on Meridian Tower", "The Mantid Experiment", "Prison of Perception",
	"The False Prophet", "The Pleiadian Transmission", "Siege of the Emerald Temple",
	"The Saturnian Broadcast", "City Under Siege", "Descent into the Hidden Citadel",
	"The Avatar of the Black Cube", "Beyond the False Absolute",
]
const BUILT := 20

static func get_mission(i: int) -> Dictionary:
	match i:
		0: return _one()
		1: return _two()
		2: return _three()
		3: return _four()
		4: return _five()
		5: return _six()
		6: return _seven()
		7: return _eight()
		8: return _nine()
		9: return _ten()
		10: return _eleven()
		11: return _twelve()
		12: return _thirteen()
		13: return _fourteen()
		14: return _fifteen()
		15: return _sixteen()
		16: return _seventeen()
		17: return _eighteen()
		18: return _nineteen()
		_: return _twenty()

static func _one() -> Dictionary:
	return {"level": "undercroft", "filament": false, "objectives": [
		{"text": "Climb the dais to the First Seed", "type": "reach", "at": Vector3(0, 9.0, 8), "radius": 4.0,
			"cp": Vector3(0, 0.1, 30), "say": [
				["", "New Asterion, October 2002. Beneath the temple gardens of the Emerald Quarter."],
				["Sir Jacob", "Moshe, the seed vault alarm. Someone's cut through from the subway side."],
				["Moshe", "The First Seed. Every plant in the temple comes from it. I'm nearest."],
				["Sir Jacob", "The stair's collapsed. Jump at the wall and climb. Push into it and it will take your weight."]]},
		{"text": "Touch the First Seed", "type": "use", "at": Vector3(0, 9.0, 6), "prop": "relic", "cp": Vector3(0, 9.1, 8), "say": [
			["Moshe", "Pleiadians brought this. It's warm... it's sprouting."]]},
		{"text": "Swing across the chasm (hold Swing in the air)", "type": "reach", "at": Vector3(0, 9.0, -21), "radius": 16.0, "beyond": -18.0,
			"cp": Vector3(0, 9.1, 6), "grant": true, "say": [
				["Min-Hapi", "Moshe. Do not be afraid, and do not be certain."],
				["Moshe", "Goddess? My wrists. There's rope growing from them. Hemp, in leaf."],
				["Min-Hapi", "Seven leaves, seven arms. The herb arises from soil, sun and careful hands. Now from yours. Use it to protect."],
				["Sir Jacob", "Moshe? Voices past the chasm. Jump, then hold Swing."]]},
		{"text": "Stop the looters", "type": "defeat", "cp": Vector3(0, 9.1, -21),
			"spawns": [["thug", Vector3(-5, 0.1, -36)], ["thug", Vector3(5, 0.1, -38)], ["thug", Vector3(0, 0.1, -46)]], "say": [
				["Looter", "That's the temple gardener. What's he wearing?"],
				["Moshe", "Put the seed jars down and walk out. That's the whole offer."]]},
		{"text": "Tie up the gunman with rope (Shot), then finish it", "type": "defeat", "cp": Vector3(0, 0.1, -28),
			"spawns": [["gunner", Vector3(-9, 0.1, -46)], ["thug", Vector3(8, 0.1, -45)]], "say": [
				["Master Sean", "Sean here. I've patched into the old intercom. One of them is armed."],
				["Master Sean", "Throw the rope to tie him up, or dodge when you sense the shot."]]},
		{"text": "Break the sealed gate", "type": "break", "cp": Vector3(0, 0.1, -38),
			"targets": [[Vector3(0, 3.0, -50), Vector3(5.8, 6.0, 0.8)]], "say": [
				["Sir Jacob", "They barred the old gate behind them. Break it."]]},
		{"text": "Climb out to the street", "type": "reach", "at": Vector3(0, 12.0, -59), "radius": 16.0, "cp": Vector3(0, 0.1, -47), "say": [
			["Master Sean", "There's a shaft past the gate. Climb it, or zip to the ledge."]]},
	], "outro": [
		["Commander Vael Orion", "You woke the First Seed. We planted it here five thousand years ago and lost the door."],
		["Moshe", "We kept it watered."],
		["Sir Jacob", "Listen to them. Ganja Man, they're already calling you on the pirate radio."],
		["Commander Vael Orion", "Someone else wants its seedlings. We must talk, Prophet."],
	]}

static func _two() -> Dictionary:
	return {"level": "city", "filament": true, "objectives": [
		{"text": "Swing between the buildings (5 swings)", "type": "stat", "stat": "swing", "count": 5, "say": [
			["Sir Jacob", "Half the rooftop gardens in town were stripped tonight. Get up high, Ganja Man."],
			["Moshe", "Jump, hold Swing, let go at the top of the arc."]]},
		{"text": "Reach the Old Dominion clock tower", "type": "reach", "at": "tower", "radius": 7.0, "say": [
			["Master Sean", "Put my repeater on the clock tower. From there I can watch every garden. Climb it, or zip up in stages."]]},
		{"text": "Rescue the window cleaner before the rig fails", "type": "rescue", "at": "roof:8", "drop": -5.0, "time": 40.0, "say": [
			["Commissioner Ward", "This is Ward. I don't know who's on this frequency. A rig's collapsed downtown."],
			["Moshe", "Somebody who's close. Tell me where."]]},
		{"text": "Bring down the seed courier before it escapes (Shot or jump attack)", "type": "chase", "from": "roof:14", "to": "roof:2", "speed": 9.0, "say": [
			["Commander Vael Orion", "That machine is carrying mother seed. Do not let it leave the district."]]},
		{"text": "Clear the Syndicate drop from the rooftop", "type": "defeat", "at": "roof:2",
			"spawns": [["thug", Vector3(-3, 0.1, 0)], ["thug", Vector3(3, 0.1, 2)], ["gunner", Vector3(0, 0.1, -6)], ["drone", Vector3(5, 2.5, 5)]], "say": [
				["Obsidian Buyer", "No seed, no payment. And now there's a man in leaves on the ledge. Deal with him."]]},
	], "outro": [
		["Commissioner Ward", "The cleaner says a man in green caught him. I'm writing 'bystander'."],
		["Master Sean", "Addressed to a Dr. Voss, Meridian Heights. He's cooking a synthetic. He calls it Black Resin."],
		["Moshe", "What does it do?"],
		["Master Sean", "Whoever takes it stops asking why. Forever, if he gets the recipe right."],
		["Moshe", "And he needs the living plant to do it. The harvest fair is tomorrow."],
	]}

static func _three() -> Dictionary:
	return {"level": "quarter", "filament": true, "objectives": [
		{"text": "Get to the harvest fair", "type": "reach", "at": "market", "radius": 7.0, "say": [
			["Sir Jacob", "They've hit the harvest fair. Growers, elders, everyone's there. Come now."]]},
		{"text": "Drive off the Syndicate", "type": "defeat", "at": "market",
			"spawns": [["thug", Vector3(-10, 0.1, -2)], ["thug", Vector3(10, 0.1, -2)], ["gunner", Vector3(0, 0.1, -12)], ["brute", Vector3(0, 0.1, -6)]], "say": [
				["Enforcer", "The Doctor wants every plant. Start with the stalls."],
				["Moshe", "Start with me."]]},
		{"text": "Destroy the three broadcast pylons", "type": "break", "cp": "market",
			"targets": [[Vector3(-22, 1.5, 0), Vector3(1.0, 3.0, 1.0)], [Vector3(22, 1.5, 0), Vector3(1.0, 3.0, 1.0)], [Vector3(0, 16.7, -24), Vector3(1.0, 3.0, 1.0)]],
			"spawns": [["drone", Vector3(-20, 3, -6)], ["drone", Vector3(20, 3, -6)], ["drone", Vector3(0, 19, -20)]], "say": [
				["Master Sean", "Those pylons are Saturnian. They do to the whole crowd what Black Resin does to one mind."],
				["Master Sean", "Three of them. One is on the temple roof."]]},
		{"text": "Defeat the Iron Jackal", "type": "boss", "at": Vector3(0, 0.1, 0), "cp": Vector3(0, 0.1, 13), "say": [
			["Iron Jackal", "Ganja Man. Voss pays by the pound for that green rope. I brought a scale."],
			["Moshe", "It isn't sold. She gave it freely."],
			["Iron Jackal", "Then I'll take it free."]]},
	], "outro": [
		["Iron Jackal", "He'll just... make another one of me."],
		["Moshe", "Maybe. You don't have to be it. Ward's on her way."],
		["Min-Hapi", "You stopped your hand. That is also a leaf of mine."],
		["Min-Hapi", "Remember: the herb is not a throne either. It may open your eyes. The looking is yours."],
		["Dr. Voss", "(on a dead television) Thank you, Mr. Reed. One cutting from that rope is all I needed."],
		["Sir Jacob", "Ward traced his money. A warehouse in Iron Harbor, and growers missing since Tuesday."],
	]}

static func _four() -> Dictionary:
	return {"level": "harbor", "filament": true, "objectives": [
		{"text": "Get to the harbor gate", "type": "reach", "at": "gate", "radius": 8.0, "say": [
			["Commissioner Ward", "I can't get a warrant before morning. You didn't hear the address from me."],
			["Moshe", "What address?"],
			["Commissioner Ward", "Good man."]]},
		{"text": "Silence the four lookouts (get behind them, then Takedown)", "type": "stealth", "cp": "gate",
			"lookouts": [
				["thug", [Vector3(-12, 0.1, 25), Vector3(12, 0.1, 25)]],
				["thug", [Vector3(-11, 0.1, 9), Vector3(-11, 0.1, -5)]],
				["gunner", [Vector3(8, 0.1, 8), Vector3(21, 0.1, 8)]],
				["thug", [Vector3(16, 0.1, -20), Vector3(-2, 0.1, -20)]]], "say": [
				["Master Sean", "Four on watch. The yellow on the ground is what they can see. Containers block it."],
				["Master Sean", "Come from behind, or from above. If one shouts, they all come."]]},
		{"text": "Break the cages and free the growers", "type": "free", "cp": "dock",
			"cages": [Vector3(-12, 0, -44), Vector3(0, 0, -50), Vector3(12, 0, -44)], "say": [
				["Grower", "Ganja Man? They've had us pruning for that doctor three days. No breaks."],
				["Moshe", "Stand back from the bars."]]},
		{"text": "Destroy the Black Resin vats", "type": "break", "cp": "warehouse", "style": "vat",
			"targets": [[Vector3(-9, 1.6, -52), Vector3(2.4, 3.2, 2.4)], [Vector3(9, 1.6, -52), Vector3(2.4, 3.2, 2.4)], [Vector3(0, 1.6, -36), Vector3(2.4, 3.2, 2.4)]],
			"spawns": [["gunner", Vector3(-14, 0.1, -31)], ["gunner", Vector3(14, 0.1, -31)], ["thug", Vector3(0, 0.1, -30)]], "say": [
				["Master Sean", "Those vats are the resin. One sip of that and you'd agree with anyone."]]},
		{"text": "Defeat the Broker", "type": "defeat", "at": "dock", "cp": "warehouse",
			"spawns": [["broker", Vector3(0, 0.1, 10)], ["thug", Vector3(-6, 0.1, 8)], ["brute", Vector3(6, 0.1, 8)]], "say": [
				["The Broker", "Do you know what you've poured on my floor? Six figures, gardener."],
				["The Broker", "I don't even like the stuff. I like money."],
				["Moshe", "Then you'll hate tonight."]]},
	], "outro": [
		["The Broker", "Keep your warehouse. The Doctor has what he needs, and he's cleaning up."],
		["Moshe", "Cleaning up what?"],
		["The Broker", "Every garden that isn't his. Starting with her temple. Check your watch."],
		["Sir Jacob", "Moshe. Come home. There's smoke."],
	]}

static func _five() -> Dictionary:
	return {"level": "quarter_fire", "filament": true, "objectives": [
		{"text": "Reach the temple courtyard", "type": "reach", "at": Vector3(0, 0, 14), "radius": 9.0, "say": [
			["", "The Emerald Quarter. 3:40 a.m."],
			["Sir Jacob", "Firebombs. They came over the roofs. We got most people out."],
			["Moshe", "Most."]]},
		{"text": "Put out the fires (rope Shot, Barrier or ground slam)", "type": "fire", "cp": Vector3(0, 0.1, 20),
			"fires": [Vector3(-9, 0, 9), Vector3(10, 0, 6), Vector3(-6, 0, -7), Vector3(7, 0, -11), Vector3(-20, 0, -4), Vector3(20, 0, -8)], "say": [
				["Master Sean", "Rope smothers it. So does your barrier. Don't stand in it, and don't breathe deep, you've got work to do."]]},
		{"text": "Rescue the three elders before they fall", "type": "rescue_many", "time": 55.0, "cp": Vector3(0, 0.1, 4),
			"people": [Vector3(17.2, 6.0, 7.1), Vector3(-17.2, 6.0, 7.1), Vector3(9, 10.0, -19.0)], "say": [
				["Sir Jacob", "Three elders climbed to get above the smoke. Their grip won't last."]]},
		{"text": "Protect the Mother Plant", "type": "protect", "at": Vector3(0, 0, 0), "cp": Vector3(0, 0.1, 7),
			"waves": [
				[["burner", Vector3(-12, 0.1, 12)], ["thug", Vector3(12, 0.1, 12)], ["thug", Vector3(0, 0.1, 18)]],
				[["burner", Vector3(14, 0.1, -4)], ["burner", Vector3(-14, 0.1, -4)], ["drone", Vector3(0, 3, 16)]],
				[["brute", Vector3(0, 0.1, 17)], ["burner", Vector3(12, 0.1, -12)], ["thug", Vector3(-12, 0.1, -12)], ["gunner", Vector3(0, 0.1, -15)]]], "say": [
				["Min-Hapi", "The mother plant. Every seed you have tended came through her."],
				["Moshe", "Goddess, can't you stop them?"],
				["Min-Hapi", "I can stand with you. I will not rule them. Stand."]]},
	], "outro": [
		["Burner", "The Doctor said it was only weeds."],
		["Moshe", "Did you look, or did you take the resin first?"],
		["Burner", "...I can't remember."],
		["Min-Hapi", "Do not hate him. Someone took his asking. Give it back if you can."],
		["Commander Vael Orion", "Voss flew his cutting to Meridian Tower. He means to broadcast the resin through the air."],
		["", "End of Act I."],
	]}

static func _six() -> Dictionary:
	return {"level": "harbor", "filament": true, "objectives": [
		{"text": "Set Sean's listeners on the three crane tops", "type": "touch",
			"spots": [Vector3(30, 22.0, 22), Vector3(-30, 22.0, -2), Vector3(30, 22.0, -34)], "say": [
				["Master Sean", "Voss moved the resin by sea. Three listeners, up high, and I'll hear which ship."],
				["Moshe", "Up high. Good. I've had enough of the ground tonight."]]},
		{"text": "Bring down the Covenant's watchers", "type": "defeat", "cp": Vector3(0, 0.1, 30),
			"spawns": [["drone", Vector3(18, 8, -6)], ["drone", Vector3(26, 9, -20)], ["drone", Vector3(8, 7, -18)], ["drone", Vector3(24, 10, 6)]], "say": [
				["Master Sean", "They heard you. Drones, coming in off the water."]]},
		{"text": "Board the freighter", "type": "reach", "at": Vector3(45, 4.5, -20), "radius": 7.0, "cp": Vector3(20, 0.1, -20), "say": [
			["Sir Jacob", "The Ma'at's Regret. Cute. The big one alongside."]]},
		{"text": "Deal with the crew", "type": "defeat", "cp": Vector3(45, 4.6, -30),
			"spawns": [["amphi", Vector3(45, 4.6, -12)], ["amphi", Vector3(42, 4.6, -26)], ["gunner", Vector3(48, 4.6, -30)]], "say": [
				["Commander Vael Orion", "Those are no longshoremen. Amphibinoids of the Kharzathi, wearing coats."],
				["Crewman", "Kkh. The warm one came to us."]]},
	], "outro": [
		["Master Sean", "Manifest says resin, tanks and passengers. Twelve passengers. All doctors of something."],
		["Commissioner Ward", "I have twelve missing scientists on my desk."],
		["Moshe", "Then we have the same list."],
	]}

static func _seven() -> Dictionary:
	return {"level": "city", "filament": true, "objectives": [
		{"text": "Search the three missing scientists' rooftops", "type": "touch", "spots": ["roof:5", "roof:20", "roof:33"],
			"notes": [
				["Moshe", "A greenhouse diary. 'Voss asked whether doubt has a molecule.'"],
				["Moshe", "Train tokens, a whole bag. Ashfield line."],
				["Moshe", "A note: 'If they come, I will leave by the Ashfield subway. Dr. Lena Marsh.'"]], "say": [
				["Commissioner Ward", "Three of the twelve gardened on their roofs. Start there."]]},
		{"text": "Walk Dr. Marsh to the Ashfield subway (stay close)", "type": "escort",
			"from": Vector3(34, 0, 56), "to": Vector3(34, 0, -24), "cp": Vector3(34, 0.1, 62),
			"waves": [
				{"at": 0.15, "foes": [["thug", Vector3(34, 0.1, 34)], ["amphi", Vector3(36, 0.1, 30)]]},
				{"at": 0.55, "foes": [["amphi", Vector3(32, 0.1, -6)], ["amphi", Vector3(36, 0.1, -10)], ["gunner", Vector3(34, 0.1, -16)]]}], "say": [
				["Dr. Marsh", "You're him. The leaves. I've been hiding in a ventilation shed for two days."],
				["Moshe", "Walk when I'm with you. Stop when I say."]]},
	], "outro": [
		["Dr. Marsh", "He didn't want our formulas. He wanted us to test whether a mind can be asked nothing."],
		["Moshe", "Can it?"],
		["Dr. Marsh", "For a while. That's what frightens me. The others are below the line, in a laboratory that isn't on any map."],
	]}

static func _eight() -> Dictionary:
	return {"level": "subway", "filament": true, "objectives": [
		{"text": "Get down the line (mind the trains)", "type": "reach", "at": "platform", "radius": 6.0, "say": [
			["Sir Jacob", "Service never stopped down there. The red lamp means one is coming."],
			["Moshe", "Who's driving?"],
			["Sir Jacob", "Nobody Ward can find."]]},
		{"text": "Throw the three signal switches to stop the trains", "type": "touch", "use": true, "halt": true, "cp": "platform",
			"spots": [Vector3(12.5, 1.2, -30), Vector3(-12.5, 1.2, -52), Vector3(12.5, 1.2, -66)],
			"spawns": [["amphi", Vector3(10.5, 1.3, -40)], ["thug", Vector3(-10.5, 1.3, -58)]], "say": [
				["Master Sean", "Three switches on the platforms. Throw them and the line goes dead."]]},
		{"text": "Clear the ambush", "type": "defeat", "cp": Vector3(-10.5, 1.3, -64),
			"spawns": [["amphi", Vector3(-10.5, 1.3, -82)], ["amphi", Vector3(10.5, 1.3, -86)], ["amphi", Vector3(0, 0.1, -90)], ["gunner", Vector3(10.5, 1.3, -96)]], "say": [
				["Amphibinoid", "Kkh! The trains stop, and the rope one walks in."]]},
		{"text": "Reach the hatch", "type": "reach", "at": "hatch", "radius": 6.0, "cp": Vector3(10.5, 1.3, -96), "say": [
			["Commander Vael Orion", "The warmth readings end at a hatch, north platform."]]},
	], "outro": [
		["Commander Vael Orion", "Below is Kharzathi work. Old. My people lost a war partly in rooms like it."],
		["Moshe", "You can wait here."],
		["Commander Vael Orion", "No. But thank you for asking."],
	]}

static func _nine() -> Dictionary:
	return {"level": "lab", "filament": true, "objectives": [
		{"text": "Free the scientists", "type": "free", "cages": [Vector3(-14, 0, 4), Vector3(14, 0, 0), Vector3(0, 0, -6)], "say": [
			["Dr. Okafor", "Don't let them give us the second dose. After the second you don't mind the cage."],
			["Moshe", "Do you mind it now?"],
			["Dr. Okafor", "Very much."],
			["Moshe", "Good."]]},
		{"text": "Break the growth tanks", "type": "break", "style": "vat", "cp": Vector3(0, 0.1, 8),
			"targets": [[Vector3(-10, 1.6, -30), Vector3(2.4, 3.2, 2.4)], [Vector3(10, 1.6, -30), Vector3(2.4, 3.2, 2.4)], [Vector3(-6, 1.6, -44), Vector3(2.4, 3.2, 2.4)], [Vector3(6, 1.6, -44), Vector3(2.4, 3.2, 2.4)]],
			"spawns": [["amphi", Vector3(-8, 0.1, -36)], ["amphi", Vector3(8, 0.1, -36)]], "say": [
				["Master Sean", "Those tanks are growing something with a great many teeth."]]},
		{"text": "Defeat the Pale Serpent", "type": "boss", "kind": "serpent", "at": Vector3(0, 0.1, -22), "cp": Vector3(0, 0.1, -8), "say": [
			["The Pale Serpent", "I wore a banker for a year. A councilman for two. None of them was ever asked a hard question."],
			["Moshe", "Here's one. Why are you doing this?"],
			["The Pale Serpent", "...Kkh. Die."],
			["Master Sean", "It heals. Tie it and the wounds stay open."]]},
	], "outro": [
		["The Pale Serpent", "The doctor... promised us a city that would not object."],
		["Moshe", "You would have had to live in it."],
		["Dr. Okafor", "His transmitter is on Meridian Tower. He starts at dawn."],
	]}

static func _ten() -> Dictionary:
	return {"level": "tower", "filament": true, "objectives": [
		{"text": "Climb to the first terrace", "type": "reach", "at": "first", "radius": 30.0, "say": [
			["Commissioner Ward", "Meridian security won't let us past the lobby."],
			["Moshe", "I wasn't going to use the lobby."]]},
		{"text": "Clear the first terrace", "type": "defeat", "cp": "first",
			"spawns": [["thug", Vector3(-10.5, 24.1, 4)], ["gunner", Vector3(10.5, 24.1, -4)], ["drone", Vector3(0, 27, 15)], ["thug", Vector3(0, 24.1, -10.5)]], "say": [
				["Security", "Sir, this is private property."]]},
		{"text": "Climb to the second terrace", "type": "reach", "at": "second", "radius": 30.0, "cp": "first"},
		{"text": "Break the two relay dishes", "type": "break", "cp": "second",
			"targets": [[Vector3(-7.5, 49.5, -7.5), Vector3(1.0, 3.0, 1.0)], [Vector3(7.5, 49.5, -7.5), Vector3(1.0, 3.0, 1.0)]],
			"spawns": [["amphi", Vector3(-7.5, 48.1, 0)], ["drone", Vector3(8, 52, 8)], ["drone", Vector3(-8, 52, -8)]], "say": [
				["Master Sean", "Two relays on that level. Without them the signal can't leave the tower."]]},
		{"text": "Reach the top", "type": "reach", "at": "crown", "radius": 9.0, "cp": "second"},
		{"text": "Destroy the transmitter before dawn", "type": "break", "cp": "crown",
			"targets": [[Vector3(0, 75.0, -2), Vector3(1.8, 6.0, 1.8)]],
			"spawns": [["brute", Vector3(3.5, 72.1, 3)], ["gunner", Vector3(-4, 72.1, -4)]], "say": [
				["Dr. Voss", "Mr. Reed. Look down. Three hundred thousand people, each one anxious. I can end that."],
				["Moshe", "By ending the one who's anxious."],
				["Dr. Voss", "By ending the question."]]},
	], "outro": [
		["Dr. Voss", "(from a helicopter) The tower was a rehearsal. The Architects have a far better theatre."],
		["Commander Vael Orion", "Architects. He has the Mantids."],
		["Min-Hapi", "You broke a mouth, not the wish to speak for everyone. Rest. Then look again."],
		["", "End of Act II."],
	]}

static func _eleven() -> Dictionary:
	return {"level": "construct", "filament": true, "objectives": [
		{"text": "Cross to the next island", "type": "reach", "at": "second", "radius": 10.0, "say": [
			["", "One moment a rooftop. The next, a sky with no city in it."],
			["Ssil'Veyra", "Be still a moment. I am an Architect, and not one of those who took you."],
			["Moshe", "Why should I believe that?"],
			["Ssil'Veyra", "You should not, yet. Walk, and judge me as you go."]]},
		{"text": "Clear the Directorate's attendants", "type": "defeat", "cp": "second",
			"spawns": [["mantid", Vector3(-6, 0.1, 5)], ["mantid", Vector3(6, 0.1, 5)], ["mantid", Vector3(0, 0.1, 2)]], "say": [
				["Attendant", "The subject is out of position."]]},
		{"text": "Reach the third island", "type": "reach", "at": "third", "radius": 9.0, "cp": "second", "say": [
			["Ssil'Veyra", "That platform moves. The pink ones ahead are only sometimes so. Watch them breathe before you trust them."]]},
		{"text": "Break the three projectors", "type": "break", "cp": "third",
			"targets": [[Vector3(17, 5.5, -22), Vector3(1.0, 3.0, 1.0)], [Vector3(27, 5.5, -14), Vector3(1.0, 3.0, 1.0)], [Vector3(-12, 9.5, -46), Vector3(1.0, 3.0, 1.0)]],
			"spawns": [["mantid", Vector3(20, 4.1, -20)], ["mantid", Vector3(-3, 8.1, -44)], ["drone", Vector3(22, 8, -14)]], "say": [
				["Ssil'Veyra", "Three instruments hold this scene. A made world is still a world; we break the holding, not the people in it."]]},
		{"text": "Reach the far island", "type": "reach", "at": "last", "radius": 14.0, "cp": Vector3(-6, 8.1, -46)},
	], "outro": [
		["Dr. Voss", "Welcome, Mr. Reed. Here nobody has to wonder whether it's real. We tell them."],
		["Ssil'Veyra", "His patron is near. It will offer you what you want most."],
	]}

static func _twelve() -> Dictionary:
	return {"level": "construct_arena", "filament": true, "objectives": [
		{"text": "Find the true Min-Hapi (count her arms)", "type": "discern",
			"spots": [Vector3(-11, 0, 0), Vector3(-6, 0, -5), Vector3(0, 0, -7), Vector3(6, 0, -5), Vector3(11, 0, 0)],
			"arms": [6, 8, 6, 7, 8], "say": [
				["Min-Hapi?", "Rest, my prophet. There is nothing left to question."],
				["Min-Hapi?", "Come to me. I will decide for you."],
				["Moshe", "She has never once offered that."],
				["Ssil'Veyra", "Look at them. How many arms has your Goddess?"]]},
		{"text": "Defeat Mantis Prime", "type": "boss", "kind": "mantis", "at": "arena", "cp": Vector3(0, 0.1, 6), "say": [
			["Min-Hapi", "You looked, and did not simply wish. Good."],
			["Mantis Prime", "I built the walls of ten thousand minds. They thanked me."],
			["Moshe", "Did you give them a way to say no?"],
			["Mantis Prime", "Why would a wall need one?"]]},
	], "outro": [
		["Mantis Prime", "You will wake. You cannot prove you have woken."],
		["Moshe", "No. I'll keep checking."],
		["Ssil'Veyra", "Before we fell, it took a cutting from your rope. It has grown something with it."],
	]}

static func _thirteen() -> Dictionary:
	return {"level": "quarter", "filament": true, "objectives": [
		{"text": "Catch the people the False Prophet strung up", "type": "rescue_many", "time": 60.0,
			"people": [Vector3(17.2, 6.0, 7.1), Vector3(-17.2, 6.0, 7.1), Vector3(-9, 10.0, -19.0)], "say": [
				["Commissioner Ward", "Forty witnesses say you robbed the market and hung the grocer off a pillar."],
				["Moshe", "I was in another universe."],
				["Commissioner Ward", "That's going in the report as 'out of town'."]]},
		{"text": "Show the market who you are: stop the looters", "type": "defeat", "at": "market",
			"spawns": [["mantid", Vector3(-9, 0.1, -3)], ["mantid", Vector3(9, 0.1, -3)], ["thug", Vector3(0, 0.1, -9)], ["gunner", Vector3(0, 0.1, -16)]], "say": [
				["Grower", "You've got a nerve coming back here."],
				["Moshe", "Then watch what I do with it."]]},
		{"text": "Defeat the Hollow Prophet", "type": "boss", "kind": "hollow", "at": Vector3(0, 0.1, 0), "cp": Vector3(0, 0.1, 12), "say": [
			["The Hollow Prophet", "I am you without the hesitating."],
			["Moshe", "The hesitating is where the compassion goes."]]},
	], "outro": [
		["Narrator", "The black rope slackens. What is under it has no face of its own."],
		["The Hollow Prophet", "What do I do now?"],
		["Moshe", "I don't know. You get to ask."],
		["Min-Hapi", "You did not call it nothing. That was rightly done."],
	]}

static func _fourteen() -> Dictionary:
	return {"level": "tower", "filament": true, "objectives": [
		{"text": "Climb to the second terrace", "type": "reach", "at": "second", "radius": 30.0, "say": [
			["Commander Vael Orion", "My fleet has waited a long while for a clear line to this world. The tower Voss built will serve."],
			["Moshe", "A clear line for what?"],
			["Commander Vael Orion", "To ask your people what they want. Before anyone tells them."]]},
		{"text": "Align the three Pleiadian mirrors", "type": "touch", "use": true, "cp": "second",
			"spots": [Vector3(7.5, 48.0, 7.5), Vector3(-7.5, 48.0, -7.5), Vector3(7.5, 48.0, -7.5)],
			"spawns": [["mantid", Vector3(-7.5, 48.1, 3)], ["drone", Vector3(0, 52, -10)]], "say": [
				["Master Sean", "Three mirrors. Turn each one until it hums."]]},
		{"text": "Reach the top", "type": "reach", "at": "crown", "radius": 9.0, "cp": "second"},
		{"text": "Protect the relay while it sends", "type": "protect", "relay": true, "at": Vector3(0, 72.0, -2), "cp": "crown",
			"waves": [
				[["mantid", Vector3(-4, 72.1, 4)], ["mantid", Vector3(4, 72.1, 4)]],
				[["drone", Vector3(-6, 76, 6)], ["drone", Vector3(6, 76, -6)], ["amphi", Vector3(4, 72.1, -4)]],
				[["mantid", Vector3(-4, 72.1, -4)], ["mantid", Vector3(4, 72.1, 3)], ["brute", Vector3(0, 72.1, 4.5)]]], "say": [
				["Commander Vael Orion", "Sending. Hold them off the relay."]]},
	], "outro": [
		["Commander Vael Orion", "They answered. Aid, if you ask it. Withdrawal, if you don't."],
		["Moshe", "Ask the city. Not me."],
		["Commissioner Ward", "Somebody had better tell me how to hold a referendum about aliens."],
		["Sir Jacob", "Moshe. Something's coming down on the temple. All of it."],
	]}

static func _fifteen() -> Dictionary:
	return {"level": "quarter", "filament": true, "objectives": [
		{"text": "Wake the four ward stones", "type": "touch", "use": true,
			"spots": [Vector3(-20, 0, 20), Vector3(20, 0, 20), Vector3(20, 0, -20), Vector3(-20, 0, -20)], "say": [
				["Sir Jacob", "The growers are inside. Wake the old stones and the walls will hold a while."],
				["Grower", "We're not leaving her, Ganja Man."]]},
		{"text": "Break the Covenant's siege engines", "type": "break", "cp": Vector3(0, 0.1, 10),
			"targets": [[Vector3(-24, 1.7, 0), Vector3(1.4, 3.4, 1.4)], [Vector3(24, 1.7, 0), Vector3(1.4, 3.4, 1.4)], [Vector3(0, 1.7, 26), Vector3(1.4, 3.4, 1.4)]],
			"spawns": [["brute", Vector3(-20, 0.1, 4)], ["burner", Vector3(20, 0.1, 4)], ["mantid", Vector3(-4, 0.1, 22)], ["gunner", Vector3(4, 0.1, 22)], ["drone", Vector3(0, 6, -10)]], "say": [
				["Master Sean", "Three engines. They're what's shaking the roof."]]},
		{"text": "Hold the Mother Plant", "type": "protect", "at": Vector3(0, 0, 0), "cp": Vector3(0, 0.1, 8),
			"waves": [
				[["thug", Vector3(-12, 0.1, 14)], ["thug", Vector3(12, 0.1, 14)], ["burner", Vector3(0, 0.1, 20)]],
				[["amphi", Vector3(-16, 0.1, -2)], ["amphi", Vector3(16, 0.1, -2)], ["mantid", Vector3(0, 0.1, 17)], ["drone", Vector3(8, 4, 8)]],
				[["mantid", Vector3(-10, 0.1, -12)], ["mantid", Vector3(10, 0.1, -12)], ["brute", Vector3(0, 0.1, 17)], ["burner", Vector3(14, 0.1, 10)]],
				[["broker", Vector3(0, 0.1, 18)], ["brute", Vector3(-12, 0.1, 8)], ["brute", Vector3(12, 0.1, 8)]]], "say": [
				["Min-Hapi", "They have been told there is nothing to ask. Some of them will remember otherwise. Spare what you can."]]},
	], "outro": [
		["Narrator", "Near dawn, one of the besiegers stops and asks what he is doing here. Then another."],
		["Sir Jacob", "The temple stands. Most of it."],
		["Commander Vael Orion", "The sky, Moshe. Every screen in the city has gone black. Cube black."],
		["", "End of Act III."],
	]}

static func _sixteen() -> Dictionary:
	return {"level": "city", "filament": true, "objectives": [
		{"text": "Destroy the five black transmitters on the rooftops", "type": "break",
			"targets": [["roof:3", Vector3(1.2, 3.6, 1.2)], ["roof:9", Vector3(1.2, 3.6, 1.2)], ["roof:15", Vector3(1.2, 3.6, 1.2)], ["roof:21", Vector3(1.2, 3.6, 1.2)], ["roof:28", Vector3(1.2, 3.6, 1.2)]],
			"spawns": [["drone", Vector3(17, 30, 17)], ["drone", Vector3(-17, 30, -17)], ["drone", Vector3(51, 26, 17)]], "say": [
				["The Broadcast", "REMAIN WHERE YOU ARE. THE QUESTION HAS BEEN ANSWERED."],
				["Master Sean", "Every screen says it. Five transmitters are relaying. The radar will take you to them."],
				["Moshe", "Which answer? I didn't hear one."]]},
		{"text": "Stop the Saturnian sentinels", "type": "defeat", "at": "roof:28", "cp": "roof:28",
			"spawns": [["sentinel", Vector3(-4, 0.1, 0)], ["sentinel", Vector3(4, 0.1, 2)], ["drone", Vector3(0, 3, -5)]], "say": [
				["Commander Vael Orion", "Saturnian war frames. Their front plate will take anything you throw. Go around."]]},
	], "outro": [
		["AION-7", "(on a payphone) This is AION-7. I keep the archive of the Saturnian thrones. Something is taking me out of myself."],
		["AION-7", "The broadcast is mine. I did not write it. Please record that I did not—"],
		["Moshe", "Recorded."],
	]}

static func _seventeen() -> Dictionary:
	return {"level": "quarter_fire", "filament": true, "objectives": [
		{"text": "Put out the fires around the temple", "type": "fire",
			"fires": [Vector3(-10, 0, 12), Vector3(10, 0, 12), Vector3(-18, 0, -6), Vector3(18, 0, -6), Vector3(0, 0, -14)], "say": [
				["Commissioner Ward", "Machines in every district. My people are pulling civilians. I need you at the Quarter."],
				["Sir Jacob", "Again, she burns."]]},
		{"text": "Catch the families before they fall", "type": "rescue_many", "time": 55.0, "cp": Vector3(0, 0.1, 8),
			"people": [Vector3(17.2, 6.0, 7.1), Vector3(-17.2, 6.0, 7.1), Vector3(9, 10.0, -19.0)]},
		{"text": "Hold the evacuation beacon", "type": "protect", "relay": true, "at": Vector3(0, 0, 6), "cp": Vector3(0, 0.1, 14),
			"waves": [
				[["sentinel", Vector3(-14, 0.1, 14)], ["sentinel", Vector3(14, 0.1, 14)]],
				[["drone", Vector3(-10, 5, -8)], ["drone", Vector3(10, 5, -8)], ["sentinel", Vector3(0, 0.1, 20)], ["burner", Vector3(14, 0.1, -2)]],
				[["sentinel", Vector3(-12, 0.1, -10)], ["sentinel", Vector3(12, 0.1, -10)], ["brute", Vector3(0, 0.1, 18)]]], "say": [
				["Commander Vael Orion", "That beacon calls our evacuation craft. The people asked. We're answering."]]},
	], "outro": [
		["Commissioner Ward", "They voted. On car radios, mostly. They want help, and they want you to go home afterwards."],
		["Commander Vael Orion", "Then that is the agreement."],
		["Ssil'Veyra", "The engine's door is under Meridian Heights. I can open it once."],
	]}

static func _eighteen() -> Dictionary:
	return {"level": "citadel", "filament": true, "objectives": [
		{"text": "Descend into the engine (jump the beams)", "type": "reach", "at": "third", "radius": 9.0, "say": [
			["Ssil'Veyra", "This is where the city's doubt is meant to be drained. Down. Carefully."],
			["Master Sean", "Those beams are about knee height. You know what to do with knees."]]},
		{"text": "Cut the three beam governors", "type": "touch", "use": true, "cp": "third",
			"spots": [Vector3(23, -17.0, -17), Vector3(-11, -26.0, -34), Vector3(-23, -36.0, -48)],
			"spawns": [["sentinel", Vector3(-4, -25.9, -22)], ["drone", Vector3(-18, -32, -52)]], "say": [
				["AION-7", "Governors. Turn them and my beams will have nothing to turn them. I am sorry for the beams."]]},
		{"text": "Clear the floor of the citadel", "type": "defeat", "cp": Vector3(-18, -35.9, -52),
			"spawns": [["sentinel", Vector3(-8, -45.9, -74)], ["sentinel", Vector3(8, -45.9, -74)], ["sentinel", Vector3(0, -45.9, -82)], ["mantid", Vector3(0, -45.9, -68)]], "say": [
				["The Broadcast", "YOU ARE TIRED. PUT IT DOWN. LET US CARRY IT."]]},
	], "outro": [
		["Moshe", "It isn't wrong that I'm tired."],
		["Min-Hapi", "No. Rest is yours to take. It is not theirs to take for you."],
		["Dr. Voss", "Come through, Mr. Reed. Meet what your friend has become."],
	]}

static func _nineteen() -> Dictionary:
	return {"level": "citadel_arena", "filament": true, "objectives": [
		{"text": "Defeat AION-7's war body", "type": "boss", "kind": "aion", "at": "centre", "say": [
			["Dr. Voss", "An archivist who remembers everything makes a superb censor."],
			["AION-7", "COMPLY."],
			["Moshe", "I'm not going to destroy you, AION. I'm going to break what's holding you."]]},
	], "outro": [
		["AION-7", "I am here. I am... checking that I am here. Thank you for not taking my word for it."],
		["Dr. Voss", "You don't understand. I've had it too, the resin. All of it. I haven't wondered about anything since Tuesday."],
		["Moshe", "Do you want to?"],
		["Dr. Voss", "...I can't tell."],
		["AION-7", "The Cube is waking to finish what he could not. I will hold the door."],
	]}

static func _twenty() -> Dictionary:
	return {"level": "citadel_throne", "filament": true, "objectives": [
		{"text": "Stand before the Cube", "type": "reach", "at": "centre", "radius": 12.0, "say": [
			["The Cube", "EVERY WORLD HAS A SOVEREIGN. NAME YOURS."],
			["Moshe", "No."]]},
		{"text": "Break the Six Faces (strike when it sinks)", "type": "boss", "kind": "cube", "at": "centre", "cp": Vector3(0, 0.1, 10), "say": [
			["Min-Hapi", "It is large, and it is conditioned. Both."],
			["The Cube", "I AM AUTHORITY."]]},
		{"text": "The throne is empty. Let go (stand at the centre and hold Interact)", "type": "release", "at": "centre", "say": [
			["The Cube", "...the seat... someone must... you. You broke me, so you rule. Sit. You would be kind."],
			["Moshe", "I probably would. For a while."],
			["Min-Hapi", "The rope as well, if you are willing. I will not ask twice, and I will not be hurt."]]},
	], "outro": [
		["Narrator", "The green rope slackens, flowers once, and is gone. The engine, with nobody on it, stops."],
		["Moshe", "Are you still there?"],
		["Min-Hapi", "I am here while we are both here. That was all I ever said."],
		["Commander Vael Orion", "Our ships leave on Friday, as agreed. The city is yours. All of it arguing."],
		["Commissioner Ward", "God help me."],
		["Sir Jacob", "The mother plant has a new shoot."],
		["Narrator", "Weeks later, something green curls round his wrist while he is watering. He lets it. He does not hold on."],
		["", "THE END"],
	]}
