import Foundation

final class FixtureProtocol:URLProtocol {
    struct Step {let url:URL;let status:Int;let data:Data;let redirect:URL?}
    private static let lock=NSLock()
    private static var steps:[Step]=[]
    private static var observed:[URL]=[]
    static func configure(_ plan:[Step]){lock.lock();defer{lock.unlock()};steps=plan;observed=[]}
    static func history()->[URL]{lock.lock();defer{lock.unlock()};return observed}
    override class func canInit(with request:URLRequest)->Bool {true}
    override class func canonicalRequest(for request:URLRequest)->URLRequest {request}
    override func startLoading(){
        guard let url=request.url else{client?.urlProtocol(self,didFailWithError:URLError(.badURL));return}
        Self.lock.lock();Self.observed.append(url)
        let step=Self.steps.isEmpty ? nil:Self.steps.removeFirst();Self.lock.unlock()
        guard let step,step.url==url,request.httpMethod=="GET",request.value(forHTTPHeaderField:"Authorization")==nil else{
            client?.urlProtocol(self,didFailWithError:URLError(.badServerResponse));return
        }
        var headers=["Content-Type":"application/json","Content-Length":String(step.data.count)]
        if let redirect=step.redirect{headers["Location"]=redirect.absoluteString}
        let response=HTTPURLResponse(url:url,statusCode:step.status,httpVersion:"HTTP/1.1",headerFields:headers)!
        if let redirect=step.redirect {
            client?.urlProtocol(self,wasRedirectedTo:URLRequest(url:redirect),redirectResponse:response);return
        }
        client?.urlProtocol(self,didReceive:response,cacheStoragePolicy:.notAllowed)
        if !step.data.isEmpty{client?.urlProtocol(self,didLoad:step.data)}
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading(){}
}
@main struct NetworkingTests {
    static func main(){
        let canonical=UpdateCatalog.endpoint,legacy=UpdateCatalog.legacyEndpoint
        let rogue=URL(string:"https://evil.example/redirect")!
        func body(_ repo:String,_ name:String)->Data {
            try! JSONSerialization.data(withJSONObject:[["draft":false,"prerelease":true,"tag_name":"keepmoon-rc","html_url":repo+"/releases/tag/keepmoon-rc","assets":[["name":name,"browser_download_url":repo+"/releases/download/keepmoon-rc/"+name]]]])
        }
        let good=body(UpdateCatalog.repository,"KeepMoon-Mac-0.2.24-rc.1.dmg")
        let old=body(UpdateCatalog.legacyRepository,"NightPocket-Mac-0.2.24-rc.1.dmg")
        func step(_ url:URL,_ status:Int,_ data:Data=Data(),_ redirect:URL?=nil)->FixtureProtocol.Step {FixtureProtocol.Step(url:url,status:status,data:data,redirect:redirect)}
        func run(_ label:String,_ plan:[FixtureProtocol.Step],_ expected:[URL],_ success:Bool,_ expectedPage:String?=nil){
            FixtureProtocol.configure(plan)
            let signal=DispatchSemaphore(value:0)
            var result:Result<MacUpdate?,Error>?
            let request=UpdateRequest(fixtureProtocols:[FixtureProtocol.self]){value in result=value;signal.signal()}
            request.start()
            precondition(signal.wait(timeout:.now()+5) == .success,"timeout "+label)
            precondition(FixtureProtocol.history()==expected,"unexpected requests "+label)
            if success {
                guard case .success(let update)?=result,let update else{preconditionFailure("expected update "+label)}
                precondition(update.version.description=="0.2.24-rc.1")
                if let expectedPage{precondition(update.releaseURL.absoluteString==expectedPage)}
            } else {
                guard case .failure?=result else{preconditionFailure("expected error "+label)}
            }
            print("PASS URLSession fixture "+label)
        }
        run("canonical 200",[step(canonical,200,good)],[canonical],true,UpdateCatalog.repository+"/releases/tag/keepmoon-rc")
        run("pre-rename fallback 404→legacy 200",[step(canonical,404),step(legacy,200,old)],[canonical,legacy],true,UpdateCatalog.legacyRepository+"/releases/tag/keepmoon-rc")
        run("legacy exact canonical redirect",[step(canonical,404),step(legacy,301,Data(),canonical),step(canonical,200,good)],[canonical,legacy,canonical],true)
        run("malicious redirect blocked",[step(canonical,404),step(legacy,301,Data(),rogue)],[canonical,legacy],false)
        run("canonical reverse redirect blocked",[step(canonical,301,Data(),legacy)],[canonical],false)
        run("403 no fallback",[step(canonical,403)],[canonical],false)
        run("malformed canonical no fallback",[step(canonical,200,Data("broken".utf8))],[canonical],false)
        run("bounded fallback no loop",[step(canonical,404),step(legacy,301,Data(),canonical),step(canonical,404)],[canonical,legacy,canonical],false)
    }
}
