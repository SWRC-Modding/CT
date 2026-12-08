#include "Mod.h"
#include "Editor.h"
#include "Window.h"
#include "IpDrv.h"
#include "CodeInjection.h"

USWRCFix* USWRCFix::Instance = NULL;
UBOOL USWRCFix::RenderingReady = 0;
static UBOOL NativePluginsInitialized = 0;

static void SetLoadedNativeModNames(const TArray<FString>& NativeMods)
{
	FString SerializedNames;

	for(INT i = 0; i < NativeMods.Num(); ++i)
	{
		if(i > 0)
			SerializedNames += "|";

		SerializedNames += NativeMods[i];
	}

	UStrProperty* Property = FindField<UStrProperty>(USWRCFix::Instance->GetClass(), "LoadedNativeModNames");
	if(!Property)
	{
		debugf(NAME_Error, "SWRCFix LoadedNativeModNames property not found");
		return;
	}

	*reinterpret_cast<FString*>(Property->GetAddress(USWRCFix::Instance, 0)) = SerializedNames;
}

static void InitializeNativePlugins()
{
	if(NativePluginsInitialized)
		return;

	NativePluginsInitialized = 1;

	TArray<FString> LoadedMods;
	LoadedMods.AddItem("Mod");

	if(GConfig)
	{
		FConfigSection* Section = GConfig->GetSectionPrivate("Engine.GameEngine", 0, 0);

		if(Section)
		{
			TArray<FConfigString> Plugins;
			Section->MultiFind("NativePlugins", Plugins);

			for(INT i = 0; i < Plugins.Num(); ++i)
			{
				const FString PackageName = Plugins[i];
				if(PackageName.Len() == 0)
					continue;

				const FString DllName = PackageName + ".dll";
				void* PluginDLL = appGetDllHandle(*DllName);
				if(!PluginDLL)
				{
					debugf(NAME_Warning, "Native plugin %s: failed to load %s", *PackageName, *DllName);
					continue;
				}

				const FString InitName = FString("Init") + PackageName;
				void(CDECL*InitPlugin)(void) = static_cast<void(CDECL*)(void)>(appGetDllExport(PluginDLL, *InitName));
				if(!InitPlugin)
				{
					debugf(NAME_Log, "Native plugin %s has no init", *PackageName);
					continue;
				}

				debugf(NAME_Log, "Initializing native plugin %s", *PackageName);
				InitPlugin();
				LoadedMods.AddUniqueItem(PackageName);
			}
		}
	}

	SetLoadedNativeModNames(LoadedMods);
}

void CDECL InitSWRCFix(void)
{
	USWRCFix::Instance = FindObject<USWRCFix>(ANY_PACKAGE, "SWRCFixInstance");

	if(!USWRCFix::Instance)
	{
		// NOTE: Need to use LoadClass here since the class might not be registered yet if Mod.dll was loaded directly with LoadLibrary
		USWRCFix::Instance = ConstructObject<USWRCFix>(LoadClass<UObject>(NULL, "Mod.SWRCFix", NULL, LOAD_NoFail | LOAD_Throw, NULL),
		                                               ANY_PACKAGE,
		                                               FName("SWRCFixInstance"));
		USWRCFix::Instance->AddToRoot(); // This object should never be garbage collected
		USWRCFix::Instance->Init();
	}

    InitializeNativePlugins();

	USWRCFix::RenderingReady = !GIsEditor;
}

/*
 * Property window crash fix
 */

static bool(__fastcall*OriginalUClassIsDefaultValue)(UObject* Self, DWORD, const FPropertyInstance&) = NULL;

static bool __fastcall UClassIsDefaultValueOverride(UObject* Self, DWORD edx, const FPropertyInstance& PropertyInstance)
{
	for(INT i = 1; i < PropertyInstance.NestedProperties.Num(); ++i)
	{
		if(PropertyInstance.NestedProperties[i].Property->IsA(UStrProperty::StaticClass()))
			return false;
	}

	return OriginalUClassIsDefaultValue(Self, edx, PropertyInstance);
}

/*
 * FPS limit
 */

static FLOAT(__fastcall*OriginalUEngineGetMaxTickRate)(UEngine*, DWORD) = NULL;

static FLOAT __fastcall EngineGetMaxTickRateOverride(UEngine* Self, DWORD Edx)
{
	FLOAT MaxTickRate = OriginalUEngineGetMaxTickRate(Self, Edx);

	// If the engine doesn't set it's own tick rate (i.e. GetMaxTickRate returns 0), we use FpsLimit instead
	return MaxTickRate <= 0.0f ? USWRCFix::Instance->FpsLimit : MaxTickRate;
}

/*
 * Hide reticle when zoomed in and update FOV if necessary
 */

static void(__fastcall*OriginalUEngineDraw)(UEngine*, DWORD, UViewport*, UBOOL, BYTE*, INT*) = NULL;
static INT   PrevViewportWidth = 0;
static INT   PrevViewportHeight = 0;
static INT   PrevAutoFOV = 0;
static FLOAT PrevFOV = 0.0f;
static FLOAT PrevHudArmsFOVFactor = 0.0f;

static void __fastcall EngineDrawOverride(UEngine* Self, DWORD Edx, UViewport* Viewport, UBOOL Blit, BYTE* HitData, INT* HitSize)
{
	// Update field of view
	if(USWRCFix::Instance->AutoFOV && ((Viewport->SizeX != PrevViewportWidth || Viewport->SizeY != PrevViewportHeight) || USWRCFix::Instance->AutoFOV != PrevAutoFOV))
	{
		PrevViewportWidth = Viewport->SizeX;
		PrevViewportHeight = Viewport->SizeY;
		PrevAutoFOV = 1;

		FLOAT FOVScale = static_cast<FLOAT>(Viewport->SizeX) / Viewport->SizeY * 0.75f; // 0.75 is the default 4:3 aspect ratio
		FLOAT FOV = appCeil(appAtan(appTan(USWRCFix::Instance->GetDefaultFOV() * PI / 360.0f) * FOVScale) * 360.0f / PI);

		USWRCFix::Instance->SetFOV(Viewport->Actor, FOV);
	}
	else if(USWRCFix::Instance->FOV != PrevFOV || USWRCFix::Instance->HudArmsFOVFactor != PrevHudArmsFOVFactor)
	{
		PrevFOV = USWRCFix::Instance->FOV;
		PrevHudArmsFOVFactor = USWRCFix::Instance->HudArmsFOVFactor;
		USWRCFix::Instance->SetFOV(Viewport->Actor, USWRCFix::Instance->FOV);
		PrevAutoFOV = 0;
	}

	// Hide reticle when zoomed in
	if(Viewport->Actor && Viewport->Actor->Pawn && Viewport->Actor->Pawn->Weapon)
	{
		AWeapon* Weapon = Viewport->Actor->Pawn->Weapon;

		if(!Weapon->bZoomedUsesNoHUDArms)
		{
			if(Weapon->bWeaponZoom)
				Weapon->Reticle = NULL;
			else if(!Weapon->Reticle)
				Weapon->Reticle = static_cast<AWeapon*>(Weapon->GetClass()->GetDefaultActor())->Reticle;
		}
	}

	OriginalUEngineDraw(Self, Edx, Viewport, Blit, HitData, HitSize);
}


/*
 * UUnrealEdEngine exec hook
 */

static void FlushResources()
{
	// Flush render resources
	if(GEngine->GRenDev)
		GEngine->GRenDev->Flush(NULL);

	// Unload texture data
	foreachobj(UTexture, It)
	{
		for(INT i = 0; i < It->Mips.Num(); ++i)
			It->Mips[i].DataArray.Unload();
	}
}

static UBOOL(__fastcall*OriginalUUnrealEdEngineExec)(UEngine*, DWORD, const TCHAR*, FOutputDevice&) = NULL;

static UBOOL __fastcall UnrealEdEngineExecOverride(UEngine* Self, DWORD Edx, const TCHAR* Cmd, FOutputDevice& Ar)
{
	const TCHAR* TempCmd = Cmd;

	if(ParseCommand(&Cmd, "FLUSHRESOURCES"))
	{
		FlushResources();

		return 1;
	}
	else if(ParseCommand(&TempCmd, "CAMERA"))
	{
		if(ParseCommand(&TempCmd, "UPDATE"))
		{
			FString TempString;

			if(Parse(TempCmd, "NAME=", TempString) && TempString == "TextureBrowser")
			{
				if(Parse(TempCmd, "PACKAGE=", TempString) && TempString == "")
				{
					if(!GConfig->GetFString("ModEd", "DefaultTextureBrowserPackage", TempString, "UnrealEd.ini"))
					{
						TempString = "Engine";
						GConfig->SetString("ModEd", "DefaultTextureBrowserPackage", *TempString, "UnrealEd.ini");
					}

					OriginalUUnrealEdEngineExec(Self, Edx, *("CAMERA UPDATE FLAGS=1073742464 MISC2=0 REN=17 NAME=TextureBrowser PACKAGE=\"" + TempString + "\" GROUP=\"(All)\""), Ar);
					FlushResources();
					USWRCFix::RenderingReady = 1;

					return 1;
				}
			}
		}
	}
	else if(ParseCommand(&TempCmd, "ENDTASK"))
	{
		// Fixes the progress indicator that won't disappear sometimes in the editor when compiling scripts.
		// No guarantee this doesn't break anything else...
		INT* TaskCount     = reinterpret_cast<INT*>(GWarn) + 3;
		INT  PrevTaskCount = *TaskCount;
		while(*TaskCount > 0)
		{
			GWarn->EndSlowTask();

			if(*TaskCount == PrevTaskCount)
				break; // TaskCount does not change when calling EndSlowTask. This means that a custom FFeedbackContext is used or something else is broken so just stop.
		}

		return 1;
	}
	else if(appStrnicmp(Cmd, "CLASS NEW", 9) == 0) // Add a script to newly created classes, fixing the "no script to edit" error.
	{
		TCHAR ClassName[NAME_SIZE];

		if(Parse(Cmd, "NAME=", ClassName, NAME_SIZE))
		{
			UClass* Class = NULL;

			if(!FindObject<UClass>(ANY_PACKAGE, ClassName))
			{
				if(OriginalUUnrealEdEngineExec(Self, Edx, Cmd, Ar))
				{
					UClass* Parent = NULL;
					TCHAR PackageName[NAME_SIZE];

					if(ParseObject<UClass>(Cmd, "PARENT=", Parent, ANY_PACKAGE) &&
						 Parse(Cmd, "PACKAGE=", PackageName, NAME_SIZE))
					{
						UPackage* Package = UObject::CreatePackage(NULL, PackageName);
						Class = FindObject<UClass>(Package, ClassName, 1);

						if(Class && !Class->ScriptText)
						{
							debugf("Creating editable script for %s", ClassName);
							Class->ScriptText = new(Class->GetOuter(), ClassName, RF_NotForClient | RF_NotForServer) UTextBuffer;
						}
					}

					return 1;
				}
			}
			else
			{
				appMsgf(3, "A class with that name already exists");
				return 1;
			}
		}
	}

	return OriginalUUnrealEdEngineExec(Self, Edx, Cmd, Ar);
}

/*
 * Fix initialization
 */

void __fastcall VerifyWindowPosition(WWindow* Self, DWORD Edx)
{
	if(!Self->hWnd)
		return;

	RECT WindowRect;

	if(GetWindowRect(Self->hWnd, &WindowRect))
	{
		HMONITOR    Monitor     = MonitorFromRect(&WindowRect, MONITOR_DEFAULTTONEAREST);
		MONITORINFO MonitorInfo = {sizeof(MONITORINFO)};

		if(Monitor && GetMonitorInfoA(Monitor, &MonitorInfo))
		{
			const int MinimumVisible = GetSystemMetrics(SM_CYSIZE) + GetSystemMetrics(SM_CYEDGE) * 2;
			const RECT& MonitorRect  = MonitorInfo.rcWork;

			if(WindowRect.left > MonitorRect.right - MinimumVisible * 2)
				WindowRect.left = MonitorRect.right - MinimumVisible * 2;
			else if(WindowRect.right < MonitorRect.left)
				WindowRect.left = MonitorRect.left;

			if(WindowRect.top > MonitorRect.bottom - MinimumVisible)
				WindowRect.top = MonitorRect.bottom - MinimumVisible;
			else if(WindowRect.top < MonitorRect.top)
				WindowRect.top = MonitorRect.top;

			SetWindowPos(Self->hWnd, HWND_TOP, WindowRect.left, WindowRect.top, WindowRect.right, WindowRect.bottom, SWP_NOSENDCHANGING | SWP_NOZORDER | SWP_NOSIZE);
		}
		else
		{
			debugf("Failed to get monitor info");
		}
	}
	else
	{
		debugf("Failed to get window rect");
	}
}

static LRESULT CALLBACK ViewportMouseHookProc(int Code, WPARAM wParam, LPARAM lParam)
{
	static bool IgnoreNextMouseMove = false;

	if(Code == HC_ACTION)
	{
		switch(wParam)
		{
		case WM_LBUTTONDOWN:
		case WM_RBUTTONDOWN:
		case WM_MBUTTONDOWN:
			IgnoreNextMouseMove = true;
			break;
		case WM_MOUSEMOVE:
			if(IgnoreNextMouseMove)
			{
				IgnoreNextMouseMove = false;
				return 1;
			}
			break;
		}
	}

	return CallNextHookEx(NULL, Code, wParam, lParam);
}

void ImportPropertyOverrides()
{
	guardFunc;

	TArray<FString> Files = GFileManager->FindFiles("PropertyOverrides\\*.txt", 1, 0);
	FString FileContent;
	FileContent.GetCharArray().SetNoShrink(true);

	// HACK: ImportProperties needs GEditor to be set. It only uses it for UEditorEngine::bBootstrapping so a zero object is ok to use.
	DWORD EditorEngineDummy[sizeof(UEditorEngine) / sizeof(DWORD)];

	if(!GEditor)
	{
		appMemzero(EditorEngineDummy, sizeof(EditorEngineDummy));
		GEditor = reinterpret_cast<UEditorEngine*>(EditorEngineDummy);
	}

	for(TArray<FString>::TIterator It(Files); It; ++It)
	{
		FFilename FileName  = FStringTemp("PropertyOverrides") * *It;

		if(!appLoadFileToString(FileContent, *FileName))
		{
			debugf(NAME_Warning, "Failed to load property override file %s", *FileName);
			continue;
		}

		FString ClassName = FileName.GetBaseFilename();
		UClass* Class     = LoadClass<UObject>(NULL, *ClassName, NULL, 0, NULL);

		if(Class)
		{
			debugf("Importing property overrides for %s", *ClassName);
			ImportProperties(Class, Class->GetDefaults(), NULL, *FileContent, Class->GetOuter(), GWarn, 0);
		}
	}

	if((void*)GEditor == (void*)EditorEngineDummy)
		GEditor = NULL;

	unguard;
}

static FStringTemp MakeRelativeGameDataPath(const FString& Path)
{
	const TCHAR* BaseDir    = appBaseDir();
	INT          BaseDirLen = appStrlen(BaseDir);

	// Remove the system directory from the path so the base dir points to GameData

	while(BaseDirLen > 0 && (BaseDir[BaseDirLen - 1] == '\\' || BaseDir[BaseDirLen - 1] == '/'))
		--BaseDirLen;

	if(BaseDirLen > 6 && appStrnicmp(BaseDir + BaseDirLen - 6, "System", 6) == 0)
	{
		BaseDirLen -= 6;

		// Make relative only if path starts with BaseDir
		if(Path.Len() > BaseDirLen && appStrnicmp(*Path, BaseDir, BaseDirLen) == 0)
			return FStringTemp("..") * Path.Right(Path.Len() - BaseDirLen);
	}

	return Path;
}

static void(__fastcall*OriginalFConfigCacheSetString)(FConfigCache*, DWORD, const TCHAR*, const TCHAR*, const TCHAR*, const TCHAR*) = NULL;

static void __fastcall FConfigCacheSetStringOverride(FConfigCache* Self,
                                          DWORD Edx,
                                          const TCHAR* Section,
                                          const TCHAR* Key,
                                          const TCHAR* Value,
                                          const TCHAR* Filename)
{
	FString TempPath;

	if(Filename && appStricmp(Filename, "UnrealEd.ini") == 0 &&
	   appStricmp(Section, "MRU") != 0 &&
	   appStrnicmp(Key, "MRUItem", 7) == 0)
	{
		TempPath = MakeRelativeGameDataPath(Value);
		Value    = *TempPath;
	}

	OriginalFConfigCacheSetString(Self, Edx, Section, Key, Value, Filename);
}

static void(__fastcall*OriginalFConfigCacheFlush)(FConfigCache*, DWORD, UBOOL, const TCHAR*, const TCHAR*) = NULL;

static void __fastcall FConfigCacheFlushOverride(FConfigCache* Self, DWORD Edx, UBOOL Read, const TCHAR* Filename, const TCHAR* Section)
{
	for(INT i = 0; i < 8; ++i)
	{
		FString Key = FString::Printf("MRUItem%i", i);
		FString MRUItem;

		if(Self->GetFString("MRU", *Key, MRUItem, "UnrealEd.ini"))
		{
			if(MRUItem.Len() > 0)
			{
				MRUItem = MakeRelativeGameDataPath(MRUItem);
				Self->SetString("MRU", *Key, *MRUItem, "UnrealEd.ini");
			}
		}
	}

	OriginalFConfigCacheFlush(Self, Edx, Read, Filename, Section);
}

static void(__fastcall*OriginalUUnrealEdEngineTick)(UEditorEngine*, DWORD, FLOAT) = NULL;

/*
 * Override for UEditorEngine::Tick used to do initial setup because the engine is fully loaded when it is called for the first time.
 */
static void __fastcall UnrealEdEngineTickOverride(UEditorEngine* Self, DWORD Edx, FLOAT DeltaTime)
{
	OriginalUUnrealEdEngineTick(Self, Edx, DeltaTime);

	if(USWRCFix::Instance->EditorLoadMRUOnStart)
	{
		FString MapPath;

		if(GConfig->GetFString("MRU", "MRUItem0", MapPath, "UnrealEd.ini") && GFileManager->FileSize(*MapPath) > 0)
		{
			/*
			 * HACK:
			 * Opening the map using the command MAP LOAD FILE=... works but it does not set the global map name.
			 * The map will be treated as "Untitled" and you'll always have to manually select the file to save to.
			 * This is circumvented by calling the command on the editor window itself.
			 * 20001 is the id for the MRU1 command.
			 */
			(*reinterpret_cast<WWindow**>(0x10FE39D4))->OnCommand(20001);
		}
	}

	// Restore original tick function now that the initial setup is done.
	PatchVTable(Self, 32, OriginalUUnrealEdEngineTick);
}

/*
 * USWRCFix::Init
 */

static void SetPlatformInfo()
{
	GBuildLabel = "SWRCFix build date: " __DATE__ ", " __TIME__;

	/*
	 * appPlatformInit has a bug where it doesn't set the CPU name properly.
	 * It only writes ' with xxxMB RAM' but strips the preceeding name.
	 * Here, we use cpuid to get the actual name of the CPU.
	 * This is only relevant for crash report info.
	 */
	if(GMachineCPU.Left(5) == " with")
	{
		DWORD ABCD[4]       = {0};
		char  CPUString[49] = {0};

		DoCPUID(0x80000000, &ABCD[0], &ABCD[1], &ABCD[2], &ABCD[3]);

		if(ABCD[0] >= 0x80000004)
		{
			for(DWORD i = 0; i < 3; i++)
			{
				DoCPUID(0x80000002 + i, &ABCD[0], &ABCD[1], &ABCD[2], &ABCD[3]);
				appMemcpy(CPUString + i * 16, ABCD, 16);
			}

			GMachineCPU = FString::Printf("%s @ %i MHz %s", *FStringTemp(CPUString).Trimmed(), appRound(0.000001 / GSecondsPerCycle), *GMachineCPU);
		}
	}
}

void USWRCFix::Init()
{
	guardFunc;

	SetPlatformInfo();
	ImportPropertyOverrides();
	debugf("Applying common fixes");

	/*
	 * Fix 1:
	 * Expanding a struct that contains a string property in an object property window causes a crash while the editor is checking for modified values
	 * in order to highlight them.
	 * This is fixed here by simply checking if there is a nested string property and not calling the original code if there is.
	 * As a downside this causes the string property to be drawn as bold text even though it may have not been modified but this shouldn't be a big deal
	 * since that case is rather rare anyway.
	 */
	OriginalUClassIsDefaultValue = static_cast<bool(__fastcall*)(UObject*, DWORD, const FPropertyInstance&)>(PatchVTable(UClass::StaticClass(), 29, UClassIsDefaultValueOverride));

	/*
	 * Fix 2:
	 * It is not possible to have the UnrealEd window on a secondary monitor. It will always move back to the main monitor as soon as the mouse is clicked.
	 * In addition, the window is offset by a couple pixels both horizontally and vertically if maximized.
	 * This is caused by the "WWindow::VerifyPosition" function whose purpose it is to make sure the window is visible in case it is somewhere off-screen.
	 * But due to its broken behavior it is rather annoying.
	 * The fix is to patch the function to simply return immediatly so it does not change the window position.
	 */
	if(DisableWindowPositionVerification)
	{
		HMODULE WindowModule = GetModuleHandleA("Window.dll");

		if(WindowModule)
		{
			void* FuncAddress = GetProcAddress(WindowModule, "?VerifyPosition@WWindow@@QAEXXZ");

			if(FuncAddress)
				RedirectFunction(FuncAddress, VerifyWindowPosition);
		}
	}

	const bool IsUnrealEd = GetProcAddress(GetModuleHandleA(NULL), "autoclassUUnrealEdEngine") != NULL;

	if(!IsUnrealEd) // Game specific fixes
	{
		debugf("Applying game fixes");
		/*
		 * Fix 3:
		 * VSync doesn't seem to work for most people with the d3d8 renderer. A very high frame rate causes the mouse pointer in the menu to be super
		 * fast and the helmet shake caused by explosions is way stronger as well.
		 * The engine has a mechanism to limit the fps to a specific value that is returned from UGameEngine::GetMaxTickRate.
		 * However, this is always zero, meaning no limit.
		 * This fix patches the vtable of UGameEngine so it returns a custom value specified in the config.
		 */
		OriginalUEngineGetMaxTickRate = PatchDllClassVTable("Engine.dll", "UGameEngine", "UObject", 49, EngineGetMaxTickRateOverride);

		/*
		 * Fix 4:
		 * By default RC only has a fixed set of screen resolutions.
		 * To support any available resolution, EnumDisplaySettings is used and a list of supported resolutions is created and written to the config file.
		 */
		DEVMODE dm = {{0}};

		dm.dmSize = sizeof(dm);

		TArray<DWORD> AvailableResolutions;

		for(int i = 0; EnumDisplaySettingsA(NULL, i, &dm) != 0; ++i)
			AvailableResolutions.AddUniqueItem(MAKELONG(dm.dmPelsWidth, dm.dmPelsHeight));

		if(AvailableResolutions.Num() > 1)
		{
			Sort(AvailableResolutions.GetData(), AvailableResolutions.Num());

			FString ResolutionList = "(";

			for(int i = 0; i < AvailableResolutions.Num() - 1; ++i)
				ResolutionList += FString::Printf("\"%ix%i\",", LOWORD(AvailableResolutions[i]), HIWORD(AvailableResolutions[i]));

			ResolutionList += FString::Printf("\"%ix%i\")", LOWORD(AvailableResolutions.Last()), HIWORD(AvailableResolutions.Last()));

			GConfig->SetString("CTGraphicsOptionsPCMenu",
												 "Options[2].Items",
												 *ResolutionList,
												 *(FString("XInterfaceCTMenus.") + UObject::GetLanguage()));
		}

		/*
		 * Fix 5:
		 * This mods FOV options revealed an issue with how the game draws the weapon's reticles. It basically checks if the current FOV is lower than the default one
		 * and only then draws the reticle. This way it is hidden when zoomed in. However if you set a very high custom FOV, this check will always fail and the reticle is always drawn.
		 * To fix it, we hook the UEngine::Draw function and set the current weapon's reticle property to NULL if zoomed in which causes it to be hidden.
		 * Here we also calculate the current FOV based on the aspect ratio.
		 */
		OriginalUEngineDraw = PatchDllClassVTable("Engine.dll", "UGameEngine", "UObject", 41, EngineDrawOverride);

		/*
		 * Fix 6:
		 * The GameSpy master server is not available anymore so an option is added to provide an alternate master server address in the config.
		 */
		SetDefaultMasterServerAddress();
	}
	else // Editor specific fixes
	{
		debugf("Applying editor fixes");

		/*
		 * Fix 7:
		 * The editor loads all textures at startup which can consume a significant amount of memory.
		 * It does so because initially there is no package selected for the texture browser and thus all textures are shown.
		 * This is fixed by overriding the Exec function and checking for the command that intiializes the texture browser and providing a single package to be initially loaded.
		 * Additionally, a new command is added that alluws manually flushing resources if memory usage gets too high.
		 */
		OriginalUUnrealEdEngineExec = PatchDllClassVTable(*(FString(appPackage()) + ".exe"), "UUnrealEdEngine", "FExec", 0, UnrealEdEngineExecOverride);

		/*
		 * Fix 8:
		 * When clicking the mouse button to move the camera or to select an object it can happen that the camera immediately moves or rotates.
		 * This happens when the mouse was moved a bit before clicking a button and is very irritating especially when the camera moves a large amount.
		 * The fix is to ignore the next mouse move event after a button was clicked.
		 */
		SetWindowsHookExA(WH_MOUSE, ViewportMouseHookProc, NULL, GetCurrentThreadId());

		if(GConfig)
		{
			/*
			 * Make MRU paths in the file menu item relative to the editor to make the entire directory relocatable without breaking the paths.
			 */
			OriginalFConfigCacheSetString = PatchVTable(GConfig, 12, FConfigCacheSetStringOverride);
			OriginalFConfigCacheFlush     = PatchVTable(GConfig, 13, FConfigCacheFlushOverride);
			OriginalUUnrealEdEngineTick   = PatchDllClassVTable(*(FString(appPackage()) + ".exe"), "UUnrealEdEngine", "UObject", 32, UnrealEdEngineTickOverride);

			// Set render devices for the viewports

			for(INT i = 0; i < 8; ++i)
				GConfig->SetString(*FString::Printf("U2Viewport%i", i), "Device", "Mod.ModRenderDevice", "UnrealEd.ini");

			GConfig->SetString("Texture Browser",         "Device",       "Mod.ModRenderDevice", "UnrealEd.ini");
			GConfig->SetString("Static Mesh Browser",     "Device",       "Mod.ModRenderDevice", "UnrealEd.ini");
			GConfig->SetString("Particle System Browser", "Device",       "Mod.ModRenderDevice", "UnrealEd.ini");
			GConfig->SetString("Engine.Engine",           "RenderDevice", "Mod.ModRenderDevice", "System.ini");
		}
	}

	// Initialize the UnrealScript part of the fix
	InitScript();
	unguard;
}
