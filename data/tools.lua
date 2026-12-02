------------------------------------------------------------------------------
-- Tools
------------------------------------------------------------------------------

gTools = 
{
	sledge = 
	{
		name="loc@TOOL_NAME_SLEDGE", 
		image="sledge.png", 
		desc="loc@TOOL_DESC_SLEDGE",
		upgrades=
		{
		}
	},
	spraycan =
	{
		name="loc@TOOL_NAME_SPRAY_CAN",
		image="spraycan.png",
		desc="loc@TOOL_DESC_SPRAY_CAN",
		upgrades=
		{
		}
	},
	extinguisher =
	{
		name="loc@TOOL_NAME_FIRE_EXTINGUISHER",
		image="extinguisher.png",
		desc="loc@TOOL_DESC_FIRE_EXTINGUISHER",
		upgrades=
		{
		}
	},
	blowtorch =
	{
		name="loc@TOOL_NAME_BLOWTORCH",
		image="blowtorch.png",
		desc="loc@TOOL_DESC_BLOWTORCH",
		upgrades=
		{
			{ id="ammo", name="loc@TOOL_NAME_FUEL", desc="loc@TOOL_DESC_FUEL", default=20, max=60, step=10, price=100 },
		}
	},
	shotgun =
	{
		name="loc@TOOL_NAME_SHOTGUN",
		image="shotgun.png",
		desc="loc@TOOL_DESC_SHOTGUN",
		upgrades=
		{
			{ id="ammo", name="loc@TOOL_NAME_ROUNDS_SHOTGUN", desc="loc@TOOL_DESC_ROUNDS_SHOTGUN", default=12, max=96, step=12, price=200 },
			{ id="range", name="loc@TOOL_NAME_RANGE", desc="loc@TOOL_DESC_RANGE_SHOTGUN", default=20, max=60, step=20, price=300 },
			{ id="damage", name="loc@TOOL_NAME_DAMAGE", desc="loc@TOOL_DESC_DAMAGE_SHOTGUN", default=3, max=5, step=1, price=400 },
		}
	},
	plank =
	{
		name="loc@TOOL_NAME_PLANK",
		image="plank.png",
		desc="loc@TOOL_DESC_PLANK",
		upgrades=
		{
			{ id="ammo", name="loc@TOOL_NAME_PLANKS", desc="loc@TOOL_DESC_PLANKS", default=8, max=64, step=8, price=150 },
			{ id="width", name="loc@TOOL_NAME_WIDTH", desc="loc@TOOL_DESC_WIDTH", default=3, max=5, step=1, price=200 },
			{ id="length", name="loc@TOOL_NAME_MAX_LENGTH", desc="loc@TOOL_DESC_MAX_LENGTH", default=40, max=64, step=8, price=300 },
		}
	},
	pipebomb =
	{
		name="loc@TOOL_NAME_PIPE_BOMB",
		image="pipebomb.png",
		desc="loc@TOOL_DESC_PIPE_BOMB",
		upgrades=
		{
			{ id="ammo", name="loc@TOOL_NAME_ROUNDS_PIPE_BOMB", desc="loc@TOOL_DESC_ROUNDS_PIPE_BOMB", default=6, max=36, step=6, price=200 },
			{ id="damage", name="loc@TOOL_NAME_BLAST", desc="loc@TOOL_DESC_BLAST", default=2, max=4, step=1, price=500 },
		}
	},
	gun =
	{
		name="loc@TOOL_NAME_GUN", 
		image="gun.png", 
		desc="loc@TOOL_DESC_GUN",
		upgrades=
		{
			{ id="ammo", name="loc@TOOL_NAME_ROUNDS", desc="loc@TOOL_DESC_ROUNDS_GUN", default=6, max=36, step=6, price=200 },
			{ id="range", name="loc@TOOL_NAME_RANGE", desc="loc@TOOL_DESC_RANGE_GUN", default=40, max=100, step=20, price=300 },
			{ id="damage", name="loc@TOOL_NAME_DAMAGE", desc="loc@TOOL_DESC_DAMAGE_GUN", default=1, max=3, step=1, price=300 },
		}
	},
	bomb =
	{
		name="loc@TOOL_NAME_BOMB",
		image="bomb.png",
		desc="loc@TOOL_DESC_BOMB",
		upgrades=
		{
			{ id="ammo", name="loc@TOOL_NAME_ROUNDS_REGULAR_BOMB", desc="loc@TOOL_DESC_ROUNDS_BOMB", default=6, max=36, step=6, price=400 },
			{ id="damage", name="loc@TOOL_NAME_BLAST", desc="loc@TOOL_DESC_BLAST", default=4, max=6, step=1, price=500 },
		}
	},
	wire =
	{
		name="loc@TOOL_NAME_CABLE",
		image="wire.png",
		desc="loc@TOOL_DESC_CABLE",
		upgrades=
		{
			{ id="ammo", name="loc@TOOL_NAME_CABLES", desc="loc@TOOL_DESC_CABLES", default=6, max=24, step=6, price=300 },
			{ id="stretch", name="loc@TOOL_NAME_STRETCH", desc="loc@TOOL_DESC_STRETCH", default=3, max=5, step=1, price=400 },
		}
	},
	rocket =
	{
		name="loc@TOOL_NAME_ROCKET_LAUNCHER",
		image="rocket.png",
		desc="loc@TOOL_DESC_ROCKET_LAUNCHER",
		upgrades=
		{
			{ id="ammo", name="loc@TOOL_NAME_ROUNDS_ROCKET_LAUNCHER", desc="loc@TOOL_DESC_ROUNDS_ROCKET_LAUNCHER", default=6, max=24, step=6, price=500 },
			{ id="damage", name="loc@TOOL_NAME_BLAST", desc="loc@TOOL_DESC_BLAST", default=3, max=5, step=1, price=750 },
		}
	},
	booster =
	{
		name="loc@TOOL_NAME_ROCKET_BOOSTER",
		image="booster.png",
		desc="loc@TOOL_DESC_ROCKET_BOOSTER",
		upgrades=
		{
			{ id="ammo", name="loc@TOOL_NAME_ROUNDS_ROCKET_BOOSTER", desc="loc@TOOL_DESC_ROUNDS_ROCKET_BOOSTER", default=6, max=24, step=6, price=500 },
			{ id="power", name="loc@TOOL_NAME_POWER", desc="loc@TOOL_DESC_POWER_ROCKET_BOOSTER", default=200, max=400, step=100, price=750 },
			{ id="time", name="loc@TOOL_NAME_TIME", desc="loc@TOOL_DESC_TIME", default=4, max=8, step=2, price=750 },
		}
	},
	leafblower =
	{
		name="loc@TOOL_NAME_LEAF_BLOWER",
		image="leafblower.png",
		desc="loc@TOOL_DESC_LEAF_BLOWER",
		upgrades=
		{
			{ id="power", name="loc@TOOL_NAME_POWER", desc="loc@TOOL_DESC_POWER_LEAF_BLOWER", default=20, max=50, step=10, price=200 },
		}
	},
	turbo =
	{
		name="loc@TOOL_NAME_VEHICLE_THRUSTER",
		image="turbo.png",
		desc="loc@TOOL_DESC_VEHICLE_THRUSTER",
		upgrades=
		{
			{ id="ammo", name="loc@TOOL_NAME_ROUNDS_VECHICLE_THRUSTER", desc="loc@TOOL_DESC_ROUNDS_THRUSTER", default=6, max=24, step=6, price=500 },
			{ id="power", name="loc@TOOL_NAME_POWER", desc="loc@TOOL_DESC_POWER_THRUSTER", default=200, max=400, step=100, price=750 },
		}
	},
	explosive =
	{
		name="loc@TOOL_NAME_NITROGLYCERIN",
		image="explosive.png",
		desc="loc@TOOL_DESC_NITROGLYCERIN",
		upgrades=
		{
			{ id="ammo", name="loc@TOOL_NAME_ROUNDS_NITROGLYCERIN", desc="loc@TOOL_DESC_ROUNDS_NITROGLYCERIN", default=4, max=16, step=4, price=400 },
			{ id="damage", name="loc@TOOL_NAME_BLAST", desc="loc@TOOL_DESC_BLAST_NITROGLYCERIN", default=5, max=8, step=1, price=600 },
		}
	},
	rifle =
	{
		name="loc@TOOL_NAME_HUNTING_RIFLE",
		image="rifle.png",
		desc="loc@TOOL_DESC_HUNTING_RIFLE",
		upgrades=
		{
			{ id="ammo", name="loc@TOOL_NAME_ROUNDS", desc="loc@TOOL_DESC_ROUNDS_RIFLE", default=6, max=18, step=6, price=400 },
		}
	},
	steroid =
	{
		name="loc@TOOL_NAME_BLUETIDE",
		image="steroid.png",
		desc="loc@TOOL_DESC_BLUETIDE",
		upgrades=
		{
			{ id="ammo", name="loc@TOOL_NAME_BOTTLES", desc="loc@TOOL_DESC_BOTTLES", default=2, max=4, step=1, price=600 },
			{ id="time", name="loc@TOOL_NAME_DURATION", desc="loc@TOOL_DESC_DURATION", default=4, max=6, step=1, price=800 },
		}
	},
}
