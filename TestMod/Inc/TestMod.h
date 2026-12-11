#pragma once

#include "Engine.h"

#ifndef TESTMOD_API
#ifdef TESTMOD_EXPORTS
#define TESTMOD_API DLL_EXPORT
#else
#define TESTMOD_API DLL_IMPORT
LINK_LIB(TestMod)
#endif
#endif

#include "TestModClasses.h"

extern "C" TESTMOD_API void CDECL Init(void);
