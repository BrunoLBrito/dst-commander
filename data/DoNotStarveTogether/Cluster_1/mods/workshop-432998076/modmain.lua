GLOBAL.package.loaded["infinitepumpkinlantern.modenv"] = env

PrefabFiles = {
	--This is the name of our prefab file in scripts/prefabs
	"pumpkin_lantern",
}

Recipe("pumpkin_lantern", {Ingredient("pumpkin", 1), Ingredient("fireflies", 2)}, GLOBAL.RECIPETABS.LIGHT, GLOBAL.TECH.SCIENCE_TWO, "pumpkin_lantern_placer")