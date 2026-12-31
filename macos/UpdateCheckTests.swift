import Foundation

enum UpdateCheckTests {
    static func run() {
        var count = 0
        func expect(_ yes: @autoclosure () -> Bool, _ label: String) {
            precondition(yes(), "Update test failed: " + label); count += 1
        }
        let current = UpdateVersion.parse("0.2.16")!
        expect(UpdateVersion.parse("0.2.10")! < current, "numeric version")
        expect(UpdateVersion.parse("0.2.9")! < UpdateVersion.parse("0.2.10")!, "multi-digit numeric")
        expect(UpdateVersion.parse("0.3.0-beta.2")! < UpdateVersion.parse("0.3.0-beta.10")!, "numeric prerelease")
        expect(UpdateVersion.parse("0.3.0-beta.10")! < UpdateVersion.parse("0.3.0")!, "stable beats prerelease")
        expect(UpdateVersion.parse("0.3.0-1")! < UpdateVersion.parse("0.3.0-alpha")!, "numeric vs textual")
        expect(UpdateVersion.parse("0.3.0--1")! > UpdateVersion.parse("0.3.0-1")!, "negative-looking prerelease is textual")
        expect(UpdateVersion.parse("0.3.0+x") == UpdateVersion.parse("0.3.0+y"), "ignore build metadata")
        expect(UpdateVersion.parse("0.02.17") == nil && UpdateVersion.parse("0.2.17-beta.01") == nil, "leading zeros rejected")
        expect(UpdateVersion.parse("0.2.17\n") == nil && UpdateVersion.parse("0.2.17.1") == nil && UpdateVersion.parse("v0.2.17") == nil, "strict syntax")
        expect(UpdateVersion.parse(String(repeating:"9",count:300)+".2.17") == nil,"bounded numeric")
        let repo = UpdateCatalog.repository
        func asset(_ tag:String,_ name:String,_ url:String?=nil)->[String:Any] {["name":name,"browser_download_url":url ?? repo+"/releases/download/"+tag+"/"+name]}
        func row(_ tag:String,_ assets:[[String:Any]],draft:Bool=false,pre:Bool=false,page:String?=nil)->[String:Any] {["draft":draft,"prerelease":pre,"tag_name":tag,"html_url":page ?? repo+"/releases/tag/"+tag,"assets":assets]}
        func parse(_ rows:[[String:Any]])->MacUpdate? {try! UpdateCatalog.latest(from:JSONSerialization.data(withJSONObject:rows))}
        let old=row("beta-1",[asset("beta-1","NightPocket-Mac-0.1.0-Beta.dmg")],pre:true)
        let new=row("beta-2",[asset("beta-2","NightPocket-Mac-0.2.17-beta.1.dmg"),asset("beta-2","NightPocket-Windows-50.0.0-x64.exe")],pre:true)
        let draft=row("beta-draft",[asset("beta-draft","NightPocket-Mac-99.0.0.dmg")],draft:true)
        let malicious=row("bad",[asset("bad","NightPocket-Mac-88.0.0.dmg","https://evil.example/NightPocket-Mac-88.0.0.dmg")])
        expect(parse([old,new,draft,malicious])?.version.description == "0.2.17-beta.1","platform filter, numeric ordering, draft and malicious asset ignored")
        expect(parse([old,new])?.releaseURL.absoluteString == repo+"/releases/tag/beta-2","official release page")
        expect(parse([new])?.isPrerelease == true,"prerelease recognized")
        expect(parse([old])!.version < current,"older not an update")
        expect(parse([row("same",[asset("same","NightPocket-Mac-0.2.16.dmg")])])!.version == current,"equal not an update")
        expect(parse([row("stable",[asset("stable","NightPocket-Mac-0.2.17.dmg")]),new])?.version.description=="0.2.17","stable wins")
        expect(parse([row("only-android",[asset("only-android","NightPocket-88.0.0-beta.apk")])])==nil,"no compatible asset")
        expect(parse([row("a",[asset("a","NightPocket-Mac-8.0.0.dmg")],page:"https://evil.example/release")])==nil,"official page required")
        expect(parse([row("a",[asset("a","NightPocket-Mac-8.0.0.dmg",repo+"/releases/download/another/NightPocket-Mac-8.0.0.dmg")])])==nil,"correct release tag required")
        expect(parse([row("a",[asset("a","NightPocket-Mac-8.0.0.dmg","https://github.com.evil.example/Sachin-max-sudo/NightPocket/releases/download/a/NightPocket-Mac-8.0.0.dmg")])])==nil,"lookalike host refused")
        expect(parse([row("a",[asset("a","NightPocket-Mac-8.0.0.dmg","http://github.com/Sachin-max-sudo/NightPocket/releases/download/a/NightPocket-Mac-8.0.0.dmg")])])==nil,"HTTP refused")
        expect(parse([row("a",[asset("a","NightPocket-Mac-8.0.0.dmg",repo+"/releases/download/a/NightPocket-Mac-8.0.0.dmg?x=1")])])==nil,"query refused")
        expect(parse([row("a/..",[asset("a/..","NightPocket-Mac-8.0.0.dmg")])])==nil,"unsafe path refused")
        expect(parse([row("a\n",[asset("a\n","NightPocket-Mac-8.0.0.dmg")])])==nil,"newline tag refused")
        do { _ = try UpdateCatalog.latest(from: Data(repeating:0,count:UpdateCatalog.limit+1)); preconditionFailure("oversize accepted") } catch { count+=1 }
        do { _ = try UpdateCatalog.latest(from: JSONSerialization.data(withJSONObject:Array(repeating:old,count:11))); preconditionFailure("too many rows accepted") } catch { count+=1 }
        do { _ = try UpdateCatalog.latest(from: Data("bad response".utf8)); preconditionFailure("malformed accepted") } catch { count+=1 }
        let branded=row("keepmoon-beta",[asset("keepmoon-beta","KeepMoon-Mac-0.2.20-rc.1.dmg"),asset("keepmoon-beta","KeepMoon-Windows-99.0.0.exe")],pre:true)
        expect(parse([old,new,branded])?.version.description == "0.2.20-rc.1","renamed Mac asset recognized")
        expect(parse([row("keepmoon-beta",[asset("keepmoon-beta","NightPocket-Mac-0.2.20-rc.1.dmg")],pre:true)]) == parse([branded]),"legacy alias equivalent")
        expect(parse([row("bad-brand",[asset("bad-brand","KeepMoon-Mac-99.0.0.dmg","https://evil.example/KeepMoon-Mac-99.0.0.dmg")])])==nil,"branded asset still requires official URL")
        expect(parse([row("other-brand",[asset("other-brand","KeepMoon-Android-99.0.0.apk")])])==nil,"other KeepMoon platforms excluded")
        let legacy=UpdateCatalog.legacyRepository
        let legacyName="NightPocket-Mac-0.2.24-rc.1.dmg"
        let legacyRow=row("move",[asset("move",legacyName,legacy+"/releases/download/move/"+legacyName)],pre:true,page:legacy+"/releases/tag/move")
        let canonicalName="KeepMoon-Mac-0.2.24-rc.1.dmg"
        let canonicalRow=row("move",[asset("move",canonicalName)],pre:true)
        func sourceParse(_ rows:[[String:Any]],_ source:URL)->MacUpdate? { try! UpdateCatalog.latest(from:JSONSerialization.data(withJSONObject:rows),source:source) }
        expect(parse([canonicalRow])?.releaseURL.absoluteString==repo+"/releases/tag/move","canonical after rename")
        expect(sourceParse([legacyRow],UpdateCatalog.legacyEndpoint)?.version.description=="0.2.24-rc.1","legacy fallback before rename")
        expect(parse([legacyRow])==nil,"canonical endpoint rejects stale legacy release paths")
        expect(sourceParse([legacyRow,canonicalRow],UpdateCatalog.legacyEndpoint)?.releaseURL.absoluteString==repo+"/releases/tag/move","canonical page preferred at equal version")
        expect(sourceParse([row("move",[asset("move",legacyName)],page:legacy+"/releases/tag/move")],UpdateCatalog.legacyEndpoint)==nil,"mixed release and asset repositories rejected")
        expect(sourceParse([row("move",[asset("move",canonicalName)],page:"https://github.com/other/KeepMoon/releases/tag/move")],UpdateCatalog.legacyEndpoint)==nil,"other owner rejected")
        expect(sourceParse([row("move",[asset("move",canonicalName)],page:"https://github.com/Sachin-max-sudo/KeepMoon.evil/releases/tag/move")],UpdateCatalog.legacyEndpoint)==nil,"lookalike repository rejected")
        expect(UpdateCatalog.fallback(from:UpdateCatalog.endpoint,status:404,used:false)==UpdateCatalog.legacyEndpoint,"canonical 404 fallback")
        expect(UpdateCatalog.fallback(from:UpdateCatalog.endpoint,status:403,used:false)==nil,"forbidden not fallback")
        expect(UpdateCatalog.fallback(from:UpdateCatalog.endpoint,status:429,used:false)==nil,"rate limit not fallback")
        expect(UpdateCatalog.fallback(from:UpdateCatalog.endpoint,status:404,used:true)==nil,"one fallback only")
        expect(UpdateCatalog.fallback(from:UpdateCatalog.legacyEndpoint,status:404,used:false)==nil,"legacy cannot bounce")
        expect(UpdateCatalog.allowRedirect(from:UpdateCatalog.legacyEndpoint,to:UpdateCatalog.endpoint,status:301,used:false),"exact old to new redirect allowed")
        expect(!UpdateCatalog.allowRedirect(from:UpdateCatalog.endpoint,to:UpdateCatalog.legacyEndpoint,status:301,used:false),"reverse redirect refused")
        expect(!UpdateCatalog.allowRedirect(from:UpdateCatalog.legacyEndpoint,to:UpdateCatalog.endpoint,status:301,used:true),"redirect loop refused")
        expect(!UpdateCatalog.allowRedirect(from:UpdateCatalog.legacyEndpoint,to:URL(string:"https://evil.example/repos/Sachin-max-sudo/KeepMoon/releases?per_page=10")!,status:301,used:false),"malicious redirect refused")
        expect(!UpdateCatalog.allowRedirect(from:UpdateCatalog.legacyEndpoint,to:URL(string:"https://api.github.com/repos/other/KeepMoon/releases?per_page=10")!,status:301,used:false),"redirect other owner refused")
        expect(!UpdateCatalog.allowRedirect(from:UpdateCatalog.legacyEndpoint,to:URL(string:"http://api.github.com/repos/Sachin-max-sudo/KeepMoon/releases?per_page=10")!,status:301,used:false),"HTTP redirect refused")
        expect(!UpdateCatalog.allowRedirect(from:UpdateCatalog.legacyEndpoint,to:URL(string:"https://api.github.com/repos/Sachin-max-sudo/KeepMoon/releases?per_page=11")!,status:301,used:false),"modified query refused")
        expect(!UpdateCatalog.allowRedirect(from:UpdateCatalog.legacyEndpoint,to:URL(string:"https://api.github.com/repositories/123/releases?per_page=10")!,status:301,used:false),"unverified numeric redirect refused")
        do { _=try UpdateCatalog.latest(from:Data("[]".utf8),source:URL(string:"https://evil.example")!);preconditionFailure("unverified response source accepted") }catch{count+=1}
        print("PASS \(count) manual update checker fixture assertions (no network)")
    }
}
