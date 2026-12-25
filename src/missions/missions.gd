class_name Missions
## The campaign. Objectives are data; mission_runner.gd carries them out.
## Positions are feet positions.

const TITLES := [
	"The Black Filament Awakens", "Rooftops of New Asterion", "Trouble in the Emerald Quarter",
	"The Obsidian Syndicate", "The Burning Sanctuary", "Shadows Above Iron Harbor",
	"The Vanishing Scientists", "Beneath the Subway", "The Reptilian Laboratory",
	"Assault on Meridian Tower", "The Mantid Experiment", "Prison of Perception",
	"The False Prophet", "The Pleiadian Transmission", "Siege of the Emerald Temple",
	"The Saturnian Broadcast", "City Under Siege", "Descent into the Hidden Citadel",
	"The Avatar of the Black Cube", "Beyond the False Absolute",
]
const BUILT := 3

static func get_mission(i: int) -> Dictionary:
	match i:
		0: return _one()
		1: return _two()
		_: return _three()

static func _one() -> Dictionary:
	return {"level": "undercroft", "filament": false, "objectives": [
		{"text": "Climb the dais to the relic", "type": "reach", "at": Vector3(0, 9.0, 8), "radius": 4.0,
			"cp": Vector3(0, 0.1, 30), "say": [
				["", "New Asterion, October 2002. Beneath the Emerald Quarter."],
				["Sir Jacob", "Moshe, the alarm in the vaults. Someone's cut through from the subway side."],
				["Moshe", "The relic. I'm nearest. I'll go."],
				["Sir Jacob", "The stair's collapsed. Jump at the wall and climb. Push into it and it will take your weight."]]},
		{"text": "Touch the relic", "type": "use", "at": Vector3(0, 9.0, 6), "prop": "relic", "cp": Vector3(0, 9.1, 8), "say": [
			["Moshe", "Pleiadian work. It's... warm."]]},
		{"text": "Swing across the chasm (hold Swing in the air)", "type": "reach", "at": Vector3(0, 9.0, -21), "radius": 16.0, "beyond": -18.0,
			"cp": Vector3(0, 9.1, 6), "grant": true, "say": [
				["Min-Hapi", "Moshe. Do not be afraid, and do not be certain."],
				["Moshe", "Goddess? My wrists, there's something black..."],
				["Min-Hapi", "It arises from you and what you touch. It is not yours to keep. Use it to protect."],
				["Sir Jacob", "Moshe? Voices past the chasm. Jump, then hold Swing."]]},
		{"text": "Stop the looters", "type": "defeat", "cp": Vector3(0, 9.1, -21),
			"spawns": [["thug", Vector3(-5, 0.1, -36)], ["thug", Vector3(5, 0.1, -38)], ["thug", Vector3(0, 0.1, -46)]], "say": [
				["Looter", "That's the archive kid. What's he wearing?"],
				["Moshe", "Put it down and walk out. That's the whole offer."]]},
		{"text": "Bind the gunman with filament (Shot), then finish it", "type": "defeat", "cp": Vector3(0, 0.1, -28),
			"spawns": [["gunner", Vector3(-9, 0.1, -46)], ["thug", Vector3(8, 0.1, -45)]], "say": [
				["Master Sean", "Sean here. I've patched into the old intercom. One of them is armed."],
				["Master Sean", "Fire the filament to bind him, or dodge when you sense the shot."]]},
		{"text": "Break the sealed gate", "type": "break", "cp": Vector3(0, 0.1, -38),
			"targets": [[Vector3(0, 3.0, -50), Vector3(5.8, 6.0, 0.8)]], "say": [
				["Sir Jacob", "They barred the old gate behind them. Break it."]]},
		{"text": "Climb out to the street", "type": "reach", "at": Vector3(0, 12.0, -59), "radius": 16.0, "cp": Vector3(0, 0.1, -47), "say": [
			["Master Sean", "There's a shaft past the gate. Climb it, or zip to the ledge."]]},
	], "outro": [
		["Commander Vael Orion", "You woke one of our relics. We have been looking for it for sixty years."],
		["Moshe", "Then you should have knocked."],
		["Commander Vael Orion", "Someone else is collecting them. We must talk, Prophet."],
	]}

static func _two() -> Dictionary:
	return {"level": "city", "filament": true, "objectives": [
		{"text": "Swing between the buildings (5 swings)", "type": "stat", "stat": "swing", "count": 5, "say": [
			["Sir Jacob", "Ward's scanner is busy tonight. Get up high and get moving."],
			["Moshe", "Jump, hold Swing, let go at the top of the arc."]]},
		{"text": "Reach the Old Dominion clock tower", "type": "reach", "at": "tower", "radius": 7.0, "say": [
			["Master Sean", "Put my repeater on the clock tower. Climb it, or zip up in stages."]]},
		{"text": "Rescue the window cleaner before the rig fails", "type": "rescue", "at": "roof:8", "drop": -5.0, "time": 40.0, "say": [
			["Commissioner Ward", "This is Ward. I don't know who's on this frequency. A rig's collapsed downtown."],
			["Moshe", "Somebody who's close. Tell me where."]]},
		{"text": "Bring down the courier drone before it escapes (Shot or jump attack)", "type": "chase", "from": "roof:14", "to": "roof:2", "speed": 9.0, "say": [
			["Commander Vael Orion", "That machine is carrying a relic shard. Do not let it leave the district."]]},
		{"text": "Clear the Syndicate drop from the rooftop", "type": "defeat", "at": "roof:2",
			"spawns": [["thug", Vector3(-3, 0.1, 0)], ["thug", Vector3(3, 0.1, 2)], ["gunner", Vector3(0, 0.1, -6)], ["drone", Vector3(5, 2.5, 5)]], "say": [
				["Obsidian Buyer", "No shard, no payment. And now there's a man on the ledge. Deal with him."]]},
	], "outro": [
		["Commissioner Ward", "The cleaner says a man in green caught him. I'm writing 'bystander'."],
		["Master Sean", "The shard's addressed to a Dr. Voss. Meridian Heights."],
		["Moshe", "And the buyers were headed for the Emerald Quarter."],
	]}

static func _three() -> Dictionary:
	return {"level": "quarter", "filament": true, "objectives": [
		{"text": "Get to the market", "type": "reach", "at": "market", "radius": 7.0, "say": [
			["Sir Jacob", "They're at the market. Families everywhere. Come now."]]},
		{"text": "Drive off the Syndicate", "type": "defeat", "at": "market",
			"spawns": [["thug", Vector3(-10, 0.1, -2)], ["thug", Vector3(10, 0.1, -2)], ["gunner", Vector3(0, 0.1, -12)], ["brute", Vector3(0, 0.1, -6)]], "say": [
				["Enforcer", "The Doctor wants the temple emptied. Start with the stalls."],
				["Moshe", "Start with me."]]},
		{"text": "Destroy the three broadcast pylons", "type": "break", "cp": "market",
			"targets": [[Vector3(-22, 1.5, 0), Vector3(1.0, 3.0, 1.0)], [Vector3(22, 1.5, 0), Vector3(1.0, 3.0, 1.0)], [Vector3(0, 16.7, -24), Vector3(1.0, 3.0, 1.0)]],
			"spawns": [["drone", Vector3(-20, 3, -6)], ["drone", Vector3(20, 3, -6)], ["drone", Vector3(0, 19, -20)]], "say": [
				["Master Sean", "Those pylons are Saturnian. They're teaching the crowd to stop asking questions."],
				["Master Sean", "Three of them. One is on the temple roof."]]},
		{"text": "Defeat the Iron Jackal", "type": "boss", "at": Vector3(0, 0.1, 0), "cp": Vector3(0, 0.1, 13), "say": [
			["Iron Jackal", "Prophet. Voss pays by the pound for that black thread. I brought a scale."],
			["Moshe", "You're wearing something that isn't yours."],
			["Iron Jackal", "So are you."]]},
	], "outro": [
		["Iron Jackal", "He'll just... make another one of me."],
		["Moshe", "Maybe. You don't have to be it. Ward's on her way."],
		["Min-Hapi", "You stopped your hand. That is also an arm of mine."],
		["Dr. Voss", "(on a dead television) Thank you, Mr. Reed. I needed to see how the filament behaves."],
		["", "End of the current build. Missions 4 to 20 are not yet made."],
	]}
