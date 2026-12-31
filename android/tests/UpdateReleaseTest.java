package in.nightpocket.beta;
import java.io.IOException;

public final class UpdateReleaseTest {
    static int checks;
    static void require(boolean v,String msg){checks++;if(!v)throw new AssertionError(msg);}
    static String asset(String name,String url){return "{\"name\":\""+name+"\",\"browser_download_url\":\""+url+"\"}";}
    static String android(String tag,String version){String name="NightPocket-"+version+".apk";return asset(name,UpdateRelease.REPO+"download/"+tag+"/"+name);}
    static String release(String tag,boolean draft,String assets){return "{\"draft\":"+draft+",\"prerelease\":true,\"tag_name\":\""+tag+"\",\"html_url\":\""+UpdateRelease.REPO+"tag/"+tag+"\",\"assets\":["+assets+"]}";}
    static UpdateRelease.Result select(String entries)throws IOException{return UpdateRelease.select("["+entries+"]","0.7.1-beta");}
    static void malformed(String value)throws Exception{
        try{UpdateRelease.select(value,"0.7.1-beta");throw new AssertionError("Malformed response accepted");}
        catch(IOException expected){checks++;}
    }
    public static void main(String[] args)throws Exception{
        require(select(release("beta-1",false,android("beta-1","0.7.0-beta")))==null,"old Android filtered");
        require(select(release("beta-2",false,android("beta-2","0.7.1-beta")))==null,"same filtered");
        require(select(release("beta-2",false,android("beta-2","0.7.2-beta"))).version.equals("0.7.2-beta"),"new Android");
        require(select(release("beta-9",false,android("beta-9","0.7.9-beta"))+","+release("beta-10",false,android("beta-10","0.7.10-beta"))).version.equals("0.7.10-beta"),"numeric ordering");
        require(select(release("beta-3",false,android("beta-3","0.7.1-beta.2"))).version.equals("0.7.1-beta.2"),"beta numeric suffix");
        require(select(release("beta-3",false,android("beta-3","0.7.1"))).version.equals("0.7.1"),"stable supersedes beta");
        require(select(release("draft",true,android("draft","9.9.9-beta")))==null,"draft ignored");
        require(select(release("beta-2",false,asset("NightPocket-Windows-9.9.9-beta.1-x64.exe",UpdateRelease.REPO+"download/beta-2/NightPocket-Windows-9.9.9-beta.1-x64.exe")))==null,"wrong platform");
        require(select(release("beta-2",false,asset("NightPocket-Mac-9.9.9.dmg",UpdateRelease.REPO+"download/beta-2/NightPocket-Mac-9.9.9.dmg")))==null,"Mac filtered");
        String name="NightPocket-9.9.9-beta.apk";
        require(select(release("beta-2",false,asset(name,"https://github.com/Other/NightPocket/releases/download/beta-2/"+name)))==null,"wrong repo");
        require(select(release("beta-2",false,asset(name,"https://evil.example/"+name)))==null,"wrong host");
        require(select(release("beta-2",false,asset(name,"http://github.com/Sachin-max-sudo/NightPocket/releases/download/beta-2/"+name)))==null,"non HTTPS");
        require(select(release("beta-2",false,asset(name,UpdateRelease.REPO+"download/beta-2/"+name+"?redirect=evil"))) == null,"query rejected");
        require(select(release("beta-2",false,asset(name,UpdateRelease.REPO+"download/beta-2/NightPocket-0.7.1-beta.apk")))==null,"mismatching name");
        require(select(release("beta-2",false,android("beta-2","9.9.9-beta")).replace(UpdateRelease.REPO+"tag/beta-2","https://evil.example/"))==null,"wrong release page");
        require(select(release("beta-2",false,android("beta-2","9.9.9-beta")).replace("\"draft\":false,",""))==null,"missing draft state rejected");
        require(select(release("../escape",false,android("../escape","9.9.9-beta")))==null,"unsafe tag");
        require(select(release("beta-2",false,android("beta-2","0.7.2-beta")).replace("0.7.2-beta","0.7.2-rc1"))==null,"unknown suffix rejected");
        require(select("")==null,"empty array");
        malformed("{\"message\":\"rate limit\"}");malformed("[{]");malformed("[true,]");malformed("[01]");malformed("[{\"draft\":false,\"draft\":true}]");
        malformed("[".repeat(40)+"]".repeat(40));
        malformed(" ".repeat(UpdateRelease.MAX_BYTES+1));
        String renamed="KeepMoon-0.7.4-beta.apk";
        require(UpdateRelease.select("["+release("keepmoon-beta",false,asset(renamed,UpdateRelease.REPO+"download/keepmoon-beta/"+renamed))+"]","0.7.3-beta").version.equals("0.7.4-beta"),"KeepMoon name accepted on legacy repo");
        require(UpdateRelease.select("["+release("legacy-beta",false,android("legacy-beta","0.7.4-beta"))+"]","0.7.3-beta").version.equals("0.7.4-beta"),"legacy Android name remains accepted");
        require(select(release("beta-2",false,asset("KeepMoon-Windows-9.9.9-beta.exe",UpdateRelease.REPO+"download/beta-2/KeepMoon-Windows-9.9.9-beta.exe")))==null,"renamed wrong platform");
        require(select(release("beta-2",false,asset(renamed,"https://github.com/Other/NightPocket/releases/download/beta-2/"+renamed)))==null,"renamed wrong repo");
        System.out.println("UpdateReleaseTest: "+checks+" checks passed");
    }
}
