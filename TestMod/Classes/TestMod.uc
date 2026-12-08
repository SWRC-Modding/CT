class TestMod extends Object config(user) native transient;

var() config float   Option1;
var() config bool   Option2;

event InitScript()
{
	local SWRCFix ModLoader;

	Log("TestMod InitScript called");

	ModLoader = SWRCFix(FindObject("Transient.SWRCFixInstance", class'SWRCFix'));
	if(ModLoader == None)
	{
		Warn("TestMod: SWRCFix instance is unavailable; settings panel was not registered");
		return;
	}

	ModLoader.RegisterModSettingsMenu("TestMod", class'TestModSettingsPanel');
}

cpptext
{
    static UTestMod* Instance;
}