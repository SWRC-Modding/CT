class TestModMenu extends ModMenuBase;

var array<string> Option1Presets;
var array<string> Option2Presets;

static function PopulateModOptions(ModsMenu ModMenu)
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

	ModMenu.AddModOption(0, "OPTION 1", Option1Current, default.Option1Presets);
	ModMenu.AddModOption(1, "OPTION 2", int(TestModConfig.Option2), default.Option2Presets);
}

static function OnModOptionChanged(ModsMenu ModMenu, int OptionIndex, int Current, string Value)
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

static function RestoreModDefaults(ModsMenu ModMenu)
{
	local TestMod TestModConfig;

	TestModConfig = TestMod(FindObject("Transient.TestModInstance", class'TestMod'));
	if(TestModConfig == None)
	{
		Warn("TestModMenu could not find the TestMod instance");
		return;
	}

	TestModConfig.Option1 = class'TestMod'.default.Option1;
	TestModConfig.Option2 = class'TestMod'.default.Option2;
	TestModConfig.SaveConfig();
}

defaultproperties
{
	Option1Presets(0)="0.0"
	Option1Presets(1)="0.1"
	Option1Presets(2)="0.2"
	Option1Presets(3)="0.3"
	Option1Presets(4)="0.4"
	Option1Presets(5)="0.5"
	Option1Presets(6)="0.6"
	Option1Presets(7)="0.7"
	Option1Presets(8)="0.8"
	Option1Presets(9)="0.9"
	Option1Presets(10)="1.0"
	Option2Presets(0)="OFF"
	Option2Presets(1)="ON"
}
