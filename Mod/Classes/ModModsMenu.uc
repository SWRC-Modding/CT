class ModModsMenu extends MenuTemplateTitled;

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
var() MenuText SelectedModLabel;
var() MenuText PlaceholderText;
var() MenuButtonText RestoreToDefault;
var() MenuSprite DefaultConnector;
var() MenuSprite DefaultLine;
var() MenuButtonText Done;

var SWRCFix SWRCFix;
var transient ModSettingsMenuBase ActiveSettingsPanel;

simulated function Init(string Args)
{
	Super.Init(Args);

	SWRCFix = SWRCFix(FindObject("Transient.SWRCFixInstance", class'SWRCFix'));
	if(SWRCFix == None)
	{
		Warn("SWRCFix OBJECT NOT FOUND");
		ModSelector.Items.Length = 0;
		SelectedModLabel.Text = "";
		PlaceholderText.Text = "MOD LIST UNAVAILABLE";
		SetRestoreDefaultsEnabled(false);
		return;
	}

	RefreshModList();
}

simulated event DrawMenu(Canvas C, bool HasFocus)
{
	Super.DrawMenu(C, HasFocus);

	if(ActiveSettingsPanel != None)
		ActiveSettingsPanel.DrawMenu(C, false);
}

simulated function DestroyMenu()
{
	DestroyActiveSettingsPanel();
	Super.DestroyMenu();
}

simulated function RefreshModList()
{
	local string ModNames;
	local string ModName;
	local int SeparatorIndex;

	ModSelector.Items.Length = 0;
	ModNames = SWRCFix.LoadedNativeModNames;

	while(Len(ModNames) > 0)
	{
		SeparatorIndex = InStr(ModNames, "|");
		if(SeparatorIndex >= 0)
		{
			ModName = Left(ModNames, SeparatorIndex);
			ModNames = Mid(ModNames, SeparatorIndex + 1);
		}
		else
		{
			ModName = ModNames;
			ModNames = "";
		}

		if(ModName != "" && !(ModName ~= "Mod"))
			ModSelector.Items[ModSelector.Items.Length] = ModName;
	}

	if(ModSelector.Items.Length == 0)
	{
		DestroyActiveSettingsPanel();
		SelectedModLabel.Text = "";
		PlaceholderText.Text = "NO NATIVE MODS ARE LOADED";
		PlaceholderText.bHidden = 0;
		SetRestoreDefaultsEnabled(false);
		return;
	}

	ModSelector.Current = 0;
	RefreshSelectedMod();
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
	RefreshSelectedMod();
}

simulated function RefreshSelectedMod()
{
	local string ModName;
	local class<ModSettingsMenuBase> SettingsMenuClass;

	DestroyActiveSettingsPanel();
	ModName = ModSelector.Items[ModSelector.Current];
	SelectedModLabel.Text = ModName;
	PlaceholderText.bHidden = 0;
	SettingsMenuClass = SWRCFix.GetModSettingsMenuClass(ModName);

	if(SettingsMenuClass != None)
	{
		ActiveSettingsPanel = Spawn(SettingsMenuClass, Owner);
		if(ActiveSettingsPanel == None)
		{
			Warn("Unable to create settings panel for" @ ModName);
			PlaceholderText.Text = "SETTINGS PANEL COULD NOT BE CREATED";
			SetRestoreDefaultsEnabled(false);
			return;
		}

		ActiveSettingsPanel.Init(ModName);
		PlaceholderText.bHidden = 1;
		SetRestoreDefaultsEnabled(false);
	}
	else
	{
		PlaceholderText.Text = "NO OPTIONS AVAILABLE";
		SetRestoreDefaultsEnabled(false);
	}
}

simulated function DestroyActiveSettingsPanel()
{
	if(ActiveSettingsPanel != None)
	{
		ActiveSettingsPanel.Destroy();
		ActiveSettingsPanel = None;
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
	if(RestoreToDefault.bDisabled != 0)
		SWRCFix.RestoreModDefaults(GetPlayerOwner());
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
     SelectedModLabel=(MenuFont=Font'OrbitFonts.OrbitBold15',Text="",DrawPivot=DP_MiddleLeft,PosX=0.34,PosY=0.2,ScaleX=0.8,ScaleY=0.8,Style="LabelText")
     PlaceholderText=(MenuFont=Font'OrbitFonts.OrbitBold15',Text="NO OPTIONS AVAILABLE",DrawPivot=DP_MiddleLeft,PosX=0.34,PosY=0.26,ScaleX=0.8,ScaleY=0.8,Style="LabelText")
     RestoreToDefault=(Blurred=(Text="RESTORE DEFAULTS",DrawPivot=DP_MiddleLeft,PosX=0.05375,PosY=0.658333,ScaleX=0.6,ScaleY=0.6),BackgroundBlurred=(DrawPivot=DP_MiddleLeft,PosX=0.04375,PosY=0.658333,ScaleX=0.245,ScaleY=0.04333,ScaleMode=MSCM_FitStretch),OnSelect="RestoreToDefaultSelected",Style="ButtonTextStyle1")
     DefaultConnector=(WidgetTexture=Texture'GUIContent.Menu.CT_ButtonFocus',DrawColor=(B=255,G=255,R=255,A=192),DrawPivot=DP_MiddleLeft,PosX=0.295,PosY=0.688333,ScaleX=0.005,ScaleY=0.02,ScaleMode=MSCM_FitStretch)
     DefaultLine=(WidgetTexture=Texture'GUIContent.Menu.CT_ButtonFocus',DrawColor=(B=255,G=255,R=255,A=192),DrawPivot=DP_MiddleLeft,PosX=0.04375,PosY=0.688333,ScaleX=0.245,ScaleY=0.02,ScaleMode=MSCM_FitStretch)
     Done=(Blurred=(Text="DONE",DrawPivot=DP_MiddleLeft,PosX=0.05375,PosY=0.921666),BackgroundBlurred=(DrawPivot=DP_MiddleLeft,PosX=0.04375,PosY=0.921666,ScaleX=0.245,ScaleY=0.04333),OnSelect="DoneSelected",Style="ButtonTextStyle1")
     Background=(bHidden=1)
}
