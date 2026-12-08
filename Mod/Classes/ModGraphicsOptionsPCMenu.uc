class ModGraphicsOptionsPCMenu extends CTGraphicsOptionsPCMenu;

var() MenuButtonText Mods;

simulated function ModsSelected()
{
	if ( Apply.bHidden == 0 )
		ApplySelected();
	else
		GotoMenuClass("Mod.ModModsMenu");
}

defaultproperties
{
     Mods=(Blurred=(Text="MODS",DrawPivot=DP_MiddleLeft,PosX=0.05375,PosY=0.4),BackgroundBlurred=(DrawPivot=DP_MiddleLeft,PosX=0.04375,PosY=0.4,ScaleX=0.245,ScaleY=0.04333),OnSelect="ModsSelected",Style="ButtonTextStyle1")
}
