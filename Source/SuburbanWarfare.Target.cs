using UnrealBuildTool;
public class SuburbanWarfareTarget : TargetRules
{
    public SuburbanWarfareTarget(TargetInfo Target) : base(Target)
    {
        Type = TargetType.Game;
        DefaultBuildSettings = BuildSettingsVersion.V5;
        IncludeOrderVersion = EngineIncludeOrderVersion.Unreal5_6;
        ExtraModuleNames.Add("SuburbanWarfare");
    }
}
