class TestMod extends Object config(user) native transient;

var() config float   Option1;
var() config bool   Option2;

event InitScript()
{
	Log("TestMod InitScript called");
}

cpptext
{
    static UTestMod* Instance;
}