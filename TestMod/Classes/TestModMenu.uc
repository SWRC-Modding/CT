class TestModMenu extends NativeModBase;

static function PopulateModOptions(ModModsMenu ModMenu)
{
	local TestMod TestModConfig;
	local int Option1Current;

	TestModConfig = TestMod(FindObject("Transient.TestModInstance", class'TestMod'));
	if(TestModConfig == None)
	{
		Warn("TestModMenu could not find the TestMod instance");
		return;
	}

	Option1Current = int(TestModConfig.Option1 * 10.0 + 0.5);
	if(Option1Current < 0)
		Option1Current = 0;
	else if(Option1Current > 10)
		Option1Current = 10;

	ModMenu.AddEnumOption(0, "OPTION 1", "0.0|0.1|0.2|0.3|0.4|0.5|0.6|0.7|0.8|0.9|1.0", Option1Current);
	ModMenu.AddEnumOption(1, "OPTION 2", "OFF|ON", int(TestModConfig.Option2));
}

static function OnModOptionChanged(int OptionIndex, int Current)
{
	local TestMod TestModConfig;

	TestModConfig = TestMod(FindObject("Transient.TestModInstance", class'TestMod'));
	if(TestModConfig == None)
	{
		Warn("TestModMenu could not find the TestMod instance");
		return;
	}

	switch(OptionIndex)
	{
		case 0:
			TestModConfig.Option1 = float(Current) / 10.0;
			break;

		case 1:
			TestModConfig.Option2 = Current != 0;
			break;
	}

	TestModConfig.SaveConfig();
}
