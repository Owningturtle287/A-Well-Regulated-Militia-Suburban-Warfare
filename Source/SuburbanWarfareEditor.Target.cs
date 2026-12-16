using UnrealBuildTool;
public class SuburbanWarfareEditorTarget : TargetRules
{
    public SuburbanWarfareEditorTarget(TargetInfo Target) : base(Target)
    {
        Type = TargetType.Editor;
        DefaultBuildSettings = BuildSettingsVersion.V5;
        IncludeOrderVersion = EngineIncludeOrderVersion.Unreal5_6;
        ExtraModuleNames.Add("SuburbanWarfare");
    }
}
