class ModsMenu extends MenuTemplateTitled;

var() MenuText Label;
var() MenuText ModsLabel;
var() MenuSprite ModsLabelBackground;
var() MenuSprite ModsLabelConnector;

var() MenuButtonText Game;
var() MenuButtonText Sound;
var() MenuButtonText Graphics;
var() MenuButtonText Controls;

var() MenuSprite OptionsBorder;
var() MenuSprite OptionsDescBorder;
var() MenuText ModSelectorLabel;
var() MenuButtonEnum ModSelector;
var() MenuButtonSprite ModSelectorLeftArrow;
var() MenuButtonSprite ModSelectorRightArrow;
const NUM_MOD_OPTIONS = 13;
var() MenuText ModOptionLabels[NUM_MOD_OPTIONS];
var() MenuButtonEnum ModOptions[NUM_MOD_OPTIONS];
var() MenuButtonSprite ModOptionLeftArrows[NUM_MOD_OPTIONS];
var() MenuButtonSprite ModOptionRightArrows[NUM_MOD_OPTIONS];
var() MenuButtonText RestoreToDefault;
var() MenuSprite DefaultConnector;
var() MenuSprite DefaultLine;
var() MenuButtonText Done;

var SWRCFix SWRCFix;
var transient class<ModMenuBase> ActiveModMenuClass;

simulated function Init(string Args)
{
	Super.Init(Args);

	SWRCFix = SWRCFix(FindObject("Transient.SWRCFixInstance", class'SWRCFix'));
	if(SWRCFix == None)
	{
		Warn("SWRCFix OBJECT NOT FOUND");
		ModSelector.Items.Length = 0;
		ClearModOptions();
		SetRestoreDefaultsEnabled(false);
		return;
	}

	RefreshModList();
}

simulated function RefreshModList()
{
	local int i;
	SetRestoreDefaultsEnabled(false);
	ModSelector.Items.Length = 0;

	for(i = 0; i < SWRCFix.ModOptionsMenuRegistry.Length; ++i)
	{
		ModSelector.Items[i] = SWRCFix.ModOptionsMenuRegistry[i].ModName;
	}

	if(ModSelector.Items.Length == 0)
	{
		ClearModOptions();
		return;
	}

	ModSelector.Current = 0;
	PopulateSelectedModOptions();
}

simulated function ChangeSelectedMod(int Delta)
{
	local int NewIndex;

	if(ModSelector.Items.Length < 2)
		return;

	NewIndex = ModSelector.Current + Delta;
	if(NewIndex >= ModSelector.Items.Length)
		NewIndex = 0;
	else if(NewIndex < 0)
		NewIndex = ModSelector.Items.Length - 1;

	ModSelector.Current = NewIndex;
	PopulateSelectedModOptions();
}

simulated function ClearModOptions()
{
	local int i;

	ActiveModMenuClass = None;
	for(i = 0; i < NUM_MOD_OPTIONS; ++i)
	{
		ModOptionLabels[i].Text = "";
		ModOptionLabels[i].bHidden = 1;
		ModOptions[i].Items.Length = 0;
		ModOptions[i].Current = 0;
		ModOptions[i].bHidden = 1;
		ModOptionLeftArrows[i].bHidden = 1;
		ModOptionRightArrows[i].bHidden = 1;
	}
}

simulated function BeginModOption(int OptionIndex, string LabelText, int Current, optional bool bHideArrows)
{
	if(OptionIndex < 0 || OptionIndex >= NUM_MOD_OPTIONS)
	{
		Warn("Invalid mod option index:" @ OptionIndex);
		return;
	}

	ModOptionLabels[OptionIndex].Text = LabelText;
	ModOptionLabels[OptionIndex].bHidden = 0;
	ModOptions[OptionIndex].Items.Length = 0;
	ModOptions[OptionIndex].Current = Current;
	ModOptions[OptionIndex].bHidden = 0;
	ModOptionLeftArrows[OptionIndex].bHidden = int(bHideArrows);
	ModOptionRightArrows[OptionIndex].bHidden = int(bHideArrows);
}

simulated function DisableModOption(int OptionIndex)
{
	if(OptionIndex < 0 || OptionIndex >= NUM_MOD_OPTIONS)
	{
		Warn("Invalid mod option index:" @ OptionIndex);
		return;
	}

	ModOptions[OptionIndex].bDisabled = 1;
	ModOptions[OptionIndex].Blurred.DrawColor.R = 128;
	ModOptions[OptionIndex].Blurred.DrawColor.G = 128;
	ModOptions[OptionIndex].Blurred.DrawColor.B = 128;
	ModOptions[OptionIndex].BackgroundBlurred.DrawColor.R = 128;
	ModOptions[OptionIndex].BackgroundBlurred.DrawColor.G = 128;
	ModOptions[OptionIndex].BackgroundBlurred.DrawColor.B = 128;
	ModOptionLabels[OptionIndex].DrawColor.R = 128;
	ModOptionLabels[OptionIndex].DrawColor.G = 128;
	ModOptionLabels[OptionIndex].DrawColor.B = 128;
	ModOptionLeftArrows[OptionIndex].bDisabled = 1;
	ModOptionLeftArrows[OptionIndex].Blurred.DrawColor.R = 128;
	ModOptionLeftArrows[OptionIndex].Blurred.DrawColor.G = 128;
	ModOptionLeftArrows[OptionIndex].Blurred.DrawColor.B = 128;
	ModOptionRightArrows[OptionIndex].bDisabled = 1;
	ModOptionRightArrows[OptionIndex].Blurred.DrawColor.R = 128;
	ModOptionRightArrows[OptionIndex].Blurred.DrawColor.G = 128;
	ModOptionRightArrows[OptionIndex].Blurred.DrawColor.B = 128;
}

simulated function EnableModOption(int OptionIndex)
{
	if(OptionIndex < 0 || OptionIndex >= NUM_MOD_OPTIONS)
	{
		Warn("Invalid mod option index:" @ OptionIndex);
		return;
	}

	ModOptions[OptionIndex].bDisabled = 0;
	ModOptions[OptionIndex].Blurred.DrawColor.R = ButtonEnumStyle1.Blurred.DrawColor.R;
	ModOptions[OptionIndex].Blurred.DrawColor.G = ButtonEnumStyle1.Blurred.DrawColor.G;
	ModOptions[OptionIndex].Blurred.DrawColor.B = ButtonEnumStyle1.Blurred.DrawColor.B;
	ModOptions[OptionIndex].BackgroundBlurred.DrawColor.R = ButtonEnumStyle1.BackgroundBlurred.DrawColor.R;
	ModOptions[OptionIndex].BackgroundBlurred.DrawColor.G = ButtonEnumStyle1.BackgroundBlurred.DrawColor.G;
	ModOptions[OptionIndex].BackgroundBlurred.DrawColor.B = ButtonEnumStyle1.BackgroundBlurred.DrawColor.B;
	ModOptionLabels[OptionIndex].DrawColor.R = LabelText.DrawColor.R;
	ModOptionLabels[OptionIndex].DrawColor.G = LabelText.DrawColor.G;
	ModOptionLabels[OptionIndex].DrawColor.B = LabelText.DrawColor.B;
	ModOptionLeftArrows[OptionIndex].bDisabled = 0;
	ModOptionLeftArrows[OptionIndex].Blurred.DrawColor.R = 255;
	ModOptionLeftArrows[OptionIndex].Blurred.DrawColor.G = 255;
	ModOptionLeftArrows[OptionIndex].Blurred.DrawColor.B = 255;
	ModOptionRightArrows[OptionIndex].bDisabled = 0;
	ModOptionRightArrows[OptionIndex].Blurred.DrawColor.R = 255;
	ModOptionRightArrows[OptionIndex].Blurred.DrawColor.G = 255;
	ModOptionRightArrows[OptionIndex].Blurred.DrawColor.B = 255;
}

simulated function AddModOptionValue(int OptionIndex, string Value)
{
	if(OptionIndex < 0 || OptionIndex >= NUM_MOD_OPTIONS)
	{
		Warn("Invalid mod option index:" @ OptionIndex);
		return;
	}

	ModOptions[OptionIndex].Items[ModOptions[OptionIndex].Items.Length] = Value;
}

simulated function AddModOptionValues(int OptionIndex, array<string> Values)
{
	local int i;

	if(OptionIndex < 0 || OptionIndex >= NUM_MOD_OPTIONS)
	{
		Warn("Invalid mod option index:" @ OptionIndex);
		return;
	}

	for(i = 0; i < Values.Length; ++i)
		AddModOptionValue(OptionIndex, Values[i]);
}

simulated function AddModOption(int OptionIndex, string LabelText, int Current, array<string> Values, optional bool bHideArrows)
{
	local int i;
	BeginModOption(OptionIndex, LabelText, Current, bHideArrows);

	if(OptionIndex < 0 || OptionIndex >= NUM_MOD_OPTIONS)
	{
		Warn("Invalid mod option index:" @ OptionIndex);
		return;
	}

	for(i = 0; i < Values.Length; ++i)
		AddModOptionValue(OptionIndex, Values[i]);
}

simulated function PopulateSelectedModOptions()
{
	local string ModName;
	local class<ModMenuBase> ModMenuClass;

	ClearModOptions();
	SetRestoreDefaultsEnabled(false);
	if(ModSelector.Items.Length == 0)
		return;

	ModName = ModSelector.Items[ModSelector.Current];
	ModMenuClass = SWRCFix.GetModOptionsMenuClass(ModName);
	if(ModMenuClass == None)
	{
		Warn("Native mod" @ ModName @ "does not have a mod options menu");
		return;
	}

	ActiveModMenuClass = ModMenuClass;
	ModMenuClass.static.PopulateModOptions(self);
	SetRestoreDefaultsEnabled(true);
}

simulated function ChangeModOption(int OptionIndex, int Delta)
{
	local int NewItem;

	if(OptionIndex < 0 || OptionIndex >= NUM_MOD_OPTIONS || ModOptions[OptionIndex].Items.Length == 0)
		return;

	NewItem = ModOptions[OptionIndex].Current + Delta;
	if(NewItem >= ModOptions[OptionIndex].Items.Length)
	{
		if(ModOptions[OptionIndex].bNoWrap == 0)
			NewItem = 0;
		else
			NewItem = ModOptions[OptionIndex].Items.Length - 1;
	}
	else if(NewItem < 0)
	{
		if(ModOptions[OptionIndex].bNoWrap == 0)
			NewItem = ModOptions[OptionIndex].Items.Length - 1;
		else
			NewItem = 0;
	}

	ModOptions[OptionIndex].Current = NewItem;
	if(ActiveModMenuClass != None)
		ActiveModMenuClass.static.OnModOptionChanged(self, OptionIndex, NewItem, ModOptions[OptionIndex].Items[NewItem]);
}

simulated function OnModOptionLeft()
{
	local int i;

	for(i = 0; i < NUM_MOD_OPTIONS; ++i)
	{
		if(ModOptions[i].bHasFocus != 0 || ModOptionLeftArrows[i].bHasFocus != 0
			|| ModOptionRightArrows[i].bHasFocus != 0)
		{
			ChangeModOption(i, -1);
			return;
		}
	}
}

simulated function OnModOptionRight()
{
	local int i;

	for(i = 0; i < NUM_MOD_OPTIONS; ++i)
	{
		if(ModOptions[i].bHasFocus != 0 || ModOptionLeftArrows[i].bHasFocus != 0
			|| ModOptionRightArrows[i].bHasFocus != 0)
		{
			ChangeModOption(i, 1);
			return;
		}
	}
}

simulated function SetRestoreDefaultsEnabled(bool bEnabled)
{
	if(bEnabled)
		RestoreToDefault.bDisabled = 0;
	else
		RestoreToDefault.bDisabled = 1;

	if(bEnabled)
	{
		RestoreToDefault.Blurred.DrawColor.R = ButtonTextStyle1.Blurred.DrawColor.R;
		RestoreToDefault.Blurred.DrawColor.G = ButtonTextStyle1.Blurred.DrawColor.G;
		RestoreToDefault.Blurred.DrawColor.B = ButtonTextStyle1.Blurred.DrawColor.B;
		RestoreToDefault.BackgroundBlurred.DrawColor.R = ButtonTextStyle1.BackgroundBlurred.DrawColor.R;
		RestoreToDefault.BackgroundBlurred.DrawColor.G = ButtonTextStyle1.BackgroundBlurred.DrawColor.G;
		RestoreToDefault.BackgroundBlurred.DrawColor.B = ButtonTextStyle1.BackgroundBlurred.DrawColor.B;
	}
	else
	{
		RestoreToDefault.Blurred.DrawColor.R = 128;
		RestoreToDefault.Blurred.DrawColor.G = 128;
		RestoreToDefault.Blurred.DrawColor.B = 128;
		RestoreToDefault.BackgroundBlurred.DrawColor.R = 128;
		RestoreToDefault.BackgroundBlurred.DrawColor.G = 128;
		RestoreToDefault.BackgroundBlurred.DrawColor.B = 128;
	}
}

simulated function OnModSelectorLeft()
{
	ChangeSelectedMod(-1);
}

simulated function OnModSelectorRight()
{
	ChangeSelectedMod(1);
}

simulated function RestoreToDefaultSelected()
{
	if(RestoreToDefault.bDisabled == 0 && ActiveModMenuClass != None)
	{
		ActiveModMenuClass.static.RestoreModDefaults(self);
		PopulateSelectedModOptions();
	}
}

simulated function GameSelected()
{
	GotoMenuClass("XInterfaceCTMenus.CTGameOptionsPCMenu");
}

simulated function SoundSelected()
{
	GotoMenuClass("XInterfaceCTMenus.CTSoundOptionsPCMenu");
}

simulated function GraphicsSelected()
{
	GotoMenuClass("XInterfaceCTMenus.CTGraphicsOptionsPCMenu");
}

simulated function ControlsSelected()
{
	GotoMenuClass("XInterfaceCTMenus.CTControlsOptionsPCMenu");
}

simulated function DoneSelected()
{
	CloseMenu();
}

defaultproperties
{
     Label=(MenuFont=Font'OrbitFonts.OrbitBold15',Text="OPTIONS",DrawPivot=DP_MiddleLeft,PosX=0.05375,PosY=0.078333,ScaleX=1.75,ScaleY=1.75,Style="LabelText")
     ModsLabel=(MenuFont=Font'OrbitFonts.OrbitBold15',Text="MODS",DrawColor=(A=255),DrawPivot=DP_MiddleLeft,PosX=0.05375,PosY=0.4,ScaleX=1,ScaleY=0.8,Pass=2)
     ModsLabelBackground=(WidgetTexture=Texture'GUIContent.Menu.CT_ButtonFocus',DrawColor=(B=255,G=255,R=255,A=192),DrawPivot=DP_MiddleLeft,PosX=0.04375,PosY=0.4,ScaleX=0.245,ScaleY=0.04333,ScaleMode=MSCM_FitStretch,Pass=1)
     ModsLabelConnector=(WidgetTexture=Texture'GUIContent.Menu.CT_ButtonFocus',DrawColor=(B=255,G=255,R=255,A=192),DrawPivot=DP_MiddleLeft,PosX=0.295,PosY=0.4,ScaleX=0.005,ScaleY=0.04333,ScaleMode=MSCM_FitStretch)
     OptionsBorder=(PosX=0.63125,PosY=0.405,ScaleX=0.65,ScaleY=0.68666,Style="BorderStyle1")
     OptionsDescBorder=(PosX=0.63125,PosY=0.858333,ScaleX=0.65,ScaleY=0.1666,Style="BorderStyle1")
     Game=(Blurred=(Text="GAME",DrawPivot=DP_MiddleLeft,PosX=0.05375,PosY=0.2),BackgroundBlurred=(DrawPivot=DP_MiddleLeft,PosX=0.04375,PosY=0.2,ScaleX=0.245,ScaleY=0.04333),OnSelect="GameSelected",Style="ButtonTextStyle1")
     Sound=(Blurred=(Text="SOUND",DrawPivot=DP_MiddleLeft,PosX=0.05375,PosY=0.25),BackgroundBlurred=(DrawPivot=DP_MiddleLeft,PosX=0.04375,PosY=0.25,ScaleX=0.245,ScaleY=0.04333),OnSelect="SoundSelected",Style="ButtonTextStyle1")
     Graphics=(Blurred=(Text="GRAPHICS",DrawPivot=DP_MiddleLeft,PosX=0.05375,PosY=0.3),BackgroundBlurred=(DrawPivot=DP_MiddleLeft,PosX=0.04375,PosY=0.3,ScaleX=0.245,ScaleY=0.04333),OnSelect="GraphicsSelected",Style="ButtonTextStyle1")
     Controls=(Blurred=(Text="CONTROLS",DrawPivot=DP_MiddleLeft,PosX=0.05375,PosY=0.35),BackgroundBlurred=(DrawPivot=DP_MiddleLeft,PosX=0.04375,PosY=0.35,ScaleX=0.245,ScaleY=0.04333),OnSelect="ControlsSelected",Style="ButtonTextStyle1")
     ModSelectorLabel=(MenuFont=Font'OrbitFonts.OrbitBold15',Text="MOD",DrawPivot=DP_MiddleLeft,PosX=0.34,PosY=0.12,ScaleX=0.6,ScaleY=0.6,Pass=2,Style="LabelText")
     ModSelector=(Items=(""),Blurred=(PosX=0.77375,PosY=0.12,ScaleX=0.6,ScaleY=0.6),BackgroundBlurred=(PosX=0.77375,PosY=0.12,ScaleX=0.26,ScaleY=0.02666),OnLeft="OnModSelectorLeft",OnRight="OnModSelectorRight",Pass=2,Style="ButtonEnumStyle1")
     ModSelectorLeftArrow=(Blurred=(WidgetTexture=Texture'GUIContent.Menu.CT_ArrowLeft',DrawColor=(B=255,G=255,R=255,A=255),DrawPivot=DP_MiddleMiddle,PosX=0.62625,PosY=0.12,ScaleX=0.5,ScaleY=0.5),Focused=(DrawColor=(B=255,G=255,R=255,A=255),ScaleX=0.65,ScaleY=0.65),bIgnoreController=1,OnSelect="OnModSelectorLeft",Pass=2)
     ModSelectorRightArrow=(Blurred=(WidgetTexture=Texture'GUIContent.Menu.CT_ArrowRight',DrawColor=(B=255,G=255,R=255,A=255),DrawPivot=DP_MiddleMiddle,PosX=0.9225,PosY=0.12,ScaleX=0.5,ScaleY=0.5),Focused=(DrawColor=(B=255,G=255,R=255,A=255),ScaleX=0.65,ScaleY=0.65),bIgnoreController=1,OnSelect="OnModSelectorRight",Pass=2)
     ModOptionLabels(0)=(MenuFont=Font'OrbitFonts.OrbitBold15',Text="",DrawPivot=DP_MiddleLeft,PosX=0.34,PosY=0.2,ScaleX=0.6,ScaleY=0.6,Pass=2,bHidden=1,Style="LabelText")
     ModOptionLabels(1)=(Text="",PosY=0.24,bHidden=1)
     ModOptionLabels(2)=(Text="",PosY=0.28,bHidden=1)
     ModOptionLabels(3)=(Text="",PosY=0.32,bHidden=1)
     ModOptionLabels(4)=(Text="",PosY=0.36,bHidden=1)
     ModOptionLabels(5)=(Text="",PosY=0.4,bHidden=1)
     ModOptionLabels(6)=(Text="",PosY=0.44,bHidden=1)
     ModOptionLabels(7)=(Text="",PosY=0.48,bHidden=1)
     ModOptionLabels(8)=(Text="",PosY=0.52,bHidden=1)
     ModOptionLabels(9)=(Text="",PosY=0.56,bHidden=1)
     ModOptionLabels(10)=(Text="",PosY=0.6,bHidden=1)
     ModOptionLabels(11)=(Text="",PosY=0.64,bHidden=1)
     ModOptionLabels(12)=(Text="",PosY=0.68,bHidden=1)
     ModOptions(0)=(Items=(""),Blurred=(PosX=0.77375,PosY=0.2,ScaleX=0.6,ScaleY=0.6),BackgroundBlurred=(PosX=0.77375,PosY=0.2,ScaleX=0.26,ScaleY=0.02666),OnLeft="OnModOptionLeft",OnRight="OnModOptionRight",Pass=2,bHidden=1,Style="ButtonEnumStyle1")
     ModOptions(1)=(Items=(""),Blurred=(PosY=0.24),BackgroundBlurred=(PosY=0.24),bHidden=1)
     ModOptions(2)=(Items=(""),Blurred=(PosY=0.28),BackgroundBlurred=(PosY=0.28),bHidden=1)
     ModOptions(3)=(Items=(""),Blurred=(PosY=0.32),BackgroundBlurred=(PosY=0.32),bHidden=1)
     ModOptions(4)=(Items=(""),Blurred=(PosY=0.36),BackgroundBlurred=(PosY=0.36),bHidden=1)
     ModOptions(5)=(Items=(""),Blurred=(PosY=0.4),BackgroundBlurred=(PosY=0.4),bHidden=1)
     ModOptions(6)=(Items=(""),Blurred=(PosY=0.44),BackgroundBlurred=(PosY=0.44),bHidden=1)
     ModOptions(7)=(Items=(""),Blurred=(PosY=0.48),BackgroundBlurred=(PosY=0.48),bHidden=1)
     ModOptions(8)=(Items=(""),Blurred=(PosY=0.52),BackgroundBlurred=(PosY=0.52),bHidden=1)
     ModOptions(9)=(Items=(""),Blurred=(PosY=0.56),BackgroundBlurred=(PosY=0.56),bHidden=1)
     ModOptions(10)=(Items=(""),Blurred=(PosY=0.6),BackgroundBlurred=(PosY=0.6),bHidden=1)
     ModOptions(11)=(Items=(""),Blurred=(PosY=0.64),BackgroundBlurred=(PosY=0.64),bHidden=1)
     ModOptions(12)=(Items=(""),Blurred=(PosY=0.68),BackgroundBlurred=(PosY=0.68),bHidden=1)
     ModOptionLeftArrows(0)=(Blurred=(WidgetTexture=Texture'GUIContent.Menu.CT_ArrowLeft',DrawColor=(B=255,G=255,R=255,A=255),DrawPivot=DP_MiddleMiddle,PosX=0.62625,PosY=0.2,ScaleX=0.5,ScaleY=0.5),Focused=(DrawColor=(B=255,G=255,R=255,A=255),ScaleX=0.65,ScaleY=0.65),bIgnoreController=1,OnSelect="OnModOptionLeft",Pass=2,bHidden=1)
     ModOptionLeftArrows(1)=(Blurred=(PosY=0.24),bHidden=1)
     ModOptionLeftArrows(2)=(Blurred=(PosY=0.28),bHidden=1)
     ModOptionLeftArrows(3)=(Blurred=(PosY=0.32),bHidden=1)
     ModOptionLeftArrows(4)=(Blurred=(PosY=0.36),bHidden=1)
     ModOptionLeftArrows(5)=(Blurred=(PosY=0.4),bHidden=1)
     ModOptionLeftArrows(6)=(Blurred=(PosY=0.44),bHidden=1)
     ModOptionLeftArrows(7)=(Blurred=(PosY=0.48),bHidden=1)
     ModOptionLeftArrows(8)=(Blurred=(PosY=0.52),bHidden=1)
     ModOptionLeftArrows(9)=(Blurred=(PosY=0.56),bHidden=1)
     ModOptionLeftArrows(10)=(Blurred=(PosY=0.6),bHidden=1)
     ModOptionLeftArrows(11)=(Blurred=(PosY=0.64),bHidden=1)
     ModOptionLeftArrows(12)=(Blurred=(PosY=0.68),bHidden=1)
     ModOptionRightArrows(0)=(Blurred=(WidgetTexture=Texture'GUIContent.Menu.CT_ArrowRight',DrawColor=(B=255,G=255,R=255,A=255),DrawPivot=DP_MiddleMiddle,PosX=0.9225,PosY=0.2,ScaleX=0.5,ScaleY=0.5),Focused=(DrawColor=(B=255,G=255,R=255,A=255),ScaleX=0.65,ScaleY=0.65),bIgnoreController=1,OnSelect="OnModOptionRight",Pass=2,bHidden=1)
     ModOptionRightArrows(1)=(Blurred=(PosY=0.24),bHidden=1)
     ModOptionRightArrows(2)=(Blurred=(PosY=0.28),bHidden=1)
     ModOptionRightArrows(3)=(Blurred=(PosY=0.32),bHidden=1)
     ModOptionRightArrows(4)=(Blurred=(PosY=0.36),bHidden=1)
     ModOptionRightArrows(5)=(Blurred=(PosY=0.4),bHidden=1)
     ModOptionRightArrows(6)=(Blurred=(PosY=0.44),bHidden=1)
     ModOptionRightArrows(7)=(Blurred=(PosY=0.48),bHidden=1)
     ModOptionRightArrows(8)=(Blurred=(PosY=0.52),bHidden=1)
     ModOptionRightArrows(9)=(Blurred=(PosY=0.56),bHidden=1)
     ModOptionRightArrows(10)=(Blurred=(PosY=0.6),bHidden=1)
     ModOptionRightArrows(11)=(Blurred=(PosY=0.64),bHidden=1)
     ModOptionRightArrows(12)=(Blurred=(PosY=0.68),bHidden=1)
     RestoreToDefault=(Blurred=(Text="RESTORE DEFAULTS",DrawPivot=DP_MiddleLeft,PosX=0.05375,PosY=0.658333,ScaleX=0.6,ScaleY=0.6),BackgroundBlurred=(DrawPivot=DP_MiddleLeft,PosX=0.04375,PosY=0.658333,ScaleX=0.245,ScaleY=0.04333,ScaleMode=MSCM_FitStretch),OnSelect="RestoreToDefaultSelected",Style="ButtonTextStyle1")
     DefaultConnector=(WidgetTexture=Texture'GUIContent.Menu.CT_ButtonFocus',DrawColor=(B=255,G=255,R=255,A=192),DrawPivot=DP_MiddleLeft,PosX=0.295,PosY=0.688333,ScaleX=0.005,ScaleY=0.02,ScaleMode=MSCM_FitStretch)
     DefaultLine=(WidgetTexture=Texture'GUIContent.Menu.CT_ButtonFocus',DrawColor=(B=255,G=255,R=255,A=192),DrawPivot=DP_MiddleLeft,PosX=0.04375,PosY=0.688333,ScaleX=0.245,ScaleY=0.02,ScaleMode=MSCM_FitStretch)
     Done=(Blurred=(Text="DONE",DrawPivot=DP_MiddleLeft,PosX=0.05375,PosY=0.921666),BackgroundBlurred=(DrawPivot=DP_MiddleLeft,PosX=0.04375,PosY=0.921666,ScaleX=0.245,ScaleY=0.04333),OnSelect="DoneSelected",Style="ButtonTextStyle1")
     Background=(bHidden=1)
}
