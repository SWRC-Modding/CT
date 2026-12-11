class SWRCFixMenu extends ModMenuBase;

var array<string> FPSPresets;
var array<string> FOVPresets;
var array<string> HudArmsFOVPresets;
var array<string> ViewShakePresets;

static function PopulateModOptions(ModsMenu ModMenu)
{
	local SWRCFix SWRCFixConfig;
	local int Current;
	local array<string> FPSOptions;
	local array<string> FOVOptions;
	local array<string> HudArmsFOVOptions;
	local array<string> ViewShakeOptions;

	SWRCFixConfig = SWRCFix(FindObject("Transient.SWRCFixInstance", class'SWRCFix'));
	if(SWRCFixConfig == None)
	{
		Warn("SWRCFixMenu could not find the SWRCFix instance");
		return;
	}

	FPSOptions = default.FPSPresets;
	Current = AddCustomFloatOptionValues(SWRCFixConfig.FpsLimit, FPSOptions);
	ModMenu.AddModOption(0, "FPS LIMIT", Current, FPSOptions);
	if(ModMenu.GetPlayerOwner().Level.NetMode == NM_Client
		&& ModMenu.GetPlayerOwner().Level.bCapFramerate)
		ModMenu.DisableModOption(0);

	FOVOptions = default.FOVPresets;
	Current = AddCustomFloatOptionValues(SWRCFixConfig.FOV, FOVOptions) + 1;
	if(SWRCFixConfig.AutoFOV)
		Current = 0;

	ModMenu.BeginModOption(1, "FIELD OF VIEW", Current);
	ModMenu.AddModOptionValue(1, "AUTO");
	ModMenu.AddModOptionValues(1, FOVOptions);

	HudArmsFOVOptions = default.HudArmsFOVPresets;
	Current = AddCustomFloatOptionValues(SWRCFixConfig.HudArmsFOVFactor, HudArmsFOVOptions);
	ModMenu.AddModOption(2, "WEAPON FOV FACTOR", Current, HudArmsFOVOptions);

	ViewShakeOptions = default.ViewShakePresets;
	Current = AddCustomFloatOptionValues(SWRCFixConfig.ViewShake, ViewShakeOptions);
	ModMenu.AddModOption(3, "VIEW SHAKE", Current, ViewShakeOptions);
}

static function int AddCustomFloatOptionValues(float Value, out array<string> Options)
{
	local int i;
	local int ValueIndex;
	local float OptionValue;

	for(i = 0; i < Options.Length; ++i)
	{
		OptionValue = float(Options[i]);
		if(Abs(OptionValue - Value) <= 0.1)
			return i;

		if(Value < OptionValue)
		{
			Options.Insert(i, 1);
			Options[i] = string(Value) @ "(CUSTOM)";
			return i;
		}
	}

	ValueIndex = Options.Length;
	Options.Length = Options.Length + 1;
	Options[ValueIndex] = string(Value) @ "(CUSTOM)";
	return ValueIndex;
}

static function OnModOptionChanged(ModsMenu ModMenu, int OptionIndex, int Current, string Value)
{
	local SWRCFix SWRCFixConfig;

	SWRCFixConfig = SWRCFix(FindObject("Transient.SWRCFixInstance", class'SWRCFix'));
	if(SWRCFixConfig == None)
	{
		Warn("SWRCFixMenu could not find the SWRCFix instance");
		return;
	}


	// FPS Limit
	if (OptionIndex == 0) {
		SWRCFixConfig.FpsLimit = float(Value);
		SWRCFixConfig.SaveConfig();
	}
	// FOV
	else if (OptionIndex == 1) {
		if(Current == 0)
		{
			SWRCFixConfig.AutoFOV = true;
		}
		else
		{
			SWRCFixConfig.FOV = float(Value);
			SWRCFixConfig.AutoFOV = false;
		}

		SWRCFixConfig.SaveConfig();
		if(Current != 0)
			SWRCFixConfig.SetViewFOV(ModMenu.GetPlayerOwner());
	}
	else if(OptionIndex == 2)
	{
		SWRCFixConfig.HudArmsFOVFactor = float(Value);
		SWRCFixConfig.SaveConfig();
		SWRCFixConfig.SetViewFOV(ModMenu.GetPlayerOwner());
	}
	else if(OptionIndex == 3)
	{
		SWRCFixConfig.ViewShake = float(Value);
		SWRCFixConfig.SaveConfig();
	}
}

static function RestoreModDefaults(ModsMenu ModMenu)
{
	local SWRCFix SWRCFixConfig;

	SWRCFixConfig = SWRCFix(FindObject("Transient.SWRCFixInstance", class'SWRCFix'));
	if(SWRCFixConfig == None)
	{
		Warn("SWRCFixMenu could not find the SWRCFix instance");
		return;
	}

	SWRCFixConfig.RestoreModDefaults(ModMenu.GetPlayerOwner());
}

defaultproperties
{
	FPSPresets=("NONE","30","60","75","100","120","144","240","360")
	FOVPresets=("85","90","95","100","105","110","115","120","125","130")
	HudArmsFOVPresets=("0.0","0.1","0.2","0.3","0.4","0.5","0.6","0.7","0.8","0.9","1.0")
	ViewShakePresets=("0.0","0.1","0.2","0.3","0.4","0.5","0.6","0.7","0.8","0.9","1.0")
}
