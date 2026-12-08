#include "Engine.h"
#include "TestMod.h"

UTestMod* UTestMod::Instance = NULL;

extern "C" DLL_EXPORT void CDECL Init(void)
{
	debugf(NAME_Log, "TestMod: Init Entered");

	UTestMod::Instance = FindObject<UTestMod>(ANY_PACKAGE, "TestModInstance");

	if(!UTestMod::Instance)
	{
		UTestMod::Instance = ConstructObject<UTestMod>(LoadClass<UObject>(NULL, "TestMod.TestMod", NULL, LOAD_NoFail | LOAD_Throw, NULL),
		                                               ANY_PACKAGE,
		                                               FName("TestModInstance"));
		UTestMod::Instance->AddToRoot(); // This object should never be garbage collected
		
		UFunction* InitializeFunction = UTestMod::Instance->FindFunction(FName("InitScript"));
		if (!InitializeFunction)
		{
			appErrorf("TestMod: TestMod.InitScript is unavailable");
			return;
		}

		 UTestMod::Instance->ProcessEvent(InitializeFunction, NULL);
	}
}

