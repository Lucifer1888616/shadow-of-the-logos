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
const BUILT := 5

static func get_mission(i: int) -> Dictionary:
	match i:
		0: return _one()
		1: return _two()
		2: return _three()
		3: return _four()
		_: return _five()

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
		["", "End of Act I. Missions 6 to 20 are not yet made."],
	]}
