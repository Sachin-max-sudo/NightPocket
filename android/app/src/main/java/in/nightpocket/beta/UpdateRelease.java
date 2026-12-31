package in.nightpocket.beta;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import javax.net.ssl.HttpsURLConnection;

/** Manual check only; strictly select public Android assets belonging to our own repository. */
final class UpdateRelease {
    static final String API="https://api.github.com/repos/Sachin-max-sudo/NightPocket/releases?per_page=10";
    static final String REPO="https://github.com/Sachin-max-sudo/NightPocket/releases/";
    static final String NEW_API="https://api.github.com/repos/Sachin-max-sudo/KeepMoon/releases?per_page=10";
    static final String NEW_REPO="https://github.com/Sachin-max-sudo/KeepMoon/releases/";
    enum Repository {
        CURRENT(NEW_API,NEW_REPO), LEGACY(API,REPO);
        final String api,web;
        Repository(String api,String web){this.api=api;this.web=web;}
    }
    static final class Response {
        final int status;
        final String json;
        Response(int status,String json){this.status=status;this.json=json;}
    }
    interface Fetcher {Response fetch(Repository repo) throws IOException;}
    static final int MAX_BYTES=2*1024*1024;
    private static final Pattern ASSET=Pattern.compile("^(?:NightPocket|KeepMoon)-([0-9]{1,5}\\.[0-9]{1,5}\\.[0-9]{1,5}(?:-beta(?:\\.[0-9]{1,5})?)?)\\.apk$");
    private static final Pattern VERSION=Pattern.compile("^([0-9]{1,5})\\.([0-9]{1,5})\\.([0-9]{1,5})(?:-beta(?:\\.([0-9]{1,5}))?)?$");
    private static final Pattern TAG=Pattern.compile("^[A-Za-z0-9][A-Za-z0-9._-]{0,79}$");
    static final class Version implements Comparable<Version> {
        final int major,minor,patch,beta;
        Version(int a,int b,int c,int d){major=a;minor=b;patch=c;beta=d;}
        static Version parse(String s){
            if(s==null)return null;
            Matcher m=VERSION.matcher(s);
            if(!m.matches())return null;
            return new Version(Integer.parseInt(m.group(1)),Integer.parseInt(m.group(2)),
                Integer.parseInt(m.group(3)),s.contains("-beta")?(m.group(4)==null?0:Integer.parseInt(m.group(4))):Integer.MAX_VALUE);
        }
        @Override public int compareTo(Version o){
            if(major!=o.major)return Integer.compare(major,o.major);
            if(minor!=o.minor)return Integer.compare(minor,o.minor);
            if(patch!=o.patch)return Integer.compare(patch,o.patch);
            return Integer.compare(beta,o.beta);
        }
    }
    static final class Result {
        final String version,releaseUrl,downloadUrl;
        final boolean prerelease;
        Result(String v,String r,String d,boolean pre){version=v;releaseUrl=r;downloadUrl=d;prerelease=pre;}
    }
    @SuppressWarnings("unchecked")
    static Result select(String json,String installed) throws IOException {
        if(json==null||json.length()>MAX_BYTES)throw new IOException("Response too large");
        Version current=Version.parse(installed);
        if(current==null)throw new IOException("Unsupported local version");
        Object root=new Json(json).parse();
        if(!(root instanceof List))throw new IOException("Unexpected response");
        Result best=null;Version bestVersion=null;
        for(Object item:(List<?>)root){
            if(!(item instanceof Map))continue;
            Map<?,?> release=(Map<?,?>)item;
            if(!Boolean.FALSE.equals(release.get("draft")))continue;
            Object tagObj=release.get("tag_name");
            if(!(tagObj instanceof String)||!TAG.matcher((String)tagObj).matches())continue;
            String tag=(String)tagObj;
            if(tag.contains(".."))continue;
            String page=null,web=null;
            for(Repository repo:Repository.values()){
                String expected=repo.web+"tag/"+tag;
                if(expected.equals(release.get("html_url"))){page=expected;web=repo.web;break;}
            }
            if(page==null)continue;
            Object assets=release.get("assets");
            if(!(assets instanceof List))continue;
            Object pre=release.get("prerelease");
            if(!(pre instanceof Boolean))continue;
            for(Object a:(List<?>)assets){
                if(!(a instanceof Map))continue;
                Map<?,?> asset=(Map<?,?>)a;
                Object nameObj=asset.get("name");
                if(!(nameObj instanceof String))continue;
                String name=(String)nameObj;
                Matcher m=ASSET.matcher(name);
                if(!m.matches())continue;
                String value=m.group(1);
                Version candidate=Version.parse(value);
                String download=web+"download/"+tag+"/"+name;
                if(candidate==null||candidate.compareTo(current)<=0||!download.equals(asset.get("browser_download_url")))continue;
                if(bestVersion==null||candidate.compareTo(bestVersion)>0){
                    bestVersion=candidate;best=new Result(value,page,download,Boolean.TRUE.equals(pre));
                }
            }
        }
        return best;
    }
    static Result check(String installed) throws IOException {
        long deadline=System.nanoTime()+15_000_000_000L;
        return check(installed,repo->fetch(repo,deadline));
    }
    static Result check(String installed,Fetcher fetcher) throws IOException {
        // Before the public rename the new path returns 404. Never follow redirects,
        // accept an arbitrary Location header, or fall back on other HTTP/network errors.
        Response response=fetcher.fetch(Repository.CURRENT);
        if(response.status==404)response=fetcher.fetch(Repository.LEGACY);
        if(response.status!=200)throw new IOException("GitHub unavailable");
        return select(response.json,installed);
    }
    private static Response fetch(Repository repo,long deadline) throws IOException {
        if(Thread.currentThread().isInterrupted()||System.nanoTime()>deadline)throw new IOException("Check timed out");
        HttpsURLConnection connection=(HttpsURLConnection)new URL(repo.api).openConnection();
        connection.setInstanceFollowRedirects(false);
        connection.setRequestMethod("GET");
        int remaining=(int)Math.max(1,Math.min(7000,(deadline-System.nanoTime())/1_000_000L));
        connection.setConnectTimeout(remaining);connection.setReadTimeout(remaining);
        connection.setUseCaches(false);
        // Fixed product-only identifier; no account, device ID, installed version, cookies or other data sent.
        connection.setRequestProperty("User-Agent","KeepMoon-Manual-Update");
        connection.setRequestProperty("Accept","application/vnd.github+json");
        connection.setRequestProperty("X-GitHub-Api-Version","2022-11-28");
        try{
            int status=connection.getResponseCode();
            if(status!=200)return new Response(status,null);
            int length=connection.getContentLength();
            if(length>MAX_BYTES)throw new IOException("Response too large");
            try(InputStream stream=connection.getInputStream();ByteArrayOutputStream bytes=new ByteArrayOutputStream()){
                byte[] chunk=new byte[8192];
                for(int n;(n=stream.read(chunk))!=-1;){
                    if(Thread.currentThread().isInterrupted()||System.nanoTime()>deadline)throw new IOException("Check timed out");
                    if(n>MAX_BYTES-bytes.size())throw new IOException("Response too large");
                    bytes.write(chunk,0,n);
                }
                return new Response(status,bytes.toString(StandardCharsets.UTF_8.name()));
            }
        }finally{connection.disconnect();}
    }
    /** Small strict bounded JSON decoder; portable local regression tests require no Android runtime or network. */
    private static final class Json {
        final String s;int i,nodes;
        Json(String source){s=source;}
        IOException invalid(){return new IOException("Invalid release JSON");}
        void ws(){while(i<s.length()&&(s.charAt(i)==' '||s.charAt(i)=='\n'||s.charAt(i)=='\r'||s.charAt(i)=='\t'))i++;}
        boolean take(char c){ws();if(i<s.length()&&s.charAt(i)==c){i++;return true;}return false;}
        Object parse() throws IOException {Object v=value(0);ws();if(i!=s.length())throw invalid();return v;}
        Object value(int depth) throws IOException {
            if(depth>32||++nodes>150_000)throw invalid();
            ws();if(i>=s.length())throw invalid();
            char c=s.charAt(i);
            if(c=='"')return string();
            if(c=='{'){
                i++;Map<String,Object> map=new LinkedHashMap<>();
                if(take('}'))return map;
                do{
                    ws();if(i>=s.length()||s.charAt(i)!='"')throw invalid();
                    String key=string();if(!take(':')||map.containsKey(key))throw invalid();
                    map.put(key,value(depth+1));
                }while(take(','));
                if(!take('}'))throw invalid();return map;
            }
            if(c=='['){
                i++;ArrayList<Object> list=new ArrayList<>();
                if(take(']'))return list;
                do{list.add(value(depth+1));}while(take(','));
                if(!take(']'))throw invalid();return list;
            }
            if(s.startsWith("true",i)){i+=4;return Boolean.TRUE;}
            if(s.startsWith("false",i)){i+=5;return Boolean.FALSE;}
            if(s.startsWith("null",i)){i+=4;return null;}
            int start=i;
            if(c=='-')i++;
            if(i>=s.length())throw invalid();
            if(s.charAt(i)=='0')i++;else{
                if(s.charAt(i)<'1'||s.charAt(i)>'9')throw invalid();
                while(i<s.length()&&digit(s.charAt(i)))i++;
            }
            if(i<s.length()&&s.charAt(i)=='.'){i++;int d=i;while(i<s.length()&&digit(s.charAt(i)))i++;if(i==d)throw invalid();}
            if(i<s.length()&&(s.charAt(i)=='e'||s.charAt(i)=='E')){
                i++;if(i<s.length()&&(s.charAt(i)=='+'||s.charAt(i)=='-'))i++;
                int d=i;while(i<s.length()&&digit(s.charAt(i)))i++;if(i==d)throw invalid();
            }
            if(i==start)throw invalid();
            return new Object(); // Number values are not used.
        }
        boolean digit(char c){return c>='0'&&c<='9';}
        String string() throws IOException {
            if(s.charAt(i++)!='"')throw invalid();StringBuilder b=new StringBuilder();
            while(i<s.length()){
                char c=s.charAt(i++);
                if(c=='"')return b.toString();
                if(c<0x20)throw invalid();
                if(c!='\\'){b.append(c);continue;}
                if(i>=s.length())throw invalid();c=s.charAt(i++);
                switch(c){
                    case '"':case '\\':case '/':b.append(c);break;
                    case 'b':b.append('\b');break;case 'f':b.append('\f');break;
                    case 'n':b.append('\n');break;case 'r':b.append('\r');break;
                    case 't':b.append('\t');break;
                    case 'u':
                        if(i+4>s.length())throw invalid();
                        int code=0;
                        for(int k=0;k<4;k++){int d=Character.digit(s.charAt(i++),16);if(d<0)throw invalid();code=(code<<4)|d;}
                        b.append((char)code);break;
                    default:throw invalid();
                }
            }
            throw invalid();
        }
    }
}
