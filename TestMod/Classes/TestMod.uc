class TestMod extends Object config(user) native transient;

var() config float   Option1;
var() config bool   Option2;

event InitScript()
{
	local SWRCFix ModLoader;

	ModLoader = SWRCFix(FindObject("Transient.SWRCFixInstance", class'SWRCFix'));
	if(ModLoader == None)
	{
		Warn("TestMod: SWRCFix instance is unavailable; options menu was not registered");
		return;
	}

	ModLoader.RegisterModOptionsMenu("Test Mod", class'TestModMenu');
}

cpptext
{
    static UTestMod* Instance;
}