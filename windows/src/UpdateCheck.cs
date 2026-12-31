using System.Globalization;
using System.Text.Json;
using System.Text.RegularExpressions;

namespace NightPocket;

internal sealed class ReleaseVersion : IComparable<ReleaseVersion> {
    static readonly Regex Pattern=new(@"\A(0|[1-9][0-9]{0,8})\.(0|[1-9][0-9]{0,8})\.(0|[1-9][0-9]{0,8})(?:-([0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*))?\z",RegexOptions.CultureInvariant);
    readonly int major,minor,patch;readonly string[] pre;
    internal string Text {get;}
    ReleaseVersion(string text,int a,int b,int c,string[] p){Text=text;major=a;minor=b;patch=c;pre=p;}
    static bool Numeric(string v)=>v.All(c=>c>='0'&&c<='9');
    internal static bool TryParse(string? text,out ReleaseVersion? version){
        version=null;if(text is null||text.Length>100)return false;var m=Pattern.Match(text);if(!m.Success)return false;
        var p=m.Groups[4].Success?m.Groups[4].Value.Split('.'):Array.Empty<string>();
        if(p.Any(x=>x.Length>1&&x[0]=='0'&&Numeric(x)))return false;
        version=new ReleaseVersion(text,int.Parse(m.Groups[1].Value,CultureInfo.InvariantCulture),int.Parse(m.Groups[2].Value,CultureInfo.InvariantCulture),int.Parse(m.Groups[3].Value,CultureInfo.InvariantCulture),p);return true;
    }
    public int CompareTo(ReleaseVersion? other){
        if(other is null)return 1;int n=major.CompareTo(other.major);if(n!=0)return n;n=minor.CompareTo(other.minor);if(n!=0)return n;n=patch.CompareTo(other.patch);if(n!=0)return n;
        if(pre.Length==0||other.pre.Length==0)return pre.Length==other.pre.Length?0:pre.Length==0?1:-1;
        for(int i=0;i<Math.Min(pre.Length,other.pre.Length);i++){
            var x=pre[i];var y=other.pre[i];bool xn=Numeric(x),yn=Numeric(y);
            if(xn&&yn){n=x.Length.CompareTo(y.Length);if(n==0)n=string.CompareOrdinal(x,y);}
            else if(xn!=yn)n=xn?-1:1;else n=string.CompareOrdinal(x,y);
            if(n!=0)return n;
        }
        return pre.Length.CompareTo(other.pre.Length);
    }
}
internal sealed record UpdateRelease(ReleaseVersion Version,Uri ReleasePage,Uri AssetUrl,bool Prerelease);
internal static class UpdateCheck {
    internal const string InstalledVersion="0.2.16-beta.1";
    internal const string ApiUrl="https://api.github.com/repos/Sachin-max-sudo/NightPocket/releases?per_page=10";
    const string RepoUrl="https://github.com/Sachin-max-sudo/NightPocket/releases/";
    const string Prefix="NightPocket-Windows-",Suffix="-x64.exe";
    internal const int MaxBytes=2*1024*1024;
    static readonly Regex TagPattern=new(@"\A[A-Za-z0-9][A-Za-z0-9._-]{0,79}\z",RegexOptions.CultureInvariant);
    static string? StringField(JsonElement e,string name)=>e.ValueKind==JsonValueKind.Object&&e.TryGetProperty(name,out var value)&&value.ValueKind==JsonValueKind.String?value.GetString():null;
    static bool BoolField(JsonElement e,string key,out bool b){b=false;if(e.ValueKind!=JsonValueKind.Object||!e.TryGetProperty(key,out var v)||v.ValueKind is not (JsonValueKind.True or JsonValueKind.False))return false;b=v.GetBoolean();return true;}
    internal static UpdateRelease? ParseLatest(byte[] data){
        if(data.Length>MaxBytes)throw new InvalidDataException("Release response too large.");
        using var doc=JsonDocument.Parse(data,new JsonDocumentOptions{MaxDepth=32});
        if(doc.RootElement.ValueKind!=JsonValueKind.Array||doc.RootElement.GetArrayLength()>10)throw new InvalidDataException("Unexpected release response.");
        UpdateRelease? best=null;
        foreach(var r in doc.RootElement.EnumerateArray()){
            if(!BoolField(r,"draft",out bool draft)||draft||!BoolField(r,"prerelease",out bool prerelease))continue;
            var tag=StringField(r,"tag_name");if(tag is null||!TagPattern.IsMatch(tag))continue;
            var page=RepoUrl+"tag/"+tag;if(!string.Equals(StringField(r,"html_url"),page,StringComparison.Ordinal))continue;
            if(!r.TryGetProperty("assets",out var assets)||assets.ValueKind!=JsonValueKind.Array||assets.GetArrayLength()>100)continue;
            foreach(var a in assets.EnumerateArray()){
                var name=StringField(a,"name");if(name is null||name.Length>150||!name.StartsWith(Prefix,StringComparison.Ordinal)||!name.EndsWith(Suffix,StringComparison.Ordinal))continue;
                if(!ReleaseVersion.TryParse(name[Prefix.Length..^Suffix.Length],out var version)||version is null)continue;
                var expected=RepoUrl+"download/"+tag+"/"+name;if(!string.Equals(StringField(a,"browser_download_url"),expected,StringComparison.Ordinal))continue;
                if(best is null||version.CompareTo(best.Version)>0)best=new(version,new Uri(page),new Uri(expected),prerelease);
            }
        }
        return best;
    }
    internal static bool IsNewer(UpdateRelease r){
        if(!ReleaseVersion.TryParse(InstalledVersion,out var installed))throw new InvalidOperationException("Invalid installed version.");return r.Version.CompareTo(installed)>0;
    }
    internal static async Task<UpdateRelease?> FetchAsync(CancellationToken cancellation=default){
        using var timeout=CancellationTokenSource.CreateLinkedTokenSource(cancellation);timeout.CancelAfter(TimeSpan.FromSeconds(12));var token=timeout.Token;
        using var handler=new HttpClientHandler{AllowAutoRedirect=false,UseCookies=false,UseDefaultCredentials=false};
        using var client=new HttpClient(handler);using var request=new HttpRequestMessage(HttpMethod.Get,ApiUrl);
        request.Headers.UserAgent.ParseAdd("NightPocket-Windows");request.Headers.Accept.ParseAdd("application/vnd.github+json");
        using var response=await client.SendAsync(request,HttpCompletionOption.ResponseHeadersRead,token);
        response.EnsureSuccessStatusCode();
        if(response.Content.Headers.ContentLength is long length&&length>MaxBytes)throw new InvalidDataException("Release response too large.");
        using var stream=await response.Content.ReadAsStreamAsync(token);using var buffer=new MemoryStream();byte[] block=new byte[8192];
        while(true){var read=await stream.ReadAsync(block.AsMemory(),token);if(read==0)break;if(buffer.Length+read>MaxBytes)throw new InvalidDataException("Release response too large.");buffer.Write(block,0,read);}
        return ParseLatest(buffer.ToArray());
    }
}
