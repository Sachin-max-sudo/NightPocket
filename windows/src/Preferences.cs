using System.Text.Json;
namespace NightPocket;
internal sealed record Preferences {
    public int Minutes {get;init;}=15;
    public int Opacity {get;init;}=100;
    public bool KeepAwake {get;init;}=true;
    public bool Hindi {get;init;}
    public bool Manual {get;init;}
    public uint ExitModifiers {get;init;}=ShortcutChoice.Default.Modifiers;
    public uint ExitKey {get;init;}=ShortcutChoice.Default.Key;
    public bool AllDisplays {get;init;}=true;
    public int MonitorIndex {get;init;}=0;
    static string FilePath=>Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"NightPocketWindowsBeta","settings.json");
    internal static Preferences Read(){
        try{
            if(!File.Exists(FilePath)||new FileInfo(FilePath).Length>8192)return new();
            return JsonSerializer.Deserialize<Preferences>(File.ReadAllText(FilePath))??new();
        }catch{return new();}
    }
    internal void Write(){
        try{Directory.CreateDirectory(Path.GetDirectoryName(FilePath)!);File.WriteAllText(FilePath+".tmp",JsonSerializer.Serialize(this));File.Move(FilePath+".tmp",FilePath,true);}
        catch{/* The shield can still operate without persisted preferences. */}
    }
}
