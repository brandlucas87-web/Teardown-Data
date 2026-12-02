------------------------------------------------------------------------------
------------------------------------------------------------------------------
-- Messages
------------------------------------------------------------------------------

TRACY_SIGNATURE = {"txt gray", "loc@TRACY_SIGNATURE_HEAD_OF"}

gMessages = {}
gMessages["boss_intro"] = 
{
	from = "tracy",
	subject = "loc@MSG_TXT_TRACY_GAS_BILL_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_TRACY_GAS_BILL_2"},
		{"txt", "loc@MSG_TXT_TRACY_GAS_BILL_3"},
		{"div", ""},
		TRACY_SIGNATURE
	},
}

gMessages["mall_intro"] = 
{
	from = "tracy",
	subject = "loc@MSG_TXT_TRACY_FWD_OLD_BUILDING_PROBLEM_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_TRACY_FWD_OLD_BUILDING_PROBLEM_2"},
		{"div", ""},
		{"txt gray", "loc@MSG_TXT_TRACY_FWD_OLD_BUILDING_PROBLEM_3"},
		{"txt", "loc@MSG_TXT_TRACY_FWD_OLD_BUILDING_PROBLEM_4"},
		{"img", "terminal/attachments/old_building.jpg"},
		{"txt", "loc@MSG_TXT_TRACY_FWD_OLD_BUILDING_PROBLEM_5"},
		{"txt", "loc@MSG_TXT_TRACY_FWD_OLD_BUILDING_PROBLEM_6"},
	},
	mission="mall_intro"
}

gMessages["boss_busted"] = 
{
	from = "tracy",
	subject = "loc@MSG_TXT_TRACY_INVESTIGATION_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_TRACY_INVESTIGATION_2"},
		{"img", "terminal/attachments/speedcam.jpg"},
		{"txt", "loc@MSG_TXT_TRACY_INVESTIGATION_3"},
		{"div", ""},
		TRACY_SIGNATURE
	},
}

gMessages["boss_coffee"] = 
{
	from = "tracy",
	subject = "loc@MSG_TXT_TRACY_NEED_COFFEE_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_TRACY_NEED_COFFEE_2"},
		{"txt", "loc@MSG_TXT_TRACY_NEED_COFFEE_3"},
		{"txt", "loc@MSG_TXT_TRACY_NEED_COFFEE_4"},
		{"div", ""},
		TRACY_SIGNATURE
	},
}

gMessages["boss_encourage_1"] = 
{
	from = "tracy",
	subject = "loc@MSG_TXT_TRACY_LOOKING_BETTER_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_TRACY_LOOKING_BETTER_2"},
		{"txt", "loc@MSG_TXT_TRACY_LOOKING_BETTER_3"},
		{"txt", "loc@MSG_TXT_TRACY_LOOKING_BETTER_4"},
		{"div", ""},
		TRACY_SIGNATURE
	},
}

gMessages["boss_encourage_2"] = 
{
	from = "tracy",
	subject = "loc@MSG_TXT_TRACY_BEST_MONTH_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_TRACY_BEST_MONTH_2"},
		{"txt", "loc@MSG_TXT_TRACY_BEST_MONTH_3"},
		{"div", ""},
		TRACY_SIGNATURE
	},
}


------------------------------------------------------------------------------

PARISA_SIGNATURE = {"txt gray", "loc@MSG_TXT_TRACY_BEST_MONTH_4"}

gMessages["lee_computers"] = 
{
	from = "parisa",
	subject = "loc@MSG_TXT_PARISA_A_FAVOR_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_PARISA_A_FAVOR_2"},
		{"txt", "loc@MSG_TXT_PARISA_A_FAVOR_3"},
		{"txt", "loc@MSG_TXT_PARISA_A_FAVOR_4"},
		{"div", ""},
		PARISA_SIGNATURE,
	},
	mission="lee_computers"
}

gMessages["lee_login"] = 
{
	from = "parisa",
	subject = "loc@MSG_TXT_PARISA_LOGIN_DEVICES_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_PARISA_LOGIN_DEVICES_2"},
		{"img", "terminal/attachments/login_device.jpg"},
		{"txt", "loc@MSG_TXT_PARISA_LOGIN_DEVICES_3"},
		{"div", ""},
		PARISA_SIGNATURE,
	},
	mission="lee_login"
}

gMessages["marina_gps"] = 
{
	from = "parisa",
	subject = "loc@MSG_TXT_PARISA_GPS_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_PARISA_GPS_2"},
		{"txt", "loc@MSG_TXT_PARISA_GPS_3"},
		{"txt", "loc@MSG_TXT_PARISA_GPS_4"},
		{"div", ""},
		PARISA_SIGNATURE,
	},
	mission="marina_gps"
}

gMessages["lee_safe"] = 
{
	from = "parisa",
	subject = "loc@MSG_TXT_PARISA_HEAVY_LIFTING_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_PARISA_HEAVY_LIFTING_2"},
		{"div", ""},
		PARISA_SIGNATURE,
	},
	mission="lee_safe"
}

gMessages["lee_safe_done"] = 
{
	from = "parisa",
	subject = "loc@MSG_TXT_PARISA_RE_HEAVY_LIFTING_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_PARISA_RE_HEAVY_LIFTING_2"},
		{"div", ""},
		PARISA_SIGNATURE,
	},
}


gMessages["caveisland_computers"] = 
{
	from = "parisa",
	subject = "loc@MSG_TXT_PARISA_BLUETIDE_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_PARISA_BLUETIDE_2"},
		{"img", "terminal/attachments/caveisland.jpg"},
		{"txt", "loc@MSG_TXT_PARISA_BLUETIDE_3"},
		{"txt", "loc@MSG_TXT_PARISA_BLUETIDE_4"},
		{"div", ""},
		{"txt gray", "loc@MSG_TXT_PARISA_BLUETIDE_5"},
	},
	mission="caveisland_computers"
}


gMessages["caveisland_dishes"] = 
{
	from = "parisa",
	subject = "loc@MSG_TXT_PARISA_SATELLITE_DISHES_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_PARISA_SATELLITE_DISHES_2"},
		{"txt", "loc@MSG_TXT_PARISA_SATELLITE_DISHES_3"},
		{"txt", "loc@MSG_TXT_PARISA_SATELLITE_DISHES_4"},
		{"div", ""},
		PARISA_SIGNATURE,
	},
	mission="caveisland_dishes"
}


gMessages["lee_flooding"] = 
{
	from = "parisa",
	subject = "loc@MSG_TXT_PARISA_FLOODING_AT_LEE_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_PARISA_FLOODING_AT_LEE_2"},
		{"txt", "loc@MSG_TXT_PARISA_FLOODING_AT_LEE_3"},
		{"div", ""},
		PARISA_SIGNATURE,
	},
	mission="lee_flooding"
}

gMessages["frustrum_chase"] = 
{
	from = "parisa",
	subject = "loc@MSG_TXT_PARISA_RE_FLOODING_AT_LEE_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_PARISA_RE_FLOODING_AT_LEE_2"},
		{"div", ""},
		PARISA_SIGNATURE,
	},
	mission="frustrum_chase"
}

------------------------------------------------------------------------------

gMessages["marina_demolish"] = 
{
	from = "gordon",
	subject = "loc@MSG_TXT_GORDON_MARINA_TOO_SMALL_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_GORDON_MARINA_TOO_SMALL_2"},
		{"txt", "loc@MSG_TXT_GORDON_MARINA_TOO_SMALL_3"},
		{"img", "terminal/attachments/yacht.jpg"},
		{"txt", "loc@MSG_TXT_GORDON_MARINA_TOO_SMALL_4"},
	},
	mission="marina_demolish"
}


gMessages["marina_cars"] = 
{
	from = "gordon",
	subject = "loc@MSG_TXT_GORDON_CLASSIC_CARS_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_GORDON_CLASSIC_CARS_2"},
		{"txt", "loc@MSG_TXT_GORDON_CLASSIC_CARS_3"},
		{"img", "terminal/attachments/classic_cars.jpg"},
		{"txt", "loc@MSG_TXT_GORDON_CLASSIC_CARS_4"},
	},
	mission="marina_cars"
}


gMessages["lee_tower"] = 
{
	from = "gordon",
	subject = "loc@MSG_TXT_GORDON_WATER_TOWER_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_GORDON_WATER_TOWER_2"},
		{"txt", "loc@MSG_TXT_GORDON_WATER_TOWER_3"},
		{"txt", "loc@MSG_TXT_GORDON_WATER_TOWER_4"},
		{"img", "terminal/attachments/tower.jpg"},
	},
	mission="lee_tower"
}


gMessages["mansion_fraud"] = 
{
	from = "gordon",
	subject = "loc@MSG_TXT_GORDON_INSURANCE_PROBLEM_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_GORDON_INSURANCE_PROBLEM_2"},
		{"txt", "loc@MSG_TXT_GORDON_INSURANCE_PROBLEM_3"},
		{"txt", "loc@MSG_TXT_GORDON_INSURANCE_PROBLEM_4"},
	},
	mission="mansion_fraud"
}


gMessages["lee_powerplant"] = 
{
	from = "gordon",
	subject = "loc@MSG_TXT_GORDON_FULL_STOP_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_GORDON_FULL_STOP_2"},
		{"txt:h2 red", "loc@MSG_TXT_GORDON_FULL_STOP_3"},
		{"txt", "loc@MSG_TXT_GORDON_FULL_STOP_4"},
		{"img", "terminal/attachments/turbines.jpg"},
		{"txt", "loc@MSG_TXT_GORDON_FULL_STOP_5"},
	},
	mission="lee_powerplant"
}


gMessages["lee_powerplant_done"] = 
{
	from = "gordon",
	subject = "loc@MSG_TXT_GORDON_RE_FULL_STOP_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_GORDON_RE_FULL_STOP_2"},
		{"img", "terminal/attachments/dam_break.jpg"},
	},
}


------------------------------------------------------------------------------

LEE_SIGNATURE = {"txt gray", "loc@MSG_TXT_GORDON_RE_FULL_STOP_3"}

gMessages["mansion_pool"] = 
{
	from = "lee",
	subject = "loc@MSG_SBJ_LEE_NOT_REALLY_DEMOLITION",
	body = 	
	{
		{"txt", "loc@MSG_TXT_LEE_NOT_REALY_DEMOLITION_1"},
		{"txt", "loc@MSG_TXT_LEE_NOT_REALY_DEMOLITION_2"},
		{"div", ""},
		LEE_SIGNATURE,
	},
	mission="mansion_pool"
}

gMessages["mansion_art"] = 
{
	from = "lee",
	subject = "loc@MSG_SBJ_LEE_ESCALATED_QUICKLY",
	body = 	
	{
		{"txt", "loc@MSG_TXT_LEE_ESCALATED_QUICKLY_1"},
		{"txt", "loc@MSG_TXT_LEE_ESCALATED_QUICKLY_2"},
		{"div", ""},
		LEE_SIGNATURE,
	},
	mission="mansion_art"
}

gMessages["mansion_race"] = 
{
	from = "lee",
	subject = "loc@MSG_SBJ_LEE_GOOD_AT_DRIVING",
	body = 	
	{
		{"txt", "loc@MSG_TXT_LEE_GOOD_AT_DRIVING_1"},
		{"txt", "loc@MSG_TXT_LEE_GOOD_AT_DRIVING_2"},
		{"div", ""},
		LEE_SIGNATURE,
	},
	mission="mansion_race"
}

------------------------------------------------------------------------------

WLF_SIGNATURE = {"txt gray", "loc@MSG_TXT_LEE_RE_FULL_STOP_1"}

gMessages["marina_tools"] = 
{
	from = "wlf",
	subject = "loc@MSG_TXT_WLF_NEED_SOME_TOOLS_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_WLF_NEED_SOME_TOOLS_2"},
		{"txt", "loc@MSG_TXT_WLF_NEED_SOME_TOOLS_3"},
		{"txt", "loc@MSG_TXT_WLF_NEED_SOME_TOOLS_4"},
		{"div", ""},
		WLF_SIGNATURE,
	},
	mission="marina_tools"
}

gMessages["mall_foodcourt"] = 
{
	from = "wlf",
	subject = "loc@MSG_TXT_WLF_CREATING_OPPORTUNITIES_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_WLF_CREATING_OPPORTUNITIES_2"},
		{"txt", "loc@MSG_TXT_WLF_CREATING_OPPORTUNITIES_3"},
		{"txt", "loc@MSG_TXT_WLF_CREATING_OPPORTUNITIES_4"},
		{"img", "terminal/attachments/mall_foodcourt.jpg"},
		{"txt", "loc@MSG_TXT_WLF_CREATING_OPPORTUNITIES_5"},
		{"txt", "loc@MSG_TXT_WLF_CREATING_OPPORTUNITIES_6"},
		{"div", ""},
		WLF_SIGNATURE,
	},
	mission="mall_foodcourt"
}

------------------------------------------------------------------------------

GJK_SIGNATURE = {"txt gray", "loc@MSG_TXT_WLF_CREATING_OPPORTUNITIES_7"}

gMessages["marina_art_back"] = 
{
	from = "gjk",
	subject = "loc@MSG_TXT_GJK_MISSING_ARTWORK_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_GJK_MISSING_ARTWORK_2"},
		{"txt", "loc@MSG_TXT_GJK_MISSING_ARTWORK_3"},
		{"div", ""},
		GJK_SIGNATURE,
	},
	mission="marina_art_back"
}

gMessages["marina_art_back_done"] = 
{
	from = "gjk",
	subject = "loc@MSG_TXT_GJK_RE_MISSING_ARTWORK_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_GJK_RE_MISSING_ARTWORK_2"},
		{"img", "terminal/attachments/paintings.jpg"},
		{"txt", "loc@MSG_TXT_GJK_RE_MISSING_ARTWORK_3"},
		{"div", ""},
		GJK_SIGNATURE,
	}
}

gMessages["mansion_safe"] = 
{
	from = "gjk",
	subject = "loc@MSG_TXT_GJK_INSURANCE_PAPERS_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_GJK_INSURANCE_PAPERS_2"},
		{"txt", "loc@MSG_TXT_GJK_INSURANCE_PAPERS_3"},
		{"txt", "loc@MSG_TXT_GJK_INSURANCE_PAPERS_4"},
		{"div", ""},
		GJK_SIGNATURE,
	},
	mission="mansion_safe"
}

gMessages["caveisland_propane"] = 
{
	from = "gjk",
	subject = "loc@MSG_TXT_GJK_MOTIVATIONAL_REMINDER_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_GJK_MOTIVATIONAL_REMINDER_2"},
		{"txt", "loc@MSG_TXT_GJK_MOTIVATIONAL_REMINDER_3"},
		{"txt", "loc@MSG_TXT_GJK_MOTIVATIONAL_REMINDER_4"},
		{"div", ""},
		GJK_SIGNATURE,
	},
	mission="caveisland_propane"
}

gMessages["dev_thanks"] = 
{
	from = "tuxedolabs",
	subject = "loc@MSG_TXT_TUXEDOLABS_THANK_YOU_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_TUXEDOLABS_THANK_YOU_2"},
		{"txt", "loc@MSG_TXT_TUXEDOLABS_THANK_YOU_3"},
		{"txt", "loc@MSG_TXT_TUXEDOLABS_THANK_YOU_4"},
		{"div", ""},
		{"txt", "loc@MSG_TXT_TUXEDOLABS_THANK_YOU_5"}
	}
}

------------------------------------------------------------------------------

gMessages["lockelle_parade_ad"] = 
{
	from = "lcc",
	subject = "loc@MSG_TXT_LCC_SAVE_THE_DATE_LCKELLE_CELEBRATION_DAY_1",
	body = 	
	{
		{"img", "terminal/attachments/lockelle_celebrations.png"},
		{"txt", "loc@MSG_TXT_LCC_SAVE_THE_DATE_LCKELLE_CELEBRATION_DAY_2"},
		{"txt", "loc@MSG_TXT_LCC_SAVE_THE_DATE_LCKELLE_CELEBRATION_DAY_3"},
		{"img", "terminal/attachments/lockelle_parade.jpg"},
		{"txt:b gray", "loc@MSG_TXT_LCC_SAVE_THE_DATE_LCKELLE_CELEBRATION_DAY_4"},
		{"div", ""},
		{"txt", "loc@MSG_TXT_LCC_SAVE_THE_DATE_LCKELLE_CELEBRATION_DAY_5"},
	}
}



------------------------------------------------------------------------------
------------------------------------------------------------------------------
------------------------------------------------------------------------------
--
--                     P A R T    2
--
------------------------------------------------------------------------------
------------------------------------------------------------------------------
------------------------------------------------------------------------------



gMessages["boss_part2"] = 
{
	from = "tracy",
	subject = "loc@MSG_TXT_TRACY_THE_VAN_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_TRACY_THE_VAN_2"},
		{"txt", "loc@MSG_TXT_TRACY_THE_VAN_3"},
		{"txt", "loc@MSG_TXT_TRACY_THE_VAN_4"},
	},
}


gMessages["factory_espionage"] = 
{
	from = "amanatides",
	subject = "loc@MSG_TXT_AMANATIDES_DISCREET_PHOTOGRAPHER_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_AMANATIDES_DISCREET_PHOTOGRAPHER_2"},
		{"txt", "loc@MSG_TXT_AMANATIDES_DISCREET_PHOTOGRAPHER_3"},
		{"txt", "loc@MSG_TXT_AMANATIDES_DISCREET_PHOTOGRAPHER_4"},
	},
	mission="factory_espionage",
}


gMessages["factory_espionage_done"] = 
{
	from = "tracy",
	subject = "loc@MSG_TXT_TRACY_RE_THE_VAN_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_TRACY_RE_THE_VAN_2"},
		{"txt", "loc@MSG_TXT_TRACY_RE_THE_VAN_3"},
		{"img", "terminal/attachments/new_van.jpg"},
		{"txt", "loc@MSG_TXT_TRACY_RE_THE_VAN_4"},
	},
}


gMessages["caveisland_ingredients"] = 
{
	from = "parisa",
	subject = "loc@MSG_TXT_PARISA_HERE_WE_GO_AGAIN_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_PARISA_HERE_WE_GO_AGAIN_2"},
		{"txt", "loc@MSG_TXT_PARISA_HERE_WE_GO_AGAIN_3"},
		{"txt", "loc@MSG_TXT_PARISA_HERE_WE_GO_AGAIN_4"},
		{"div", ""},
		PARISA_SIGNATURE,
	},
	mission="caveisland_ingredients",
}

gMessages["frustrum_tornado"] = 
{
	from = "amanatides",
	subject = "loc@MSG_TXT_AMANATIDES_BLUETIDE_SHORTAGE_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_AMANATIDES_BLUETIDE_SHORTAGE_2"},
		{"txt", "loc@MSG_TXT_AMANATIDES_BLUETIDE_SHORTAGE_3"},
		{"txt", "loc@MSG_TXT_AMANATIDES_BLUETIDE_SHORTAGE_4"},
	},
	mission="frustrum_tornado",
}


gMessages["mall_shipping"] = 
{
	from = "parisa",
	subject = "loc@MSG_TXT_PARISA_EVERTIDES_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_PARISA_EVERTIDES_2"},
		{"txt", "loc@MSG_TXT_PARISA_EVERTIDES_3"},
		{"div", ""},
		PARISA_SIGNATURE,
	},
	mission="mall_shipping",
}


gMessages["mall_shipping_done"] = 
{
	from = "amanatides",
	subject = "loc@MSG_TXT_AMANATIDES_ANOTHER_SETBACK_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_AMANATIDES_ANOTHER_SETBACK_2"},
		{"txt", "loc@MSG_TXT_AMANATIDES_ANOTHER_SETBACK_3"},
	},
}


gMessages["carib_travel"] = 
{
	from = "parisa",
	subject = "loc@MSG_TXT_PARISA_UP_FOR_A_TRIP?_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_PARISA_UP_FOR_A_TRIP?_2"},
		{"div", ""},
		PARISA_SIGNATURE,
	},
	hub="carib",
}


gMessages["carib_alarm"] = 
{
	from = "parisa",
	subject = "loc@MSG_TXT_PARISA_DISABLE_ALARM_SYSTEM_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_PARISA_DISABLE_ALARM_SYSTEM_2"},
		{"txt", "loc@MSG_TXT_PARISA_DISABLE_ALARM_SYSTEM_3"},
		{"div", ""},
		PARISA_SIGNATURE,
	},
	mission="carib_alarm",
}


gMessages["carib_barrels"] = 
{
	from = "parisa",
	subject = "loc@MSG_TXT_PARISA_MOVE_BARRELS_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_PARISA_MOVE_BARRELS_2"},
		{"div", ""},
		PARISA_SIGNATURE,
	},
	mission="carib_barrels",
}


gMessages["boss_vacation"] = 
{
	from = "tracy",
	subject = "loc@MSG_TXT_TRACY_RE_PICTURES_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_TRACY_RE_PICTURES_2"},
		{"img", "terminal/attachments/tracyhome.jpg"},
		{"txt", "loc@MSG_TXT_TRACY_RE_PICTURES_3"},
		{"div", ""},
		TRACY_SIGNATURE
	},
}


gMessages["carib_destroy"] = 
{
	from = "parisa",
	subject = "loc@MSG_TXT_PARISA_BREAKING_SUPPLY_CHAIN_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_PARISA_BREAKING_SUPPLY_CHAIN_2"},
		{"txt", "loc@MSG_TXT_PARISA_BREAKING_SUPPLY_CHAIN_3"},
		{"div", ""},
		PARISA_SIGNATURE,
	},
	mission="carib_destroy",
}


gMessages["carib_yacht"] = 
{
	from = "elena",
	subject = "loc@MSG_TXT_ELENA_UN_FAVOR_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_ELENA_UN_FAVOR_2"},
		{"txt", "loc@MSG_TXT_ELENA_UN_FAVOR_3"},
		{"txt", "loc@MSG_TXT_ELENA_UN_FAVOR_4"},
	},
	mission="carib_yacht",
}


gMessages["carib_last"] = 
{
	from = "parisa",
	subject = "loc@MSG_TXT_PARISA_TIME_TO_HEAD_BACK_HOME_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_PARISA_TIME_TO_HEAD_BACK_HOME_2"},
		{"div", ""},
		PARISA_SIGNATURE,
	},
	hub="default",
}


gMessages["frustrum_vehicle"] = 
{
	from = "amanatides",
	subject = "loc@MSG_TXT_AMANATIDES_BREAKTHROUGH_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_AMANATIDES_BREAKTHROUGH_2"},
		{"txt", "loc@MSG_TXT_AMANATIDES_BREAKTHROUGH_3"},
	},
	mission="frustrum_vehicle",
}


gMessages["mall_decorations"] = 
{
	from = "gordon",
	subject = "loc@MSG_TXT_GORDON_FINAL_TOUCH_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_GORDON_FINAL_TOUCH_2"},
		{"txt", "loc@MSG_TXT_GORDON_FINAL_TOUCH_3"},
		{"txt", "loc@MSG_TXT_GORDON_FINAL_TOUCH_4"},
		{"txt", "loc@MSG_TXT_GORDON_FINAL_TOUCH_5"}
	},
	mission="mall_decorations",
}


gMessages["factory_tools"] = 
{
	from = "wlf",
	subject = "loc@MSG_TXT_WLF_TOOLS_AT_QUILEZ_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_WLF_TOOLS_AT_QUILEZ_2"},
		{"div", ""},
		WLF_SIGNATURE,
	},
	mission="factory_tools",
}


gMessages["mall_radiolink"] = 
{
	from = "parisa",
	subject = "loc@MSG_TXT_PARISA_LAST_PIECE_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_PARISA_LAST_PIECE_2"},
		{"img", "terminal/attachments/survan.jpg"},
		{"div", ""},
		PARISA_SIGNATURE,
	},
	mission="mall_radiolink",
}


gMessages["frustrum_pawnshop"] = 
{
	from = "wlf",
	subject = "loc@MSG_TXT_WLF_LEAVING_CONSTRUCTION_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_WLF_LEAVING_CONSTRUCTION_2"},
		{"txt", "loc@MSG_TXT_WLF_LEAVING_CONSTRUCTION_3"},
		{"div", ""},
		{"txt gray", "loc@MSG_TXT_WLF_LEAVING_CONSTRUCTION_4"},
	},
	mission="frustrum_pawnshop",
}


gMessages["factory_robot"] = 
{
	from = "amanatides",
	subject = "loc@MSG_TXT_AMANATIDES_AUTONOMOUS_TECHNOLOGY_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_AMANATIDES_AUTONOMOUS_TECHNOLOGY_2"},
		{"txt", "loc@MSG_TXT_AMANATIDES_AUTONOMOUS_TECHNOLOGY_3"},
	},
	mission="factory_robot",
}


gMessages["lee_woonderland"] = 
{
	from = "penitentiary",
	subject = "loc@MSG_TXT_PENITENTIARY_TELEGRAM_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_PENITENTIARY_TELEGRAM_2"},
		{"div", ""},
		{"txt cyan", "loc@MSG_TXT_PENITENTIARY_TELEGRAM_3"},
		{"div", ""},
		{"txt", "loc@MSG_TXT_PENITENTIARY_TELEGRAM_4"},
	},
	mission="lee_woonderland",
}


gMessages["factory_explosive"] = 
{
	from = "amanatides",
	subject = "loc@MSG_TXT_AMANATIDES_NEED_NITROGLYCERIN_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_AMANATIDES_NEED_NITROGLYCERIN_2"},
		{"txt", "loc@MSG_TXT_AMANATIDES_NEED_NITROGLYCERIN_3"},
	},
	mission="factory_explosive",
}


gMessages["tracy_dinner"] = 
{
	from = "tracy",
	subject = "loc@MSG_TXT_TRACY_DINNER_TOMORROW_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_TRACY_DINNER_TOMORROW_2"},
		{"txt", "loc@MSG_TXT_TRACY_DINNER_TOMORROW_3"},
		{"div", ""},
		TRACY_SIGNATURE
	},
}


gMessages["factory_explosive_done"] = 
{
	from = "amanatides",
	subject = "loc@MSG_TXT_AMANATIDES_TRUXTERMINATOR_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_AMANATIDES_TRUXTERMINATOR_2"},
		{"img", "terminal/attachments/truxterminator.jpg"},
		{"txt", "loc@MSG_TXT_AMANATIDES_TRUXTERMINATOR_3"},
	},
}


gMessages["caveisland_roboclear"] = 
{
	from = "parisa",
	subject = "loc@MSG_TXT_PARISA_HOLLOWROCK_RAID_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_PARISA_HOLLOWROCK_RAID_2"},
		{"txt", "loc@MSG_TXT_PARISA_HOLLOWROCK_RAID_3"},
		{"div", ""},
		PARISA_SIGNATURE,
	},
	mission="caveisland_roboclear",
}


gMessages["caveisland_roboclear_done1"] = 
{
	from = "amanatides",
	subject = "loc@MSG_TXT_AMANATIDES_UNINVITED_GUESTS_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_AMANATIDES_UNINVITED_GUESTS_2"},
		{"txt", "loc@MSG_TXT_AMANATIDES_UNINVITED_GUESTS_3"},
		{"img", "terminal/attachments/lts.jpg"},
		{"txt", "loc@MSG_TXT_AMANATIDES_UNINVITED_GUESTS_4"},
		{"div", ""},
		{"txt", "loc@MSG_TXT_AMANATIDES_UNINVITED_GUESTS_5"},
	},
	music = "cullington-intro.ogg",
}


gMessages["caveisland_roboclear_done2"] = 
{
	from = "parisa",
	subject = "loc@MSG_TXT_PARISA_CASE_CLOSED_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_PARISA_CASE_CLOSED_2"},
		{"div", ""},
		{"txt", "loc@MSG_TXT_PARISA_CASE_CLOSED_3"},
	},
}


gMessages["cullington_bomb"] = 
{
	from = "tracy",
	subject = "loc@MSG_TXT_TRACY_LATE_DINNER_1",
	body = 	
	{
		{"txt", "loc@MSG_TXT_TRACY_LATE_DINNER_2"},
		{"txt", "loc@MSG_TXT_TRACY_LATE_DINNER_3"},
		{"div", ""},
		TRACY_SIGNATURE
	},
	mission="cullington_bomb",
}

